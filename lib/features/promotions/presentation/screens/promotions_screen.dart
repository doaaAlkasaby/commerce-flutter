import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_empty_widget.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import 'package:ecommerce/core/widgets/app_search_bar.dart';
import '../providers/promotions_provider.dart';
import '../widgets/campaign_mini_banner.dart';
import '../widgets/promotion_card_tile.dart';
import 'campaigns_screen.dart';
import 'promotion_detail_screen.dart';

class PromotionsScreen extends ConsumerStatefulWidget {
  const PromotionsScreen({super.key});

  @override
  ConsumerState<PromotionsScreen> createState() => _PromotionsScreenState();
}

class _PromotionsScreenState extends ConsumerState<PromotionsScreen> {
  @override
  Widget build(BuildContext context) {
    final promotionsAsync = ref.watch(promotionsControllerProvider);
    final campaignsAsync = ref.watch(campaignsControllerProvider);
    final activeFilter = ref.watch(promotionsFilterProvider);
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final templateOptions = [
      {'key': null, 'label': strings.get('all_templates')},
      {'key': 'BUY_X_GET_Y', 'label': 'Buy X Get Y'},
      {'key': 'BUNDLE', 'label': 'Bundle Set'},
      {'key': 'SPEND_GET', 'label': 'Spend & Get'},
      {'key': 'FREE_SHIPPING', 'label': 'Free Shipping'},
      {'key': 'MIX_MATCH', 'label': 'Mix & Match'},
      {'key': 'SELECT_GIFT', 'label': 'Select Gift'},
    ];

    return AppScaffold(
      appBar: AppBar(
        title: Text(
          strings.get('smart_offers'),
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.campaign_outlined, size: 22.sp(context)),
            tooltip: strings.get('campaigns_label'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CampaignsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.read(promotionsControllerProvider.notifier).refresh();
            ref.invalidate(campaignsControllerProvider);
          },
          child: Column(
            children: [
              // Search Header
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w(context),
                  vertical: 8.h(context),
                ),
                child: AppSearchBar(
                  hintText: strings.get('search_promotions_hint'),
                  onChanged: (val) {
                    ref.read(promotionsFilterProvider.notifier).updateFilter(
                          (state) => state.copyWith(search: val.trim()),
                        );
                  },
                  onFilterTap: () {},
                ),
              ),

              // Template Filter Chips Bar
              SizedBox(
                height: 38.h(context),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 16.w(context)),
                  itemCount: templateOptions.length,
                  itemBuilder: (context, index) {
                    final opt = templateOptions[index];
                    final isSelected = activeFilter.template == opt['key'];

                    return Padding(
                      padding: EdgeInsets.only(right: 8.w(context)),
                      child: FilterChip(
                        label: Text('${opt['label']}'),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : null,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 11.sp(context),
                        ),
                        onSelected: (_) {
                          ref.read(promotionsFilterProvider.notifier).updateFilter(
                                (state) => PromotionsFilterState(
                                  template: opt['key'],
                                  campaignId: activeFilter.campaignId,
                                  search: activeFilter.search,
                                ),
                              );
                        },
                      ),
                    );
                  },
                ),
              ),

              SizedBox(height: 10.h(context)),

              // Main Promotion List Content
              Expanded(
                child: promotionsAsync.when(
                  data: (paginated) {
                    final items = paginated.items;

                    if (items.isEmpty) {
                      return AppEmptyWidget(
                        title: strings.get('no_promotions_found'),
                        icon: Icons.local_offer_outlined,
                      );
                    }

                    final hasCampaigns =
                        campaignsAsync.value?.items.isNotEmpty == true;

                    return NotificationListener<ScrollNotification>(
                      onNotification: (scrollInfo) {
                        if (scrollInfo.metrics.pixels >=
                            scrollInfo.metrics.maxScrollExtent - 200) {
                          ref
                              .read(promotionsControllerProvider.notifier)
                              .loadNextPage();
                        }
                        return false;
                      },
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.all(16.w(context)),
                        itemCount: items.length + (hasCampaigns ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (hasCampaigns && index == 0) {
                            final campaigns = campaignsAsync.value!.items;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.get('campaigns_label'),
                                  style: context.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8.h(context)),
                                SizedBox(
                                  height: 80.h(context),
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: campaigns.length,
                                    itemBuilder: (ctx, cIdx) {
                                      final camp = campaigns[cIdx];
                                      return CampaignMiniBanner(
                                        campaign: camp,
                                        strings: strings,
                                        currentLang: currentLang,
                                        isDark: isDark,
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(height: 16.h(context)),
                              ],
                            );
                          }

                          final itemIndex = hasCampaigns ? index - 1 : index;
                          if (itemIndex < 0 || itemIndex >= items.length) {
                            return const SizedBox.shrink();
                          }

                          final promo = items[itemIndex];
                          return PromotionCardTile(
                            promotion: promo,
                            strings: strings,
                            currentLang: currentLang,
                            isDark: isDark,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PromotionDetailScreen(
                                    promotionId: promo.id,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  error: (e, st) => AppErrorWidget(
                    message: strings.failedToLoadSpecialOrders,
                    onRetry: () => ref
                        .read(promotionsControllerProvider.notifier)
                        .refresh(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
