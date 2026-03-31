import 'package:flutter/material.dart';
import '../models/verdict.dart';
import '../theme/app_theme.dart';

class VerdictDisplay extends StatelessWidget {
  final Verdict verdict;

  const VerdictDisplay({super.key, required this.verdict});

  @override
  Widget build(BuildContext context) {
    final (color, bgColor, label) = switch (verdict.verdict) {
      VerdictResult.passed => (AppColors.green500, AppColors.green100, 'PASSED'),
      VerdictResult.needsReview => (AppColors.amber500, AppColors.amber100, 'NEEDS REVIEW'),
      VerdictResult.failed => (AppColors.red500, AppColors.red100, 'FAILED'),
    };

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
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
                  size: 24,
                ),
                const SizedBox(width: 10),
                Text(
                  'AI Verdict: $label',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Score bars
                Row(
                  children: [
                    Expanded(
                      child: _ScoreBar(
                        label: 'Match Score',
                        value: verdict.matchScore,
                        color: AppColors.green500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _ScoreBar(
                        label: 'Confidence',
                        value: verdict.confidence,
                        color: AppColors.blue500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Observations
                if (verdict.observations.isNotEmpty) ...[
                  const Text(
                    'Observations',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ...verdict.observations.map((o) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: const BoxDecoration(
                                color: AppColors.green500,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(o, style: const TextStyle(fontSize: 13)),
                            ),
                          ],
                        ),
                      )),
                  const SizedBox(height: 12),
                ],

                // Discrepancies
                if (verdict.discrepancies.isNotEmpty) ...[
                  const Text(
                    'Discrepancies',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ...verdict.discrepancies.map((d) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: const BoxDecoration(
                                color: AppColors.red500,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                d,
                                style: const TextStyle(fontSize: 13, color: AppColors.red500),
                              ),
                            ),
                          ],
                        ),
                      )),
                  const SizedBox(height: 12),
                ],

                // Standards
                if (verdict.standardsApplied.isNotEmpty) ...[
                  const Text(
                    'Standards Applied',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ...verdict.standardsApplied.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.rule, size: 14, color: AppColors.gray400),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(s, style: const TextStyle(fontSize: 13, color: AppColors.gray600)),
                            ),
                          ],
                        ),
                      )),
                  const SizedBox(height: 12),
                ],

                // Recommendation
                if (verdict.recommendation.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Recommendation',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray400),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          verdict.recommendation,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Compliance ID
                Row(
                  children: [
                    const Text(
                      'Compliance ID: ',
                      style: TextStyle(fontSize: 12, color: AppColors.gray400, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      verdict.complianceLogId,
                      style: const TextStyle(fontSize: 13, fontFamily: 'monospace', fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _ScoreBar({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (_, animValue, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.gray400),
              ),
              const Spacer(),
              Text(
                '${(animValue * 100).round()}%',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: animValue,
              backgroundColor: AppColors.gray200,
              color: color,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}
