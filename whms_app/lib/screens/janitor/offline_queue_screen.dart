import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/offline_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../models/offline_queue_item.dart';
import '../../utils/helpers.dart';
import '../../widgets/toast_notification.dart';

class OfflineQueueScreen extends StatelessWidget {
  const OfflineQueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final queueNotifier = context.watch<OfflineQueueNotifier>();
    final queue = queueNotifier.items;
    final isOffline = context.watch<ConnectivityNotifier>().isOffline;
    final hasPending = queue.any((i) => i.status == QueueStatus.pending);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text('Offline Queue', style: Theme.of(context).textTheme.headlineLarge),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: !hasPending || isOffline
                    ? null
                    : () async {
                        final synced = await context.read<OfflineQueueNotifier>().syncAll();
                        if (context.mounted) {
                          showAppToast(
                            context,
                            synced > 0
                                ? '$synced submission${synced > 1 ? 's' : ''} synced and verified'
                                : 'No items to sync',
                          );
                        }
                      },
                icon: const Icon(Icons.sync, size: 18),
                label: const Text('Sync Now'),
              ),
            ],
          ),
        ),
        if (isOffline && hasPending)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Go online to sync pending submissions',
              style: TextStyle(fontSize: 12, color: AppColors.amber500),
            ),
          ),
        if (queue.any((i) => i.status == QueueStatus.synced))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.read<OfflineQueueNotifier>().clearSynced(),
                child: const Text('Clear Synced', style: TextStyle(fontSize: 12)),
              ),
            ),
          ),
        Expanded(
          child: queue.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline, size: 48, color: AppColors.gray400),
                      SizedBox(height: 8),
                      Text('No pending submissions', style: TextStyle(color: AppColors.gray400)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: queue.length,
                  itemBuilder: (context, index) {
                    final item = queue[index];
                    return _QueueCard(item: item);
                  },
                ),
        ),
      ],
    );
  }
}

class _QueueCard extends StatelessWidget {
  final OfflineQueueItem item;
  const _QueueCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (item.status) {
      QueueStatus.pending => AppColors.amber500,
      QueueStatus.syncing => AppColors.blue500,
      QueueStatus.synced => AppColors.green500,
      QueueStatus.failed => AppColors.red500,
    };
    final statusLabel = switch (item.status) {
      QueueStatus.pending => 'Pending',
      QueueStatus.syncing => 'Syncing...',
      QueueStatus.synced => 'Synced',
      QueueStatus.failed => 'Failed',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.amber100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.camera_alt, color: AppColors.amber500, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.taskTitle, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        'Queued ${timeAgo(item.queuedAt)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.gray400),
                      ),
                      if (item.voiceNote != null && item.voiceNote!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.mic, size: 12, color: AppColors.gray400),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
