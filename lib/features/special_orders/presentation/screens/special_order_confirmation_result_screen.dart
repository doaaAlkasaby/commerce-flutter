import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/widgets/app_price_text.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import 'package:ecommerce/features/main_shell_screen.dart';

import '../../models/confirmed_special_order_model.dart';
import '../widgets/special_orders_ui_components.dart';
import 'confirmed_special_order_detail_screen.dart';

class SpecialOrderConfirmationResultScreen extends ConsumerWidget {
  final ConfirmedSpecialOrderModel order;

  const SpecialOrderConfirmationResultScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isCashOnFulfillment = order.paymentMethod == 'CASH_ON_FULFILLMENT';
    final isPickup = order.fulfillmentStatus == 'STORE_PICKUP';

    final paymentMethodLabel = isCashOnFulfillment
        ? (isPickup ? strings.cashOnPickup : strings.cashOnDelivery)
        : order.paymentMethod;

    return AppScaffold(
      appBar: AppBar(
        title: Text(strings.confirmSpecialOrder),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w(context)),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      SizedBox(height: 16.h(context)),
                      Container(
                        width: 100.w(context),
                        height: 100.w(context),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_circle_outline,
                          size: 64.sp(context),
                          color: Colors.green,
                        ),
                      ),
                      SizedBox(height: 16.h(context)),
                      Text(
                        strings.specialOrderConfirmedTitle,
                        textAlign: TextAlign.center,
                        style: context.textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8.h(context)),
                      Text(
                        strings.specialOrderConfirmedDesc.replaceAll(
                          '{number}',
                          order.orderNumber,
                        ),
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      SizedBox(height: 20.h(context)),

                      // Order Overview Card
                      SpecialOrderSurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                SpecialOrderStatusBadge(status: order.status),
                              ],
                            ),
                            SizedBox(height: 5.h(context)),
                                    Text(
                                      strings
                                          .get('order_number_hash')
                                          .replaceAll(
                                            '{number}',
                                            order.orderNumber,
                                          ),
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    if (order.requestNumber.isNotEmpty) ...[
                                      SizedBox(height: 2.h(context)),
                                      Text(
                                        strings
                                            .get('request_number_hash')
                                            .replaceAll(
                                              '{number}',
                                              order.requestNumber,
                                            ),
                                        style: context.textTheme.bodySmall
                                            ?.copyWith(
                                              color: isDark
                                                  ? AppColors.darkTextSecondary
                                                  : AppColors
                                                        .lightTextSecondary,
                                            ),
                                      ),
                                    ],


                            SizedBox(height: 14.h(context)),
                            Divider(height: 1.h(context)),
                            SizedBox(height: 12.h(context)),

                            // Payment Method
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  strings.get('payment_method'),
                                  style: context.textTheme.bodySmall,
                                ),
                                Text(
                                  paymentMethodLabel,
                                  style: context.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 6.h(context)),

                            if (order.initialPayment != '0.000' &&
                                order.initialPayment != '0') ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.requiredInitialPayment,
                                    style: context.textTheme.bodySmall,
                                  ),
                                  AppPriceTextRow(
                                    price: order.initialPayment,
                                    currency: order.currency,
                                    color: context.textTheme.bodySmall?.color,
                                  ),
                                ],
                              ),
                              SizedBox(height: 6.h(context)),
                            ],

                            // Amount Paid
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  strings.amountPaid,
                                  style: context.textTheme.bodySmall,
                                ),
                                AppPriceTextRow(
                                  price: order.verifiedCollected ?? '0.000',
                                  currency: order.currency,
                                  color: context.textTheme.bodySmall?.color,
                                ),
                              ],
                            ),
                            SizedBox(height: 6.h(context)),

                            // Outstanding Balance
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  strings.outstandingBalance,
                                  style: context.textTheme.bodySmall,
                                ),
                                AppPriceTextRow(
                                  price:
                                      order.outstanding ??
                                      order.remainingBalance,
                                  currency: order.currency,
                                  color: context.textTheme.bodySmall?.color,
                                ),
                              ],
                            ),
                            Divider(height: 20.h(context)),

                            // Total Amount
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  strings.totalAmount,
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                AppPriceTextRow(
                                  price: order.totalAmount,
                                  currency: order.currency,
                                  color: AppColors.primary,
                                  isLarge: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 14.h(context)),

                      // Sourcing Notice Card
                      SpecialOrderSurfaceCard(
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: AppColors.primary,
                              size: 22.sp(context),
                            ),
                            SizedBox(width: 10.w(context)),
                            Expanded(
                              child: Text(
                                strings.get('sourcing_notice_text').replaceAll(
                                  '{days}',
                                  order.estimatedSourcingDays.toString(),
                                ),
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Column(
                children: [
                  AppButton(
                    text: strings.viewConfirmedOrder,
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => ConfirmedSpecialOrderDetailScreen(
                            orderId: order.id,
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 10.h(context)),
                  TextButton(
                    onPressed: () {
                      ref.read(navigationIndexProvider.notifier).setIndex(0);
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    child: Text(
                      strings.continueShopping,
                      style: context.textTheme.primaryTitleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
