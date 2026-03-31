import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/submission.dart';
import '../models/verdict.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import 'status_badge.dart';
import 'priority_tag.dart';
import 'photo_box.dart';

/// Shows a task detail bottom sheet. Returns the action taken (if any).
Future<String?> showTaskDetailSheet(BuildContext context, Task task, UserRole role) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => TaskDetailSheet(task: task, role: role),
  );
}

class TaskDetailSheet extends StatelessWidget {
  final Task task;
  final UserRole role;

  const TaskDetailSheet({super.key, required this.task, required this.role});

  @override
  Widget build(BuildContext context) {
    final janitor = getJanitorById(task.janitorId);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              // Drag handle
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.gray200,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    // Title
                    Text(
                      task.title,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),

                    // Status + Priority
                    Row(
                      children: [
                        StatusBadge(status: task.status),
                        const SizedBox(width: 8),
                        PriorityTag(priority: task.priority),
                        if (task.submission?.supervisorAction ==
                            SupervisorAction.pendingReview) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.amber100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Needs Review',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.amber500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Info grid
                    _InfoGrid(task: task, janitor: janitor),
                    const SizedBox(height: 20),

                    // Notes
                    if (task.notes.isNotEmpty) ...[
                      _SectionHeader(title: 'Notes'),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.gray100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          task.notes,
                          style: const TextStyle(fontSize: 14, color: AppColors.gray900),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Reference Photo
                    _SectionHeader(title: 'Reference Photo'),
                    const SizedBox(height: 8),
                    PhotoBox(photoPath: task.refPhoto, label: 'No reference photo'),
                    const SizedBox(height: 20),

                    // Submission info (if completed)
                    if (task.submission != null) ...[
                      _SectionHeader(title: 'Submission'),
                      const SizedBox(height: 8),
                      _SubmissionSection(submission: task.submission!),
                      const SizedBox(height: 20),
                    ],

                    // Activity Timeline
                    _SectionHeader(title: 'Activity Timeline'),
                    const SizedBox(height: 8),
                    _ActivityTimeline(activity: task.activity),
                    const SizedBox(height: 24),
                  ],
                ),
              ),

              // Footer action buttons
              _ActionFooter(task: task, role: role),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.gray900,
        letterSpacing: 0.3,
      ),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  final Task task;
  final dynamic janitor;

  const _InfoGrid({required this.task, required this.janitor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: task.location,
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.cleaning_services_outlined,
            label: 'Type',
            value: taskTypeLabel(task.type),
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.person_outline,
            label: 'Assigned To',
            value: '${janitor.avatar} ${janitor.name}',
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.schedule_outlined,
            label: 'Deadline',
            value: formatDeadline(task.deadline),
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: 'Created',
            value: timeAgo(task.createdAt),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.gray400),
        const SizedBox(width: 10),
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.gray400,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _SubmissionSection extends StatelessWidget {
  final Submission submission;
  const _SubmissionSection({required this.submission});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Photos side by side
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.gray100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.gray200),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo, size: 24, color: AppColors.gray400),
                          SizedBox(height: 2),
                          Text('Submitted',
                              style: TextStyle(fontSize: 10, color: AppColors.gray400)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (submission.voiceNote != null && submission.voiceNote!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.green50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.mic, size: 16, color: AppColors.green500),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    submission.voiceNote!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.gray900,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (submission.verdict != null) ...[
          const SizedBox(height: 10),
          _MiniVerdict(verdict: submission.verdict!),
        ],
      ],
    );
  }
}

class _MiniVerdict extends StatelessWidget {
  final dynamic verdict;
  const _MiniVerdict({required this.verdict});

  @override
  Widget build(BuildContext context) {
    final color = switch (verdict.verdict) {
      VerdictResult.passed => AppColors.green500,
      VerdictResult.needsReview => AppColors.amber500,
      VerdictResult.failed => AppColors.red500,
      _ => AppColors.gray400,
    };
    final bg = switch (verdict.verdict) {
      VerdictResult.passed => AppColors.green100,
      VerdictResult.needsReview => AppColors.amber100,
      VerdictResult.failed => AppColors.red100,
      _ => AppColors.gray100,
    };
    final label = switch (verdict.verdict) {
      VerdictResult.passed => 'PASSED',
      VerdictResult.needsReview => 'NEEDS REVIEW',
      VerdictResult.failed => 'FAILED',
      _ => 'UNKNOWN',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            verdict.verdict == VerdictResult.passed
                ? Icons.check_circle
                : verdict.verdict == VerdictResult.failed
                    ? Icons.cancel
                    : Icons.info,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Verdict: $label',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(
                  'Match: ${(verdict.matchScore * 100).round()}% · Confidence: ${(verdict.confidence * 100).round()}%',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTimeline extends StatelessWidget {
  final List<ActivityEntry> activity;
  const _ActivityTimeline({required this.activity});

  @override
  Widget build(BuildContext context) {
    if (activity.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('No activity yet', style: TextStyle(color: AppColors.gray400)),
      );
    }

    final sorted = [...activity]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return Column(
      children: sorted.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final isLast = index == sorted.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline line + dot
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: index == 0 ? AppColors.green500 : AppColors.gray200,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: AppColors.gray200,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.description,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        timeAgo(item.timestamp),
                        style: const TextStyle(fontSize: 11, color: AppColors.gray400),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _ActionFooter extends StatelessWidget {
  final Task task;
  final UserRole role;

  const _ActionFooter({required this.task, required this.role});

  @override
  Widget build(BuildContext context) {
    final actions = _getActions();
    if (actions.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: actions.map((action) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: action != actions.first ? 6 : 0,
                right: action != actions.last ? 6 : 0,
              ),
              child: action.isPrimary
                  ? ElevatedButton(
                      onPressed: () => Navigator.pop(context, action.id),
                      child: Text(action.label),
                    )
                  : OutlinedButton(
                      onPressed: () => Navigator.pop(context, action.id),
                      style: action.isDanger
                          ? OutlinedButton.styleFrom(
                              foregroundColor: AppColors.red500,
                              side: const BorderSide(color: AppColors.red500),
                            )
                          : null,
                      child: Text(action.label),
                    ),
            ),
          );
        }).toList(),
      ),
    );
  }

  List<_ActionDef> _getActions() {
    if (role == UserRole.janitor) {
      return switch (task.status) {
        TaskStatus.pending => [
          _ActionDef(id: 'accept', label: 'Accept Task', isPrimary: true),
        ],
        TaskStatus.accepted => [
          _ActionDef(id: 'start', label: 'Start Work', isPrimary: true),
        ],
        TaskStatus.inprogress => [
          _ActionDef(id: 'complete', label: 'Mark Complete', isPrimary: true),
        ],
        _ => [],
      };
    } else {
      // Supervisor
      if (task.submission?.supervisorAction == SupervisorAction.pendingReview) {
        return [
          _ActionDef(id: 'reject', label: 'Reject', isDanger: true),
          _ActionDef(id: 'approve', label: 'Approve', isPrimary: true),
        ];
      }
      return [];
    }
  }
}

class _ActionDef {
  final String id;
  final String label;
  final bool isPrimary;
  final bool isDanger;

  _ActionDef({
    required this.id,
    required this.label,
    this.isPrimary = false,
    this.isDanger = false,
  });
}
