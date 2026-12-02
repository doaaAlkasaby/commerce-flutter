import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import 'package:ecommerce/core/widgets/app_unauth_widget.dart';
import 'package:ecommerce/features/storefront/presentation/providers/storefront_provider.dart';

import '../providers/special_orders_availability_provider.dart';
import '../providers/special_orders_provider.dart';
import '../widgets/special_orders_confirmed_tab_view.dart';
import '../widgets/special_orders_requests_tab_view.dart';
import '../widgets/special_orders_ui_components.dart';
import 'special_order_create_screen.dart';

class SpecialOrdersListScreen extends ConsumerStatefulWidget {
  const SpecialOrdersListScreen({super.key});

  @override
  ConsumerState<SpecialOrdersListScreen> createState() =>
      _SpecialOrdersListScreenState();
}

class _SpecialOrdersListScreenState
    extends ConsumerState<SpecialOrdersListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedStatusFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final token = ref.watch(authTokenProvider);
    final isLoggedIn = token != null && token.isNotEmpty;

    final storefrontAsync = ref.watch(storefrontProvider);
    final storefront = storefrontAsync.value;
    final isSubmissionEnabled = ref.watch(specialOrdersAvailabilityProvider);

    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();

    final instructions = strings.isArabic
        ? storefront?.specialOrders.instructionsAr
        : storefront?.specialOrders.instructionsEn;

    if (!isLoggedIn) {
      return AppScaffold(
        appBar: canPop
            ? AppBar(
                title: Text(strings.mySpecialOrders),
                backgroundColor: Colors.transparent,
                elevation: 0,
              )
            : null,
        body: SafeArea(
          child: AppUnauthWidget(
            screenTitle: strings.mySpecialOrders,
            description: strings.loginRequiredDesc,
          ),
        ),
      );
    }

    final requestsAsync = ref.watch(mySpecialOrdersRequestsControllerProvider);
    final openCount =
        requestsAsync.value?.items
            .where(
              (i) =>
                  i.status.toUpperCase() == 'NEW' ||
                  i.status.toUpperCase() == 'UNDER_REVIEW' ||
                  i.status.toUpperCase() == 'QUOTED',
            )
            .length ??
        0;

    return AppScaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Screen Header
            Padding(
              padding: EdgeInsets.fromLTRB(
                16.w(context),
                12.h(context),
                16.w(context),
                8.h(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (canPop) ...[
                        const BackButton(),
                        SizedBox(width: 4.w(context)),
                      ],
                      Expanded(
                        child: Text(
                          strings.mySpecialOrders,
                          style: context.textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h(context)),
                  Text(
                    strings.openRequestsSubtitle.replaceAll(
                      '{count}',
                      '$openCount',
                    ),
                    style: context.textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Storefront Banner Notice
            if (!isSubmissionEnabled)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w(context),
                  vertical: 4.h(context),
                ),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w(context),
                    vertical: 8.h(context),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.w(context)),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18.sp(context),
                        color: Colors.orange.shade800,
                      ),
                      SizedBox(width: 8.w(context)),
                      Expanded(
                        child: Text(
                          strings.submissionsDisabledNotice,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (instructions != null && instructions.isNotEmpty)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w(context),
                  vertical: 4.h(context),
                ),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w(context),
                    vertical: 8.h(context),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12.w(context)),
                  ),
                  child: Text(
                    instructions,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

            SizedBox(height: 14.h(context)),

            // Segmented Tab Control (Requests / Confirmed Orders)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w(context)),
              child: Container(
                height: 44.h(context),
                padding: EdgeInsets.all(3.w(context)),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10.w(context)),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorWeight: 3,
                  indicator: BoxDecoration(
                    color: isDark ? AppColors.darkCardBg : Colors.white,
                    borderRadius: BorderRadius.circular(10.w(context)),
                  ),
                  labelColor: AppColors.primary,
                  unselectedLabelColor: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextPrimary,
                  labelStyle: context.textTheme.titleMedium,
                  unselectedLabelStyle: context.textTheme.bodySmall,
                  tabs: [
                    Tab(text: strings.requestsTab),
                    Tab(text: strings.confirmedOrdersTab),
                  ],
                ),
              ),
            ),

            SizedBox(height: 10.h(context)),

            if (_tabController.index == 0)
              // Status Filter Chips Row
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 16.w(context)),
                child: Row(
                  children: [
                    _buildFilterChip('ALL', strings.allFilter, isDark),
                    _buildFilterChip('NEW', 'NEW', isDark),
                    _buildFilterChip('UNDER_REVIEW', 'UNDER REVIEW', isDark),
                    _buildFilterChip('QUOTED', 'QUOTED', isDark),
                    _buildFilterChip('ACCEPTED', 'ACCEPTED', isDark),
                  ],
                ),
              ),

            SizedBox(height: 10.h(context)),

            // Tab Views Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Requests List
                  SpecialOrdersRequestsTabView(
                    strings: strings,
                    currentLang: currentLang,
                    isDark: isDark,
                    statusFilter: _selectedStatusFilter,
                  ),

                  // Tab 2: Confirmed Orders List
                  SpecialOrdersConfirmedTabView(
                    strings: strings,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            SizedBox(height: 8.h(context)),

            // Primary Action Button
            if (isSubmissionEnabled)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w(context)),
                child: AppButton(
                  text: strings.addNewOrder,
                  icon: Icons.add,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SpecialOrderCreateScreen(),
                      ),
                    );
                  },
                ),
              ),
            SizedBox(height: 8.h(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String filterKey, String label, bool isDark) {
    final isSelected = _selectedStatusFilter == filterKey;

    return Padding(
      padding: EdgeInsets.only(right: 8.w(context)),
      child: ChoiceChip(
        iconTheme: const IconThemeData(color: Colors.white),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11.sp(context),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
        checkmarkColor: Colors.white,
        selected: isSelected,
        selectedColor: AppColors.primary,
        backgroundColor: isDark
            ? AppColors.darkSurface
            : Colors.white.withValues(alpha: 0.8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.w(context)),
          side: BorderSide(
            color: isSelected
                ? AppColors.primary
                : (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
          ),
        ),
        onSelected: (selected) {
          if (selected) {
            setState(() {
              _selectedStatusFilter = filterKey;
            });
          }
        },
      ),
    );
  }
}
