/// Configuração lida via `--dart-define` em build/run.
///
/// Exemplo:
///   flutter run \
///     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=eyJhbGci...
///
/// Nenhuma chave de IA (Gemini) ou segredo de backend fica aqui — esses vivem
/// apenas nas Edge Functions do Supabase.
class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Esquema do deep link usado no retorno do OAuth da Garmin.
  static const String authRedirectScheme = 'cice';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
