import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AiStepState { pending, active, done, error }

class AiStep {
  final IconData icon;
  final String title;
  final String subtitle;
  AiStepState state;

  AiStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.state = AiStepState.pending,
  });
}

class AiLoadingSteps extends StatelessWidget {
  final List<AiStep> steps;

  const AiLoadingSteps({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: steps.asMap().entries.map((entry) {
        final index = entry.key;
        final step = entry.value;
        final isLast = index == steps.length - 1;

        return _StepRow(step: step, isLast: isLast);
      }).toList(),
    );
  }
}

class _StepRow extends StatelessWidget {
  final AiStep step;
  final bool isLast;

  const _StepRow({required this.step, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final (iconColor, bgColor) = switch (step.state) {
      AiStepState.pending => (AppColors.gray400, AppColors.gray100),
      AiStepState.active => (AppColors.green500, AppColors.green100),
      AiStepState.done => (AppColors.green500, AppColors.green100),
      AiStepState.error => (AppColors.red500, AppColors.red100),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                    border: step.state == AiStepState.active
                        ? Border.all(color: AppColors.green500, width: 2)
                        : null,
                  ),
                  child: step.state == AiStepState.active
                      ? const Padding(
                          padding: EdgeInsets.all(6),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.green500,
                          ),
                        )
                      : Icon(
                          step.state == AiStepState.done
                              ? Icons.check
                              : step.state == AiStepState.error
                                  ? Icons.close
                                  : step.icon,
                          size: 16,
                          color: iconColor,
                        ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      constraints: const BoxConstraints(minHeight: 20),
                      color: step.state == AiStepState.done
                          ? AppColors.green300
                          : AppColors.gray200,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Text
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: step.state == AiStepState.pending
                          ? AppColors.gray400
                          : AppColors.gray900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step.subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: step.state == AiStepState.pending
                          ? AppColors.gray400
                          : AppColors.gray600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
