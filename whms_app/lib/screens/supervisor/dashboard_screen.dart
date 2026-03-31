import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/task_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../models/task.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final taskNotifier = context.watch<TaskNotifier>();
    final tasks = taskNotifier.tasks;
    final pendingCount = taskNotifier.pendingCount;
    final activeCount = taskNotifier.activeCount;
    final completedCount = taskNotifier.completedCount;
    final reviewCount = taskNotifier.reviewCount;

    // Collect all activity entries across tasks
    final allActivity = <({String taskTitle, String description, DateTime timestamp})>[];
    for (final task in tasks) {
      for (final entry in task.activity) {
        allActivity.add((
          taskTitle: task.title,
          description: entry.description,
          timestamp: entry.timestamp,
        ));
      }
    }
    allActivity.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final recentActivity = allActivity.take(8).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dashboard', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 16),

          // Stats bar
          Row(
            children: [
              _StatCard(label: 'Pending', count: pendingCount, color: AppColors.amber500, bgColor: AppColors.amber100),
              const SizedBox(width: 10),
              _StatCard(label: 'Active', count: activeCount, color: AppColors.blue500, bgColor: AppColors.blue100),
              const SizedBox(width: 10),
              _StatCard(label: 'Completed', count: completedCount, color: AppColors.green500, bgColor: AppColors.green100),
              const SizedBox(width: 10),
              _StatCard(label: 'Review', count: reviewCount, color: AppColors.amber500, bgColor: AppColors.amber100),
            ],
          ),
          const SizedBox(height: 24),

          // Recent Activity
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Recent Activity', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (recentActivity.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text('No recent activity', style: TextStyle(color: AppColors.gray400)),
                      ),
                    )
                  else
                    ...recentActivity.map((a) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 5),
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.green500,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.taskTitle,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                Text(
                                  a.description,
                                  style: const TextStyle(fontSize: 12, color: AppColors.gray600),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            timeAgo(a.timestamp),
                            style: const TextStyle(fontSize: 11, color: AppColors.gray400),
                          ),
                        ],
                      ),
                    )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Janitor Status
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Janitor Status', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ...kJanitors.map((janitor) {
                    final activeTasks = tasks.where((t) =>
                        t.janitorId == janitor.id &&
                        (t.status == TaskStatus.accepted || t.status == TaskStatus.inprogress)).length;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Text(janitor.avatar, style: const TextStyle(fontSize: 24)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(janitor.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                Text(janitor.zone, style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: activeTasks > 0 ? AppColors.blue100 : AppColors.green100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              activeTasks > 0 ? '$activeTasks active' : 'Free',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: activeTasks > 0 ? AppColors.blue500 : AppColors.green500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color bgColor;

  const _StatCard({
    required this.label,
    required this.count,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
