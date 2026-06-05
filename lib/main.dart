import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/env.dart';
import 'core/push/push.dart';
import 'core/supabase.dart';
import 'core/theme.dart';
import 'data/repositories.dart';
import 'features/auth/auth.dart';
import 'features/home_shell.dart';
import 'features/onboarding/onboarding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);

  if (!Env.isConfigured) {
    runApp(const _ConfigError());
    return;
  }

  await initSupabase();
  await PushService.init();

  runApp(const ProviderScope(child: CiceApp()));
}

class CiceApp extends StatelessWidget {
  const CiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cice',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _Root(),
    );
  }
}

/// Decide a tela com base em sessão e gravidez configurada.
class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);

    return auth.when(
      loading: () => const _Splash(),
      error: (_, __) => const AuthScreen(),
      data: (state) {
        final session = state.session ?? supabase.auth.currentSession;
        if (session == null) return const AuthScreen();

        // Logado: registra push e decide entre onboarding e app.
        PushService.registerToken();
        final pregnancyAsync = ref.watch(activePregnancyProvider);
        return pregnancyAsync.when(
          loading: () => const _Splash(),
          error: (e, _) => Scaffold(body: Center(child: Text('Erro: $e'))),
          data: (pregnancy) => pregnancy == null
              ? const OnboardingScreen()
              : HomeShell(pregnancy: pregnancy),
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _ConfigError extends StatelessWidget {
  const _ConfigError();
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Configuração ausente.\n\nRode com:\n'
              'flutter run --dart-define=SUPABASE_URL=... '
              '--dart-define=SUPABASE_ANON_KEY=...',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
