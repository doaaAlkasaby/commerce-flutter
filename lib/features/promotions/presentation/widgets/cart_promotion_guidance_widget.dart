import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/features/cart/models/cart_model.dart';
import '../screens/promotions_screen.dart';

class CartPromotionGuidanceWidget extends ConsumerWidget {
  final CartModel cart;

  const CartPromotionGuidanceWidget({super.key, required this.cart});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Check if cart has guidance or active promotions
    if (cart.items.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: EdgeInsets.only(bottom: 12.h(context)),
      padding: EdgeInsets.all(12.w(context)),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCardBg
            : AppColors.peach.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14.w(context)),
        border: Border.all(
          color: AppColors.peach.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.card_giftcard_outlined,
                color: AppColors.peach,
                size: 20.sp(context),
              ),
              SizedBox(width: 8.w(context)),
              Expanded(
                child: Text(
                  strings.get('smart_offers'),
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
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
                  strings.get('all_templates'),
                  style: context.textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
