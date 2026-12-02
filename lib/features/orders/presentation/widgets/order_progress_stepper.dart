import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';

class OrderProgressStepper extends StatelessWidget {
  final String currentStatus;
  final AppStrings strings;
final List<String> stepLabels;

  const OrderProgressStepper({
    super.key,
    required this.currentStatus,
    required this.strings,
    required this.stepLabels,
  });

  int _getStatusStepIndex(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
      case 'NEW':
      case 'PENDING_SOURCING':
        return 0;
      case 'CONFIRMED':
      case 'UNDER_REVIEW':
      case 'SOURCING':
        return 1;
      case 'PROCESSING':
      case 'QUOTED':
      case 'READY_FOR_FULFILLMENT':
      case 'AWAITING_PICKUP':
        return 2;
      case 'SHIPPED':
      case 'ACCEPTED':
        return 3;
      case 'DELIVERED':
      case 'COMPLETED':
      case 'PICKED_UP':
        return 4;
      default:
        return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeStep = _getStatusStepIndex(currentStatus);

    int totalSteps = stepLabels.length;
    final isArabic = strings.isArabic;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(totalSteps * 2 - 1, (index) {
            if (index.isEven) {
              // Circle Node
              final stepIndex = index ~/ 2;
              final isCompleted = stepIndex <= activeStep;
              final isCurrent = stepIndex == activeStep;

              if (isCurrent) {
                return Container(
                  width: 22.w(context),
                  height: 22.w(context),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 12.w(context),
                    height: 12.w(context),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              }

              return Container(
                width: 12.w(context),
                height: 12.w(context),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.primary
                      : const Color(0xFFF8F4EE),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCompleted
                        ? AppColors.primary
                        : const Color(0xFFE2D8CC),
                    width: 2,
                  ),
                ),
              );
            } else {
              // Connecting Line between nodes
              final lineIndex = index ~/ 2;
              final isCompletedLine = lineIndex < activeStep;

              return Expanded(
                child: Container(
                  height: 2.h(context),
                  color: isCompletedLine
                      ? AppColors.primary
                      : const Color(0xFFE2D8CC),
                ),
              );
            }
          }),
        ),
        SizedBox(height: 8.h(context)),
        // Label Row matching exact node positions
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(totalSteps, (index) {
            final isCompleted = index <= activeStep;
            final isCurrent = index == activeStep;

            TextAlign align = TextAlign.center;
            if (index == 0) {
              align = isArabic ? TextAlign.right : TextAlign.left;
            } else if (index == totalSteps - 1) {
              align = isArabic ? TextAlign.left : TextAlign.right;
            }

            return Expanded(
              child: Text(
                stepLabels[index],
                textAlign: align,
                style: TextStyle(
                  fontSize: 10.sp(context),
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                  color: isCompleted
                      ? AppColors.primary
                      : const Color(0xFF9E8E81),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class OrderProgressStepperVertical extends StatelessWidget {
  final String currentStatus;
  final AppStrings strings;
  final List<String> stepLabels;
  final bool isVertical;

  const OrderProgressStepperVertical({
    super.key,
    required this.currentStatus,
    required this.strings,
    required this.stepLabels,
    this.isVertical = true,
  });

  @override
  Widget build(BuildContext context) {
    final activeStep = stepLabels.indexOf(currentStatus) ;
    //_getStatusStepIndex(currentStatus);

    int totalSteps = stepLabels.length;
Color activeColor = AppColors.mintTeal;

    return Column(
      children: List.generate(totalSteps, (index) {
        final isDone = index<activeStep;
        final isCurrent = (activeStep == index);
        final isLast = index == totalSteps - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                isCurrent?Container(
                  width: 22.w(context),
                  height: 22.w(context),
                  decoration: BoxDecoration(
                    color: activeColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 12.w(context),
                    height: 12.w(context),
                    decoration:  BoxDecoration(
                      color: activeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ):Container(
                  width: 22.w(context),
                  height: 16.w(context),
                  decoration: BoxDecoration(
                    color: isDone
                        ? activeColor
                        : const Color(0xFFF8F4EE),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDone
                          ? activeColor
                          : const Color(0xFFE2D8CC),
                      width: 1.2,
                    ),
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 1.4,
                    height: 16.h(context),
                    color: isDone
                        ? Colors.green.withValues(alpha: 0.8)
                        : Colors.grey.shade300,
                  ),
              ],
            ),
            SizedBox(width: 12.w(context)),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 12.h(context)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stepLabels[index],
                      style: isCurrent || isDone
                          ? context.textTheme.titleSmall?.copyWith(
                        color: isCurrent || isDone
                            ? activeColor
                            : AppColors.lightTextPrimary,
                      )
                          : context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
