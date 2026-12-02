import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce/features/favorites/presentation/providers/favorites_provider.dart';
import 'package:ecommerce/features/home/presentation/widgets/product_card.dart';
import 'package:ecommerce/features/product/presentation/providers/similar_products_provider.dart';

class CartCrossSellSection extends ConsumerWidget {
  final String currencyStr;
  final AppStrings strings;
  final Function(String productId) onNavigateToDetails;

  const CartCrossSellSection({
    super.key,
    required this.currencyStr,
    required this.strings,
    required this.onNavigateToDetails,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recommendationsAsync = ref.watch(cartRecommendationsProvider);

    return recommendationsAsync.when(
      data: (products) {
        if (products.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.completeYourPurchase,
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.h(context)),
            SizedBox(
              height: 170.h(context),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: products.length,
                separatorBuilder: (_, __) => SizedBox(width: 12.w(context)),
                itemBuilder: (context, index) {
                  final item = products[index];
                  return SizedBox(
                    width: 120.w(context),
                    child: ProductCard(
                      product: item,
                      isRecommendationCard: true,
                      isSubSection: true,
                      onFavoriteTap: () async {
                        try {
                          final repo = ref.read(productRepositoryProvider);
                          await repo.toggleFavorite(item.id, !item.isFavorite);
                          ref.invalidate(cartRecommendationsProvider);
                          ref.invalidate(wishlistControllerProvider);
                        } catch (_) {}
                      },
                      onAddTap: () {
                        ref.invalidate(cartProvider);
                        ref.invalidate(cartRecommendationsProvider);
                      },
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 16.h(context)),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
