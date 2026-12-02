import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import '../providers/promotions_provider.dart';
import '../widgets/promotion_card_tile.dart';
import 'promotion_detail_screen.dart';

class CampaignDetailScreen extends ConsumerWidget {
  final String campaignId;

  const CampaignDetailScreen({super.key, required this.campaignId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaignAsync = ref.watch(campaignDetailProvider(campaignId));
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      appBar: AppBar(
        leading: Container(
          margin: EdgeInsets.all(8.w(context)),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface
                : Colors.white.withValues(alpha: 0.8),
            shape: BoxShape.circle,
            border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
          ),
          child: const BackButton(),
        ),
        title: Text(
          strings.get('campaigns_label'),
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: campaignAsync.when(
          data: (campaign) {
            if (campaign == null) {
              return Center(child: Text(strings.failedToLoadSpecialOrders));
            }

            final title = campaign.title(currentLang);
            final description = campaign.description(currentLang);

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.all(16.w(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (campaign.imageUrl != null &&
                      campaign.imageUrl!.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16.w(context)),
                      child: Image.network(
                        campaign.imageUrl!,
                        width: double.infinity,
                        height: 160.h(context),
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(height: 16.h(context)),
                  ],

                  Text(
                    title,
                    style: context.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  if (description != null && description.isNotEmpty) ...[
                    SizedBox(height: 6.h(context)),
                    Text(
                      description,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],

                  SizedBox(height: 20.h(context)),

                  Text(
                    strings.get('smart_offers'),
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 10.h(context)),

                  ...campaign.promotions.map(
                    (promo) => PromotionCardTile(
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
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => AppErrorWidget(
            message: strings.failedToLoadSpecialOrders,
            onRetry: () => ref.invalidate(campaignDetailProvider(campaignId)),
          ),
        ),
      ),
    );
  }
}
