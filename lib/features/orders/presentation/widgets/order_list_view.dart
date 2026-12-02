import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_assets.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_empty_widget.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/features/orders/models/order_model.dart';

import 'package:ecommerce/features/main_shell_screen.dart';
import '../providers/orders_provider.dart';
import 'order_card_tile.dart';

class OrderListView extends ConsumerWidget {
  final AsyncValue<PaginatedOrdersState> ordersAsync;
  final String sortOrder;
  final String fallbackCurrency;
  final AppStrings strings;
  final bool isDark;

  const OrderListView({
    super.key,
    required this.ordersAsync,
    required this.sortOrder,
    required this.fallbackCurrency,
    required this.strings,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ordersAsync.when(
      data: (paginated) {
        var orders = List<OrderModel>.from(paginated.items);

        if (sortOrder == 'OLDEST') {
          orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        } else {
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }

        if (orders.isEmpty) {
          return AppEmptyWidget(
            title: strings.noOrdersFound,
            svgAsset: AppAssets.orderSVG,
            actionText: strings.shopNow,
            onActionPressed: () {
              ref.read(navigationIndexProvider.notifier).setIndex(0);
            },
          );
        }

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                scrollInfo.metrics.maxScrollExtent - 200) {
              ref.read(myOrdersControllerProvider.notifier).loadNextPage();
            }
            return false;
          },
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.read(myOrdersControllerProvider.notifier).refresh();
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: 20.w(context),
                vertical: 10.h(context),
              ),
              itemCount:
                  orders.length +
                  (paginated.isLoadingMore || paginated.loadMoreError != null
                      ? 1
                      : 0),
              itemBuilder: (context, index) {
                if (index == orders.length) {
                  if (paginated.loadMoreError != null) {
                    return Padding(
                      padding: EdgeInsets.all(16.w(context)),
                      child: Column(
                        children: [
                          Text(
                            strings.failedToLoadMoreOrders,
                            style: context.textTheme.redTitleSmall,
                          ),
                          SizedBox(height: 8.h(context)),
                          ElevatedButton(
                            onPressed: () {
                              ref
                                  .read(myOrdersControllerProvider.notifier)
                                  .loadNextPage();
                            },
                            child: Text(strings.retry),
                          ),
                        ],
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsets.all(16.w(context)),
                    child: const Center(child: CircularProgressIndicator()),
                  );
                }

                final order = orders[index];
                return OrderCardTile(
                  order: order,
                  fallbackCurrency: fallbackCurrency,
                  strings: strings,
                  isDark: isDark,
                );
              },
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => AppErrorWidget(
        message: strings.failedToLoadOrders,
        onRetry: () => ref.read(myOrdersControllerProvider.notifier).refresh(),
      ),
    );
  }
}
