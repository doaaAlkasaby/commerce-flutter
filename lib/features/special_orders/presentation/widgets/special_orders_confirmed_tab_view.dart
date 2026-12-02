import 'package:ecommerce/core/utils/app_date_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_empty_widget.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_price_text.dart';

import '../providers/special_orders_provider.dart';
import '../screens/confirmed_special_order_detail_screen.dart';
import 'special_orders_ui_components.dart';

class SpecialOrdersConfirmedTabView extends ConsumerWidget {
  final AppStrings strings;
  final bool isDark;

  const SpecialOrdersConfirmedTabView({
    super.key,
    required this.strings,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final confirmedAsync = ref.watch(
      myConfirmedSpecialOrdersControllerProvider,
    );

    return confirmedAsync.when(
      data: (paginated) {
        final items = paginated.items;
        if (items.isEmpty) {
          return AppEmptyWidget(
            title: strings.noConfirmedSpecialOrders,
            icon: Icons.shopping_bag_outlined,
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref
                .read(myConfirmedSpecialOrdersControllerProvider.notifier)
                .refresh();
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: 16.w(context),
              vertical: 8.h(context),
            ),
            itemCount: items.length + (paginated.isLoadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == items.length) {
                return Padding(
                  padding: EdgeInsets.all(16.w(context)),
                  child: const Center(child: CircularProgressIndicator()),
                );
              }

              final item = items[index];

              return SpecialOrderSurfaceCard(
                margin: EdgeInsets.only(bottom: 10.h(context)),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ConfirmedSpecialOrderDetailScreen(orderId: item.id),
                    ),
                  );
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 40.w(context),
                      height: 40.w(context),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.shopping_bag_outlined,
                        size: 20.sp(context),
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 12.w(context)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SpecialOrderStatusBadge(status: item.status),
                            ],
                          ),
                          SizedBox(height: 10.h(context)),
                          Text(
                            strings.get('order_number_hash').replaceAll(
                              '{number}',
                              item.orderNumber,
                            ),
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2.h(context)),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppDateUtils.formatDate(
                                  item.createdAt,
                                  format: 'dd MMM yyyy hh:mm a',
                                  isArabic: strings.isArabic,
                                ),
                                style: context.textTheme.grayBodySmall,
                              ),
                              AppPriceTextRow(
                                price: item.totalAmount,
                                currency: item.currency,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => AppErrorWidget(
        message: strings.failedToLoadSpecialOrders,
        onRetry: () => ref
            .read(myConfirmedSpecialOrdersControllerProvider.notifier)
            .refresh(),
      ),
    );
  }
}
