-- ============================================================================
-- Agendamento do "Sunday 8am Brief".
-- Rode ESTE arquivo no SQL Editor do Supabase DEPOIS de:
--   1) aplicar as migrations,
--   2) fazer deploy das Edge Functions,
--   3) substituir os placeholders abaixo.
--
-- A função roda DE HORA EM HORA; a própria Edge Function decide quem está em
-- "domingo 08h" no fuso de cada gravidez.
-- ============================================================================

create extension if not exists pg_cron;
create extension if not exists pg_net;

-- >>> SUBSTITUA <<<
--   <PROJECT_REF>      : ref do projeto (ex.: abcd1234)
--   <SERVICE_ROLE_KEY> : service_role key (Settings > API)
select cron.schedule(
  'sunday-brief-hourly',
  '0 * * * *',                       -- todo minuto 0 de cada hora
  $$
  select net.http_post(
    url     := 'https://<PROJECT_REF>.functions.supabase.co/generate-brief',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer <SERVICE_ROLE_KEY>'
    ),
    body    := '{}'::jsonb
  );
  $$
);

-- Para remover depois:  select cron.unschedule('sunday-brief-hourly');
