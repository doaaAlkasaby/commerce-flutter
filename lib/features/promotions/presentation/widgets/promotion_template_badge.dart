import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';

class PromotionTemplateBadge extends ConsumerWidget {
  final String template;

  const PromotionTemplateBadge({super.key, required this.template});

  String _getLabel(String template, AppLanguage lang) {
    final isArabic = lang == AppLanguage.ar;
    switch (template.toUpperCase()) {
      case 'BUY_X_GET_Y':
        return isArabic ? 'اشتري واحصل على مجاناً' : 'Buy & Get Free';
      case 'ALL_REQUIRED':
        return isArabic ? 'اشتري المجموعة ووفّر' : 'Buy Set & Save';
      case 'CROSS_PRODUCT':
        return isArabic ? 'خصم متبادل' : 'Special Discount';
      case 'BUNDLE':
        return isArabic ? 'عرض الحزمة' : 'Bundle Offer';
      case 'SPEND_GET':
        return isArabic ? 'تسوق واكسب' : 'Spend & Save';
      case 'MIX_MATCH':
        return isArabic ? 'تشكيلة حسب اختيارك' : 'Mix & Match';
      case 'TIERED_QUANTITY':
        return isArabic ? 'خصم الكمية' : 'Quantity Savings';
      case 'SELECT_GIFT':
        return isArabic ? 'هدية مجانية' : 'Free Gift';
      case 'FREE_SHIPPING':
        return isArabic ? 'توصيل مجاني' : 'Free Delivery';
      default:
        return template;
    }
  }

  Color _getBadgeColor(String template) {
    switch (template.toUpperCase()) {
      case 'FREE_SHIPPING':
        return Colors.teal;
      case 'SELECT_GIFT':
        return Colors.purple;
      case 'BUY_X_GET_Y':
      case 'BUNDLE':
        return AppColors.primary;
      case 'SPEND_GET':
      case 'TIERED_QUANTITY':
        return AppColors.peach;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLang = ref.watch(languageProvider);
    final color = _getBadgeColor(template);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.w(context),
        vertical: 3.h(context),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8.w(context)),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        _getLabel(template, currentLang),
        style: context.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 10.sp(context),
        ),
      ),
    );
  }
}
