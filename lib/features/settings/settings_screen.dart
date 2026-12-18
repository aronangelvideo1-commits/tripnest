import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../providers/providers.dart';

/// Account, synchronisation status and sign-out.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final online = ref.read(isOnlineProvider).valueOrNull ?? false;
    if (online) {
      await ref.read(syncControllerProvider.notifier).syncNow(); // push before wiping local data
    }
    final pending = await ref.read(localStoreProvider).pendingCount();
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(
          pending > 0
              ? 'You have $pending change(s) that are not synced yet. Signing out will delete them from this device.'
              : 'Your data is safely synced. It will be downloaded again when you sign in.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    final sync = ref.watch(syncControllerProvider);
    final online = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final pending = ref.watch(pendingCountProvider).valueOrNull ?? 0;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
            title: Text(session?.email ?? ''),
            subtitle: const Text('Signed in'),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Synchronisation', style: text.titleMedium),
                const SizedBox(height: 12),
                _Row(
                  icon: online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  label: 'Connection',
                  value: online ? 'Online' : 'Offline',
                ),
                _Row(icon: Icons.upload_rounded, label: 'Pending changes', value: '$pending'),
                _Row(
                  icon: Icons.history_rounded,
                  label: 'Last sync',
                  value: sync.lastSync == null ? 'Not yet this session' : DateFormat('d MMM, HH:mm').format(sync.lastSync!),
                ),
                if (sync.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(sync.error!, style: TextStyle(color: scheme.error)),
                  ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: online && !sync.syncing ? () => ref.read(syncControllerProvider.notifier).syncNow() : null,
                  icon: sync.syncing
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.sync_rounded),
                  label: Text(sync.syncing ? 'Syncing...' : 'Sync now'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('How offline mode works', style: text.titleMedium),
                const SizedBox(height: 8),
                const Text(
                  'Everything you create is saved on this device first. When an Internet connection is '
                  'available, TripNest uploads your changes and downloads updates from other devices automatically.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => _logout(context, ref),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign out'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(value, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}
