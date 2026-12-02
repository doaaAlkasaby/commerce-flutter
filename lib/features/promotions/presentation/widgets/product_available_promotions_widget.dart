import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import '../providers/promotions_provider.dart';
import '../screens/promotion_detail_screen.dart';
import 'promotion_card_tile.dart';

class ProductAvailablePromotionsWidget extends ConsumerWidget {
  final String productId;
  final String? variantId;

  const ProductAvailablePromotionsWidget({
    super.key,
    required this.productId,
    this.variantId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promosAsync = ref.watch(
      productPromotionsProvider((productId: productId, variantId: variantId)),
    );
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return promosAsync.when(
      data: (promotions) {
        if (promotions.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 16.h(context)),
            Row(
              children: [
                Icon(
                  Icons.local_offer_outlined,
                  size: 18.sp(context),
                  color: AppColors.primary,
                ),
                SizedBox(width: 6.w(context)),
                Text(
                  strings.get('smart_offers'),
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h(context)),
            ...promotions.map(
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
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
