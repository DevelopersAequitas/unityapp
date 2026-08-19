import 'package:flutter/material.dart';
import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class EntrepreneurQuestionCard extends StatelessWidget {
  final int questionIndex;
  final int totalQuestions;
  final CertificationQuestionEntity question;
  final String? selectedAnswer;
  final ValueChanged<String> onSelectAnswer;

  const EntrepreneurQuestionCard({
    super.key,
    required this.questionIndex,
    required this.totalQuestions,
    required this.question,
    required this.selectedAnswer,
    required this.onSelectAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColor.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Q$questionIndex of $totalQuestions',
                  style: AppTypography.captionSmall.bold
                      .withColor(AppColor.primary),
                ),
              ),
              const Spacer(),
              if (selectedAnswer != null)
                Icon(Icons.check_circle_rounded,
                    color: AppColor.success, size: 20),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            question.question,
            style: AppTypography.body.bold.withColor(AppColor.textHeading),
          ),
          const SizedBox(height: 16),
          ...question.options.map((option) {
            final isSelected = selectedAnswer == option;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => onSelectAnswer(option),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColor.primary.withValues(alpha: 0.08)
                        : AppColor.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColor.primary
                          : AppColor.borderLight,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? AppColor.primary
                                : AppColor.textSecondary,
                            width: 2,
                          ),
                          color: isSelected
                              ? AppColor.primary
                              : Colors.transparent,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check,
                                size: 13, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          option,
                          style: AppTypography.body.copyWith(
                            color: isSelected
                                ? AppColor.primary
                                : AppColor.textHeading,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
