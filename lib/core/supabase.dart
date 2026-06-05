import 'package:supabase_flutter/supabase_flutter.dart';

import 'env.dart';

/// Inicializa o cliente Supabase. Chamado uma vez no [main].
Future<void> initSupabase() async {
  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
  );
}

/// Atalho para o cliente global.
SupabaseClient get supabase => Supabase.instance.client;

/// Usuário autenticado atual (ou null).
User? get currentUser => supabase.auth.currentUser;
