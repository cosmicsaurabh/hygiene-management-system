import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../providers/task_provider.dart';
import '../../models/submission.dart';
import '../../models/verdict.dart';
import '../../widgets/toast_notification.dart';

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final taskNotifier = context.watch<TaskNotifier>();
    final tasks = taskNotifier.tasks;
    final reviewTasks = tasks
        .where((t) =>
            t.submission != null &&
            t.submission!.supervisorAction == SupervisorAction.pendingReview)
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text('Completion Reviews',
                  style: Theme.of(context).textTheme.headlineLarge),
            ],
          ),
        ),
        Expanded(
          child: reviewTasks.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🎉', style: TextStyle(fontSize: 48)),
                      SizedBox(height: 12),
                      Text('No pending reviews',
                          style:
                              TextStyle(color: AppColors.gray400, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: reviewTasks.length,
                  itemBuilder: (context, index) {
                    final task = reviewTasks[index];
                    final verdict = task.submission!.verdict!;
                    return _ReviewCard(
                      taskId: task.id,
                      taskTitle: task.title,
                      verdict: verdict,
                      voiceNote: task.submission!.voiceNote,
                      onApprove: () async {
                        await context
                            .read<TaskNotifier>()
                            .supervisorAction(task.id, SupervisorAction.approved);
                        if (context.mounted) {
                          showAppToast(context, 'Task approved');
                        }
                      },
                      onReject: () async {
                        await context
                            .read<TaskNotifier>()
                            .supervisorAction(task.id, SupervisorAction.rejected);
                        if (context.mounted) {
                          showAppToast(context, 'Task rejected',
                              type: ToastType.error);
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final String taskId;
  final String taskTitle;
  final Verdict verdict;
  final String? voiceNote;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _ReviewCard({
    required this.taskId,
    required this.taskTitle,
    required this.verdict,
    this.voiceNote,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final verdictColor = switch (verdict.verdict) {
      VerdictResult.passed => AppColors.green500,
      VerdictResult.needsReview => AppColors.amber500,
      VerdictResult.failed => AppColors.red500,
    };
    final verdictBg = switch (verdict.verdict) {
      VerdictResult.passed => AppColors.green100,
      VerdictResult.needsReview => AppColors.amber100,
      VerdictResult.failed => AppColors.red100,
    };
    final verdictLabel = switch (verdict.verdict) {
      VerdictResult.passed => 'PASSED',
      VerdictResult.needsReview => 'NEEDS REVIEW',
      VerdictResult.failed => 'FAILED',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(taskTitle,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: verdictBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    verdictLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: verdictColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Photo comparison placeholder
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.gray100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.gray200),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo, size: 32, color: AppColors.gray400),
                          SizedBox(height: 4),
                          Text('Reference',
                              style: TextStyle(
                                  fontSize: 11, color: AppColors.gray400)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.gray100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.gray200),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo, size: 32, color: AppColors.gray400),
                          SizedBox(height: 4),
                          Text('Submitted',
                              style: TextStyle(
                                  fontSize: 11, color: AppColors.gray400)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (voiceNote != null && voiceNote!.isNotEmpty) ...[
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
                        voiceNote!,
                        style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.gray900,
                            fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Scores
            Row(
              children: [
                _ScoreBadge(
                  label: 'Match Score',
                  value: '${(verdict.matchScore * 100).round()}%',
                  color: AppColors.green500,
                ),
                const SizedBox(width: 12),
                _ScoreBadge(
                  label: 'Confidence',
                  value: '${(verdict.confidence * 100).round()}%',
                  color: AppColors.blue500,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Compliance ID',
                          style: TextStyle(
                              fontSize: 10,
                              color: AppColors.gray400,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        verdict.complianceLogId,
                        style: const TextStyle(
                            fontSize: 13,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (verdict.discrepancies.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...verdict.discrepancies.map((d) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                                color: AppColors.red500,
                                shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(d,
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.red500))),
                      ],
                    ),
                  )),
            ],

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.red500,
                      side: const BorderSide(color: AppColors.red500),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onApprove,
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ScoreBadge(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.gray400,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
