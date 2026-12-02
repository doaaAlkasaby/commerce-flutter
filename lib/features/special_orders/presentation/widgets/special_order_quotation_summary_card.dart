import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';

import '../../models/special_order_request_model.dart';
import '../providers/special_orders_provider.dart';
import '../screens/special_order_quotation_screen.dart';
import 'special_orders_ui_components.dart';

class SpecialOrderQuotationSummaryCard extends ConsumerWidget {
  final String requestId;
  final SpecialOrderRequestModel request;
  final AppStrings strings;
  final bool isDark;

  const SpecialOrderQuotationSummaryCard({
    super.key,
    required this.requestId,
    required this.request,
    required this.strings,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotationAsync = ref.watch(specialOrderQuotationProvider(requestId));

    return quotationAsync.when(
      data: (quotation) {
        if (quotation == null) return const SizedBox.shrink();

        final isAccepted = quotation.isAccepted;

        return SpecialOrderSurfaceCard(
          borderColor: isAccepted ? Colors.green.shade700 : AppColors.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isAccepted
                            ? Icons.check_circle_outline
                            : Icons.local_offer_outlined,
                        color: isAccepted ? Colors.green : AppColors.primary,
                        size: 20.sp(context),
                      ),
                      SizedBox(width: 8.w(context)),
                      Text(
                        isAccepted
                            ? strings.get('quotation_accepted_title')
                            : strings.get('quotation_offer_ready'),
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isAccepted ? Colors.green : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  SpecialOrderStatusBadge(status: quotation.status),
                ],
              ),
              SizedBox(height: 10.h(context)),
              Row(
                children: [
                  Text(
                    '${strings.availableProducts}: ${quotation.availableProducts.length}',
                    style: context.textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  if (quotation.suggestedProducts.isNotEmpty) ...[
                    SizedBox(width: 12.w(context)),
                    Text(
                      '${strings.suggestedProducts}: ${quotation.suggestedProducts.length}',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 4.h(context)),
              Text(
                '${strings.sourcingTime}: ${quotation.sourcingDays} ${strings.daysLabel}',
                style: context.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              if (quotation.notes != null && quotation.notes!.isNotEmpty) ...[
                SizedBox(height: 8.h(context)),
                Text(
                  quotation.notes!,
                  style: context.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              SizedBox(height: 12.h(context)),
              AppButton(
                text: strings.viewQuotationDetails,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SpecialOrderQuotationScreen(
                        requestId: requestId,
                        request: request,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
      loading: () => SpecialOrderSurfaceCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(12.w(context)),
            child: const CircularProgressIndicator(),
          ),
        ),
      ),
      error: (e, st) => SpecialOrderSurfaceCard(
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: Colors.orange,
              size: 20.sp(context),
            ),
            SizedBox(width: 8.w(context)),
            Expanded(
              child: Text(
                strings.get('quotation_available_tap_details'),
                style: context.textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.invalidate(specialOrderQuotationProvider(requestId)),
              child: Text(strings.retry),
            ),
          ],
        ),
      ),
    );
  }
}
