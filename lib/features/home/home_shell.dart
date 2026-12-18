import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../widgets/sync_badge.dart';
import '../dashboard/dashboard_screen.dart';
import '../settings/settings_screen.dart';
import '../trips/trip_form_screen.dart';
import '../trips/trip_list_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  static const _titles = ['TripNest', 'My trips', 'Settings'];

  @override
  void initState() {
    super.initState();
    // Try to sync once when the app opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(syncControllerProvider.notifier).syncIfOnline();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Automatic sync as soon as the connection comes back.
    ref.listen<AsyncValue<bool>>(isOnlineProvider, (previous, next) {
      final wasOnline = previous?.valueOrNull ?? true;
      if (!wasOnline && next.valueOrNull == true) {
        ref.read(syncControllerProvider.notifier).syncNow();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: const [SyncBadge()],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onOpenTrips: () => setState(() => _index = 1)),
          const TripListScreen(),
          const SettingsScreen(),
        ],
      ),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TripFormScreen()),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New trip'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map_rounded), label: 'Trips'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Settings'),
        ],
      ),
    );
  }
}
