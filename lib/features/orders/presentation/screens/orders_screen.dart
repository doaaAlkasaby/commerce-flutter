import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/features/special_orders/presentation/widgets/special_orders_banner.dart';

import '../providers/orders_provider.dart';
import '../widgets/order_filter_chips.dart';
import '../widgets/order_header_area.dart';
import '../widgets/order_list_view.dart';
import '../widgets/order_section_header.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _sortOrder = 'NEWEST';

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(myOrdersControllerProvider);
    final selectedFilter = ref.watch(orderFilterProvider);
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tenant = ref.watch(tenantProvider);
    final fallbackCurrency = tenant.currencySymbol.isNotEmpty
        ? tenant.currencySymbol
        : 'KWD';

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Header Area
            OrderHeaderArea(ordersAsync: ordersAsync, strings: strings),

            // 2. Filter Chips Bar
            OrderFilterChips(
              ordersAsync: ordersAsync,
              selectedFilter: selectedFilter,
              strings: strings,
              isDark: isDark,
            ),

            SizedBox(height: 12.h(context)),

            // Special Orders Banner
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w(context)),
              child: const SpecialOrdersBanner(
                bannerContext: SpecialOrdersBannerContext.orders,
              ),
            ),

            SizedBox(height: 12.h(context)),

            // 3. Section Header & Sort Bar
            OrderSectionHeader(
              sortOrder: _sortOrder,
              strings: strings,
              onSortChanged: (newSort) => setState(() => _sortOrder = newSort),
            ),

            SizedBox(height: 8.h(context)),

            // 4. Orders List View Component
            Expanded(
              child: OrderListView(
                ordersAsync: ordersAsync,
                sortOrder: _sortOrder,
                fallbackCurrency: fallbackCurrency,
                strings: strings,
                isDark: isDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
