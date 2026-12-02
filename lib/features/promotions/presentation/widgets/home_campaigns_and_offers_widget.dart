import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ecommerce/core/config/app_environment.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import '../providers/promotions_provider.dart';
import '../screens/campaign_detail_screen.dart';
import '../screens/promotion_detail_screen.dart';
import '../screens/promotions_screen.dart';
import 'promotion_product_banner.dart';

class HomeCampaignsBannerSlider extends ConsumerStatefulWidget {
  const HomeCampaignsBannerSlider({super.key});

  @override
  ConsumerState<HomeCampaignsBannerSlider> createState() =>
      _HomeCampaignsBannerSliderState();
}

class _HomeCampaignsBannerSliderState
    extends ConsumerState<HomeCampaignsBannerSlider> {
  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  void _startAutoSlide(int count) {
    _autoSlideTimer?.cancel();
    if (count <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      if (_pageController.hasClients) {
        final nextPage = (_currentPage + 1) % count;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToCampaign(String campaignId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CampaignDetailScreen(campaignId: campaignId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final homePromosAsync = ref.watch(homePromotionsProvider);
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isArabic = currentLang == AppLanguage.ar;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return homePromosAsync.when(
      data: (homeData) {
        final campaigns = homeData.activeCampaigns;
        if (campaigns.isEmpty) return const SizedBox.shrink();

        _startAutoSlide(campaigns.length);

        return Column(
          children: [
            SizedBox(
              height: 145.h(context),
              child: PageView.builder(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                itemCount: campaigns.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final camp = campaigns[index];
                  final title = camp.title(currentLang);
                  final description = camp.description(currentLang);

                  return GestureDetector(
                    onTap: () => _navigateToCampaign(camp.id),
                    child: Container(
                      margin: EdgeInsets.symmetric(horizontal: 4.w(context)),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? [const Color(0xFF2C1E30), const Color(0xFF1A121D)]
                              : [const Color(0xFF7A1C33), const Color(0xFF4A0E1C)],
                          begin: isArabic
                              ? Alignment.topRight
                              : Alignment.topLeft,
                          end: isArabic
                              ? Alignment.bottomLeft
                              : Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20.w(context)),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: Offset(0, 4.h(context)),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // Background Image with Dark Overlay
                          if (camp.imageUrl != null &&
                              camp.imageUrl!.isNotEmpty)
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(20.w(context)),
                                child: CachedNetworkImage(
                                  imageUrl: AppEnvironment.resolveImageUrl(
                                    camp.imageUrl!,
                                  ),
                                  fit: BoxFit.cover,
                                  color: Colors.black.withValues(alpha: 0.45),
                                  colorBlendMode: BlendMode.darken,
                                  errorWidget: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),

                          // Gradient Overlay for readability
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(20.w(context)),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.black.withValues(alpha: 0.7),
                                    Colors.black.withValues(alpha: 0.1),
                                  ],
                                  begin: isArabic
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  end: isArabic
                                      ? Alignment.centerLeft
                                      : Alignment.centerRight,
                                ),
                              ),
                            ),
                          ),

                          // Layered Content Text & CTA
                          Padding(
                            padding: EdgeInsets.all(16.w(context)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.whiteTitleLarge
                                      ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (description != null &&
                                    description.isNotEmpty) ...[
                                  SizedBox(height: 4.h(context)),
                                  Text(
                                    description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.textTheme.bodyMedium?.copyWith(
                                      color: Colors.white.withValues(alpha: 0.9),
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                                SizedBox(height: 10.h(context)),

                                // Rounded CTA Button
                                InkWell(
                                  onTap: () => _navigateToCampaign(camp.id),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w(context),
                                      vertical: 6.h(context),
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        16.w(context),
                                      ),
                                    ),
                                    child: Text(
                                      strings.get('explore_campaign'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontSize: 11.sp(context),
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (campaigns.length > 1) ...[
              SizedBox(height: 8.h(context)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  campaigns.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 3.w(context)),
                    width: _currentPage == i ? 18.w(context) : 6.w(context),
                    height: 6.h(context),
                    decoration: BoxDecoration(
                      color: _currentPage == i
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(3.w(context)),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class HomeSmartOffersSection extends ConsumerWidget {
  const HomeSmartOffersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homePromosAsync = ref.watch(homePromotionsProvider);
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return homePromosAsync.when(
      data: (homeData) {
        final promotions = homeData.featuredPromotions;
        if (promotions.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  strings.get('smart_offers'),
                  style: context.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PromotionsScreen(),
                      ),
                    );
                  },
                  child: Text(
                    strings.seeAll,
                    style: context.textTheme.primaryTitleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h(context)),
            SizedBox(
              height: 175.h(context),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: promotions.length,
                itemBuilder: (context, index) {
                  final promo = promotions[index];
                  return Padding(
                    padding: EdgeInsets.only(right: 12.w(context)),
                    child: PromotionProductBanner(
                      promotion: promo,
                      strings: strings,
                      currentLang: currentLang,
                      isDark: isDark,
                      width: 285.w(context),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PromotionDetailScreen(
                              promotionId: promo.id,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
