import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/app_date_utils.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_empty_widget.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';

import '../providers/special_orders_provider.dart';
import '../screens/special_order_request_detail_screen.dart';
import 'special_orders_ui_components.dart';

class SpecialOrdersRequestsTabView extends ConsumerWidget {
  final AppStrings strings;
  final AppLanguage currentLang;
  final bool isDark;
  final String statusFilter;

  const SpecialOrdersRequestsTabView({
    super.key,
    required this.strings,
    required this.currentLang,
    required this.isDark,
    required this.statusFilter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(mySpecialOrdersRequestsControllerProvider);

    return requestsAsync.when(
      data: (paginated) {
        var items = paginated.items;
        if (statusFilter != 'ALL') {
          items = items
              .where((i) => i.status.toUpperCase() == statusFilter)
              .toList();
        }

        if (items.isEmpty && statusFilter == 'ALL') {
          return AppEmptyWidget(
            title: strings.noSpecialOrderRequests,
            icon: Icons.assignment_outlined,
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref
                .read(mySpecialOrdersRequestsControllerProvider.notifier)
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
            itemCount: items.length + 2 + (paginated.isLoadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == items.length) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.h(context)),
                  child: SpecialOrderHowItWorksCard(
                    strings: strings,
                    currentLang: currentLang,
                  ),
                );
              }
              if (index == items.length + 1) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 20.h(context)),
                  child: SpecialOrdersSupportCard(strings: strings),
                );
              }

              if (index > items.length + 1) {
                return Padding(
                  padding: EdgeInsets.all(16.w(context)),
                  child: const Center(child: CircularProgressIndicator()),
                );
              }

              final item = items[index];

              return SpecialOrderSurfaceCard(
                margin: EdgeInsets.only(bottom: 12.h(context)),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SpecialOrderRequestDetailScreen(requestId: item.id),
                    ),
                  );
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 42.w(context),
                      height: 42.w(context),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12.w(context)),
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 22.sp(context),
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
                          Text(
                            '${strings.requestNumber.replaceAll('{number}', '')} ${item.requestNumber}'
                                .trim(),
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 0.h(context)),
                          if (item.items.isNotEmpty) ...[
                            Text(
                              item.items.map((i) => i.name).join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 2.h(context)),
                            Text(
                              '${item.totalRequestedQuantity} ${strings.get('units_label')}',
                              style: context.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                          SizedBox(height: 6.h(context)),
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
                              Icon(
                                Icons.arrow_forward_ios,
                                size: 12.sp(context),
                                color: context.textTheme.hint?.color,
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
            .read(mySpecialOrdersRequestsControllerProvider.notifier)
            .refresh(),
      ),
    );
  }
}
