import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';

/// CUSTOM COMPONENT #2 - shows connectivity + sync state at a glance.
/// Tap to start a manual sync when online.
class SyncBadge extends ConsumerWidget {
  const SyncBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final sync = ref.watch(syncControllerProvider);
    final pending = ref.watch(pendingCountProvider).valueOrNull ?? 0;
    final scheme = Theme.of(context).colorScheme;

    late final IconData icon;
    late final String label;
    late final Color bg;
    late final Color fg;

    if (!online) {
      icon = Icons.cloud_off_rounded;
      label = pending > 0 ? 'Offline - $pending pending' : 'Offline';
      bg = scheme.errorContainer;
      fg = scheme.onErrorContainer;
    } else if (sync.syncing) {
      icon = Icons.sync_rounded;
      label = 'Syncing...';
      bg = scheme.secondaryContainer;
      fg = scheme.onSecondaryContainer;
    } else if (pending > 0 || sync.error != null) {
      icon = Icons.cloud_upload_rounded;
      label = pending > 0 ? '$pending to sync' : 'Sync issue';
      bg = scheme.tertiaryContainer;
      fg = scheme.onTertiaryContainer;
    } else {
      icon = Icons.cloud_done_rounded;
      label = 'Synced';
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
    }

    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Tooltip(
        message: online ? 'Tap to sync now' : 'No connection - changes are saved on your device',
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: online && !sync.syncing ? () => ref.read(syncControllerProvider.notifier).syncNow() : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
