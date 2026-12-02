import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:ecommerce/core/config/app_environment.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/app_date_utils.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import '../../data/models/promotion_model.dart';
import 'promotion_template_badge.dart';

class PromotionProductBanner extends StatelessWidget {
  final PromotionModel promotion;
  final AppStrings strings;
  final AppLanguage currentLang;
  final bool isDark;
  final VoidCallback onTap;
  final double? width;

  const PromotionProductBanner({
    super.key,
    required this.promotion,
    required this.strings,
    required this.currentLang,
    required this.isDark,
    required this.onTap,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final title = promotion.title(currentLang);
    final isArabic = currentLang == AppLanguage.ar;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.w(context)),
      child: Container(
        width: width ?? 290.w(context),
        padding: EdgeInsets.all(12.w(context)),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCardBg : Colors.white,
          borderRadius: BorderRadius.circular(16.w(context)),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
              blurRadius: 8.w(context),
              offset: Offset(0, 3.h(context)),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Row: Benefit Badge & Campaign Title Tag
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                PromotionTemplateBadge(template: promotion.template),
                if (promotion.campaignTitle(currentLang) != null &&
                    promotion.campaignTitle(currentLang)!.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w(context),
                      vertical: 2.h(context),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.peach.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6.w(context)),
                    ),
                    child: Text(
                      promotion.campaignTitle(currentLang)!,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: AppColors.peach,
                        fontWeight: FontWeight.bold,
                        fontSize: 9.sp(context),
                      ),
                    ),
                  ),
              ],
            ),

            SizedBox(height: 8.h(context)),

            // Middle Visual Composition: Product Groups
            SizedBox(
              height: 64.h(context),
              child: _buildProductComposition(context, isArabic),
            ),

            SizedBox(height: 6.h(context)),

            // Title
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 13.sp(context),
              ),
            ),

            SizedBox(height: 6.h(context)),
            Divider(
              height: 1.h(context),
              color: Colors.grey.withValues(alpha: 0.15),
            ),
            SizedBox(height: 6.h(context)),

            // Footer Row: Validity & Chevron
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      size: 13.sp(context),
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                    SizedBox(width: 4.w(context)),
                    Text(
                      promotion.endsAt != null
                          ? strings.get('valid_until').replaceAll(
                                '{date}',
                                AppDateUtils.formatDate(
                                  promotion.endsAt!,
                                  format: 'dd MMM yyyy',
                                  isArabic: isArabic,
                                ),
                              )
                          : strings.get('smart_offers'),
                      style: context.textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        fontSize: 9.sp(context),
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 11.sp(context),
                  color: AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductComposition(BuildContext context, bool isArabic) {
    final groups = promotion.selectionGroups;

    if (groups.isNotEmpty) {
      final groupWidgets = <Widget>[];

      for (int i = 0; i < groups.length; i++) {
        final group = groups[i];
        if (group.products.isNotEmpty) {
          final prod = group.products.first;
          final imgUrl = prod.preferredImageUrl != null &&
                  prod.preferredImageUrl!.isNotEmpty
              ? AppEnvironment.resolveImageUrl(prod.preferredImageUrl!)
              : null;

          if (i > 0) {
            groupWidgets.add(
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w(context)),
                child: Text(
                  '+',
                  style: TextStyle(
                    fontSize: 14.sp(context),
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            );
          }

          groupWidgets.add(
            _buildSingleProductBox(
              context: context,
              imageUrl: imgUrl,
              role: group.role,
              quantity: group.quantity,
            ),
          );
        }
      }

      if (groupWidgets.isNotEmpty) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: groupWidgets,
        );
      }
    }

    // Fallback if selectionGroups is empty: check selectors or imageUrl
    String? fallbackImage;
    if (promotion.imageUrl != null && promotion.imageUrl!.isNotEmpty) {
      fallbackImage = AppEnvironment.resolveImageUrl(promotion.imageUrl!);
    } else {
      for (final sel in promotion.selectors) {
        if (sel.imageUrl != null && sel.imageUrl!.isNotEmpty) {
          fallbackImage = AppEnvironment.resolveImageUrl(sel.imageUrl!);
          break;
        }
      }
    }

    return _buildSingleProductBox(
      context: context,
      imageUrl: fallbackImage,
      role: 'REQUIRED_PRODUCT',
      quantity: 1,
    );
  }

  Widget _buildSingleProductBox({
    required BuildContext context,
    required String? imageUrl,
    required String role,
    required int? quantity,
  }) {
    final isFree = role == 'FREE_REWARD' || role == 'SELECTABLE_GIFT';
    final isDiscounted = role == 'DISCOUNTED_REWARD';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 58.w(context),
          height: 58.w(context),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10.w(context)),
            border: Border.all(
              color: isFree
                  ? Colors.green.withValues(alpha: 0.5)
                  : Colors.grey.withValues(alpha: 0.2),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10.w(context)),
            child: imageUrl != null && imageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => _placeholderIcon(context),
                  )
                : _placeholderIcon(context),
          ),
        ),

        // Quantity Badge (e.g. 2x)
        if (quantity != null && quantity > 1)
          Positioned(
            top: -4.h(context),
            left: -4.w(context),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 4.w(context),
                vertical: 1.h(context),
              ),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(4.w(context)),
              ),
              child: Text(
                '${quantity}x',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9.sp(context),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

        // Role Badge (FREE / DISCOUNT)
        if (isFree || isDiscounted)
          Positioned(
            bottom: -4.h(context),
            right: -4.w(context),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 4.w(context),
                vertical: 1.h(context),
              ),
              decoration: BoxDecoration(
                color: isFree ? Colors.green : AppColors.peach,
                borderRadius: BorderRadius.circular(4.w(context)),
              ),
              child: Text(
                isFree ? 'FREE' : 'OFF',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 8.sp(context),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _placeholderIcon(BuildContext context) {
    return Center(
      child: Icon(
        Icons.local_offer_outlined,
        color: AppColors.primary,
        size: 24.sp(context),
      ),
    );
  }
}
