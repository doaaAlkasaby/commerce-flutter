import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import '../screens/promotions_screen.dart';

class SmartOffersHomeBanner extends ConsumerWidget {
  const SmartOffersHomeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const PromotionsScreen(),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16.w(context)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 14.w(context),
          vertical: 10.h(context),
        ),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkCardBg
              : AppColors.peach.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16.w(context)),
          border: Border.all(
            color: isDark
                ? AppColors.peach.withValues(alpha: 0.3)
                : AppColors.peach.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38.w(context),
              height: 38.w(context),
              decoration: BoxDecoration(
                color: AppColors.peach.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.local_offer_outlined,
                  size: 20.sp(context),
                  color: AppColors.peach,
                ),
              ),
            ),
            SizedBox(width: 12.w(context)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.get('smart_offers'),
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 2.h(context)),
                  Text(
                    strings.get('all_templates'),
                    style: context.textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14.sp(context),
              color: AppColors.peach,
            ),
          ],
        ),
      ),
    );
  }
}
