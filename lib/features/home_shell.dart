import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/supabase.dart';
import '../data/repositories.dart';
import '../models/pregnancy.dart';
import 'appointments/appointments.dart';
import 'brief/brief.dart';
import 'dashboard/dashboard.dart';
import 'one_pager/one_pager.dart';
import 'wearable/wearable.dart';

/// Casca principal com navegação entre as 4 funcionalidades + agenda.
class HomeShell extends ConsumerStatefulWidget {
  final Pregnancy pregnancy;
  const HomeShell({super.key, required this.pregnancy});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.pregnancy;
    final pages = [
      DashboardScreen(pregnancy: p),
      const BriefListScreen(),
      const OnePagerScreen(),
      const WearableScreen(),
      AppointmentsScreen(pregnancy: p),
    ];
    const titles = ['Cice', 'Resumos', 'Consulta', 'Corpo', 'Agenda'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => supabase.auth.signOut(),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (i == 0) ref.invalidate(recentMetricsProvider);
          if (i == 1) ref.invalidate(briefsProvider);
          if (i == 4) ref.invalidate(appointmentsProvider);
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.pregnant_woman), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.wb_sunny), label: 'Resumos'),
          NavigationDestination(
              icon: Icon(Icons.description), label: 'Consulta'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Corpo'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month), label: 'Agenda'),
        ],
      ),
    );
  }
}
