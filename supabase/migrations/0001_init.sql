-- ============================================================================
-- Cice — Pregnancy Co-pilot :: schema inicial
-- Postgres + RLS. Mãe e pai compartilham a mesma gravidez via pregnancy_members.
-- ============================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- profiles (1:1 com auth.users)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  name       text,
  role       text default 'mae',                 -- 'mae' | 'pai'
  timezone   text default 'America/Sao_Paulo',
  created_at timestamptz default now()
);

-- cria profile automaticamente no signup
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id) values (new.id) on conflict do nothing;
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- pregnancy + membros
-- ---------------------------------------------------------------------------
create table if not exists public.pregnancy (
  id         uuid primary key default gen_random_uuid(),
  baby_name  text not null default 'Cecília',
  dum        date,                               -- data da última menstruação
  dpp        date,                               -- data provável do parto
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz default now(),
  check (dum is not null or dpp is not null)
);

create table if not exists public.pregnancy_members (
  pregnancy_id uuid references public.pregnancy(id) on delete cascade,
  user_id      uuid references auth.users(id) on delete cascade,
  primary key (pregnancy_id, user_id)
);

-- função auxiliar: o usuário participa da gravidez?
create or replace function public.is_pregnancy_member(pid uuid)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.pregnancy_members
    where pregnancy_id = pid and user_id = auth.uid()
  );
$$;

-- ---------------------------------------------------------------------------
-- wearable + métricas do corpo
-- ---------------------------------------------------------------------------
create table if not exists public.wearable_connections (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users(id) on delete cascade,
  provider      text not null default 'garmin',
  garmin_user_id text,
  status        text not null default 'pending', -- pending | connected | error
  -- tokens NÃO ficam aqui: vivem no Vault, referenciados pela Edge Function
  created_at    timestamptz default now(),
  unique (user_id, provider)
);

create table if not exists public.body_metrics (
  id      uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  date    date not null,
  type    text not null,            -- sleep|resting_hr|hrv|steps|stress|body_battery|weight
  value   double precision not null,
  source  text not null default 'manual',  -- 'garmin' | 'manual'
  created_at timestamptz default now(),
  unique (user_id, date, type, source)
);
create index if not exists body_metrics_user_date_idx
  on public.body_metrics (user_id, date);

-- ---------------------------------------------------------------------------
-- consultas + sintomas (insumos do one-pager)
-- ---------------------------------------------------------------------------
create table if not exists public.appointments (
  id           uuid primary key default gen_random_uuid(),
  pregnancy_id uuid not null references public.pregnancy(id) on delete cascade,
  "when"       timestamptz not null,
  type         text not null default 'consulta',
  doctor       text,
  location     text,
  notes        text,
  questions    text[] default '{}',
  created_at   timestamptz default now()
);

create table if not exists public.symptoms (
  id           uuid primary key default gen_random_uuid(),
  pregnancy_id uuid not null references public.pregnancy(id) on delete cascade,
  date         date not null default current_date,
  description  text not null,
  intensity    int,                              -- 1..5
  created_at   timestamptz default now()
);

-- ---------------------------------------------------------------------------
-- briefs + one-pagers + cache de conteúdo semanal
-- ---------------------------------------------------------------------------
create table if not exists public.briefs (
  id           uuid primary key default gen_random_uuid(),
  pregnancy_id uuid not null references public.pregnancy(id) on delete cascade,
  week         int not null,
  sunday_date  date not null,
  baby_text    text,
  body_text    text,
  full_md      text,
  read         boolean default false,
  created_at   timestamptz default now(),
  unique (pregnancy_id, sunday_date)
);

create table if not exists public.one_pagers (
  id             uuid primary key default gen_random_uuid(),
  pregnancy_id   uuid not null references public.pregnancy(id) on delete cascade,
  appointment_id uuid references public.appointments(id) on delete set null,
  content_md     text not null,
  generated_at   timestamptz default now()
);

-- cache do "Baby this week" por semana (evita regenerar com IA)
create table if not exists public.weekly_baby_facts (
  week       int primary key,
  text       text not null,
  created_at timestamptz default now()
);

create table if not exists public.device_tokens (
  fcm_token  text primary key,
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform   text,
  created_at timestamptz default now()
);

-- ===========================================================================
-- RLS
-- ===========================================================================
alter table public.profiles            enable row level security;
alter table public.pregnancy           enable row level security;
alter table public.pregnancy_members   enable row level security;
alter table public.wearable_connections enable row level security;
alter table public.body_metrics        enable row level security;
alter table public.appointments        enable row level security;
alter table public.symptoms            enable row level security;
alter table public.briefs              enable row level security;
alter table public.one_pagers          enable row level security;
alter table public.device_tokens       enable row level security;
alter table public.weekly_baby_facts   enable row level security;

-- profiles: dono
create policy profiles_self on public.profiles
  for all using (id = auth.uid()) with check (id = auth.uid());

-- pregnancy: criador ou membro
create policy pregnancy_read on public.pregnancy
  for select using (created_by = auth.uid() or public.is_pregnancy_member(id));
create policy pregnancy_insert on public.pregnancy
  for insert with check (created_by = auth.uid());
create policy pregnancy_update on public.pregnancy
  for update using (created_by = auth.uid() or public.is_pregnancy_member(id));

-- membros: vê os da própria gravidez; adiciona a si mesmo ou se for criador
create policy members_read on public.pregnancy_members
  for select using (
    user_id = auth.uid() or public.is_pregnancy_member(pregnancy_id)
  );
create policy members_insert on public.pregnancy_members
  for insert with check (
    user_id = auth.uid()
    or exists (select 1 from public.pregnancy p
               where p.id = pregnancy_id and p.created_by = auth.uid())
  );

-- wearable / body_metrics / device_tokens: por user_id
create policy wearable_owner on public.wearable_connections
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy body_metrics_owner on public.body_metrics
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy device_tokens_owner on public.device_tokens
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- tabelas por gravidez: acesso via membership
create policy appts_member on public.appointments
  for all using (public.is_pregnancy_member(pregnancy_id))
  with check (public.is_pregnancy_member(pregnancy_id));
create policy symptoms_member on public.symptoms
  for all using (public.is_pregnancy_member(pregnancy_id))
  with check (public.is_pregnancy_member(pregnancy_id));
create policy briefs_member on public.briefs
  for select using (public.is_pregnancy_member(pregnancy_id));
create policy one_pagers_member on public.one_pagers
  for select using (public.is_pregnancy_member(pregnancy_id));

-- conteúdo semanal: leitura pública para autenticados
create policy weekly_read on public.weekly_baby_facts
  for select using (auth.role() = 'authenticated');

-- ===========================================================================
-- Storage: fotos da barriga (privado)
-- ===========================================================================
insert into storage.buckets (id, name, public)
values ('belly-photos', 'belly-photos', false)
on conflict (id) do nothing;

create policy "belly own read" on storage.objects
  for select using (bucket_id = 'belly-photos' and owner = auth.uid());
create policy "belly own write" on storage.objects
  for insert with check (bucket_id = 'belly-photos' and owner = auth.uid());
