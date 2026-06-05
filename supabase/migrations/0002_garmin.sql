-- Tokens da Garmin: tabela acessível apenas via service role (Edge Functions).
-- RLS habilitado e SEM policies => clientes anon/autenticados não leem; o
-- service role ignora RLS.
create table if not exists public.garmin_tokens (
  user_id        uuid primary key references auth.users(id) on delete cascade,
  garmin_user_id text,
  access_token   text,
  refresh_token  text,
  expires_at     timestamptz,
  pkce_verifier  text,            -- guardado entre authorize e callback
  updated_at     timestamptz default now()
);

alter table public.garmin_tokens enable row level security;
-- (nenhuma policy: somente service role acessa)

create index if not exists garmin_tokens_garmin_user_idx
  on public.garmin_tokens (garmin_user_id);
