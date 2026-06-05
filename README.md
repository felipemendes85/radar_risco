# Cice — Pregnancy Co-pilot 🤰

App de celular (Flutter, iOS + Android) para acompanhar a gravidez da Cecília
(Cice), com backend no **Supabase**. Inspirado no conceito "Pregnancy Co-pilot".

## Funcionalidades
1. **Live 40-Week Dashboard** — semana gestacional, progresso, dias para a DPP e
   tamanho do bebê na semana.
2. **Wearable Data Tracking** — dados do corpo (Garmin) com comparação
   "últimos 7 vs 7 dias anteriores". Tem **registro manual** como alternativa.
3. **Pre-Appointment One-Pager** — resumo de 1 página (gerado por IA) para levar
   na consulta, com exportação em PDF.
4. **Sunday 8am Brief** — resumo semanal enviado por push todo domingo às 8h.

Textos de IA são gerados **no servidor** (Edge Functions) com **Gemini 2.5
Flash-Lite** por padrão, atrás de uma interface trocável
(`supabase/functions/_shared/llm.ts`). Nenhuma chave de IA fica no app.

## Estrutura
```
lib/                 app Flutter (core, models, data, features, widgets)
test/                testes (PregnancyMath)
supabase/
  migrations/        schema + RLS (0001) e tokens Garmin (0002)
  functions/         Edge Functions (Deno/TypeScript)
  config.toml        verify_jwt por função
  cron_setup.sql     agendamento do Sunday Brief (rodar manualmente)
```

## Pré-requisitos
- [Flutter](https://docs.flutter.dev/get-started/install) (estável recente).
- Conta **Supabase** + [Supabase CLI](https://supabase.com/docs/guides/cli).
- Projeto **Firebase** (para push FCM/APNs) + `flutterfire` CLI.
- Chave da **Gemini API** ([Google AI Studio](https://aistudio.google.com/)).
- (Opcional, depois) acesso à **Garmin Health API** — requer aprovação no
  [Garmin Developer Program](https://developer.garmin.com/).
- Para iOS: conta Apple Developer + Xcode (macOS).

## 1. Gerar as pastas de plataforma
Este repo traz `lib/`, `test/` e `supabase/`. Gere android/ e ios/ localmente:
```bash
flutter create . --platforms=android,ios --org com.seudominio
flutter pub get
```

## 2. Supabase
```bash
supabase login
supabase link --project-ref <PROJECT_REF>
supabase db push                 # aplica migrations/0001 e 0002
supabase functions deploy generate-one-pager generate-brief send-push \
  garmin-oauth garmin-webhook

# Segredos das Edge Functions:
supabase secrets set GEMINI_API_KEY=...        # Google AI Studio
supabase secrets set FCM_SERVICE_ACCOUNT="$(cat firebase-service-account.json)"
# Garmin (quando aprovado):
supabase secrets set GARMIN_CLIENT_ID=... GARMIN_CLIENT_SECRET=... \
  GARMIN_REDIRECT_URI=https://<PROJECT_REF>.functions.supabase.co/garmin-oauth
```
> `SUPABASE_URL`, `SUPABASE_ANON_KEY` e `SUPABASE_SERVICE_ROLE_KEY` já são
> injetados automaticamente nas Edge Functions pelo Supabase.

### Agendar o Sunday Brief
Abra `supabase/cron_setup.sql`, substitua `<PROJECT_REF>` e `<SERVICE_ROLE_KEY>`,
e rode no **SQL Editor** do Supabase. Ele chama `generate-brief` de hora em hora;
a função decide quem está em "domingo 08h" pelo fuso de cada gravidez.

## 3. Firebase (push)
```bash
dart pub global activate flutterfire_cli
flutterfire configure        # gera android/google-services.json e
                             # ios/Runner/GoogleService-Info.plist
```
Baixe também o **service account** (Firebase Console → Configurações do projeto →
Contas de serviço → Gerar nova chave privada) e use no segredo
`FCM_SERVICE_ACCOUNT` acima. Para iOS, configure a chave APNs no Firebase.

## 4. Rodar o app
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<PROJECT_REF>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<ANON_KEY>
```
Fluxo: cadastro/login → onboarding (DUM ou DPP, nome "Cecília") → dashboard.

## 5. Testes e verificação
```bash
flutter analyze
flutter test                              # cálculos de gravidez

# Edge Functions localmente:
supabase functions serve
# gerar um brief de teste para uma gravidez específica:
curl -X POST http://localhost:54321/functions/v1/generate-brief \
  -H "Authorization: Bearer <SERVICE_ROLE_KEY>" \
  -H "Content-Type: application/json" \
  -d '{"pregnancy_id":"<ID>","force":true}'
```

## Garmin (pendente de aprovação)
A `garmin-oauth`/`garmin-webhook` estão prontas, mas a Garmin Health API exige
aprovação no programa de devs. Enquanto isso, use o **registro manual** na aba
"Corpo" — os dados caem na mesma tabela `body_metrics` e alimentam o dashboard,
o one-pager e o brief. Ao ser aprovado, ajuste endpoints/escopos por variáveis de
ambiente e configure o webhook no portal Garmin apontando para `garmin-webhook`.

## Deep link (retorno do OAuth Garmin)
O callback redireciona para `cice://garmin/connected`. Para o app capturar esse
retorno automaticamente, registre o esquema `cice` no `AndroidManifest.xml` e no
`Info.plist` (intent-filter / CFBundleURLTypes) após o `flutter create`.
