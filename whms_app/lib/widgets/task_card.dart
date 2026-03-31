import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/submission.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import 'status_badge.dart';
import 'priority_tag.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback? onTap;
  final bool showJanitor;

  const TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.showJanitor = true,
  });

  @override
  Widget build(BuildContext context) {
    final janitor = getJanitorById(task.janitorId);
    final needsReview =
        task.submission?.supervisorAction == SupervisorAction.pendingReview;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gray200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: task.priority == TaskPriority.urgent
              ? const Border(
                  left: BorderSide(color: AppColors.red500, width: 4))
              : null,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row + needs review badge
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        task.title,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (needsReview)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.amber100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.rate_review,
                                size: 12, color: AppColors.amber500),
                            SizedBox(width: 4),
                            Text(
                              'Needs Review',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.amber500,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),

                // Location
                Row(
                  children: [
                    const Icon(Icons.location_on,
                        size: 14, color: AppColors.gray400),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        task.location,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.gray600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Status + Priority + Ref photo
                Row(
                  children: [
                    StatusBadge(status: task.status),
                    const SizedBox(width: 8),
                    PriorityTag(priority: task.priority),
                    const Spacer(),
                    if (task.refPhoto != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.green50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.photo_camera,
                                size: 11, color: AppColors.green500),
                            SizedBox(width: 4),
                            Text(
                              'Ref photo',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.green500,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Meta row: type, janitor, deadline
                Row(
                  children: [
                    const Icon(Icons.cleaning_services,
                        size: 13, color: AppColors.gray400),
                    const SizedBox(width: 4),
                    Text(taskTypeLabel(task.type),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.gray600)),
                    if (showJanitor) ...[
                      const SizedBox(width: 16),
                      Text(janitor.avatar,
                          style: const TextStyle(fontSize: 13)),
                      const SizedBox(width: 4),
                      Text(janitor.name,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.gray600)),
                    ],
                    const Spacer(),
                    Icon(Icons.schedule,
                        size: 13,
                        color: task.deadline.isBefore(DateTime.now()) &&
                                task.status != TaskStatus.completed
                            ? AppColors.red500
                            : AppColors.gray400),
                    const SizedBox(width: 4),
                    Text(
                      formatDeadline(task.deadline),
                      style: TextStyle(
                        fontSize: 12,
                        color: task.deadline.isBefore(DateTime.now()) &&
                                task.status != TaskStatus.completed
                            ? AppColors.red500
                            : AppColors.gray600,
                        fontWeight: task.deadline.isBefore(DateTime.now()) &&
                                task.status != TaskStatus.completed
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
