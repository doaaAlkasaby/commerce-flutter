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

class PromotionCardTile extends StatelessWidget {
  final PromotionModel promotion;
  final AppStrings strings;
  final AppLanguage currentLang;
  final bool isDark;
  final VoidCallback onTap;

  const PromotionCardTile({
    super.key,
    required this.promotion,
    required this.strings,
    required this.currentLang,
    required this.isDark,
    required this.onTap,
  });

  List<String> _resolveProductImages() {
    final images = <String>[];
    for (final group in promotion.selectionGroups) {
      for (final prod in group.products) {
        if (prod.preferredImageUrl != null && prod.preferredImageUrl!.isNotEmpty) {
          images.add(AppEnvironment.resolveImageUrl(prod.preferredImageUrl!));
        }
      }
    }
    if (images.isEmpty) {
      for (final sel in promotion.selectors) {
        if (sel.imageUrl != null && sel.imageUrl!.isNotEmpty) {
          images.add(AppEnvironment.resolveImageUrl(sel.imageUrl!));
        }
      }
    }
    if (images.isEmpty && promotion.imageUrl != null && promotion.imageUrl!.isNotEmpty) {
      images.add(AppEnvironment.resolveImageUrl(promotion.imageUrl!));
    }
    return images;
  }

  @override
  Widget build(BuildContext context) {
    final title = promotion.title(currentLang);
    final description = promotion.description(currentLang);
    final campaignTitle = promotion.campaignTitle(currentLang);
    final productImages = _resolveProductImages();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.w(context)),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h(context)),
        padding: EdgeInsets.all(14.w(context)),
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
          children: [
            // Top Badge Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                PromotionTemplateBadge(template: promotion.template),
                if (campaignTitle != null && campaignTitle.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w(context),
                      vertical: 2.h(context),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.peach.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6.w(context)),
                    ),
                    child: Text(
                      campaignTitle,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: AppColors.peach,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),

            SizedBox(height: 10.h(context)),

            // Image & Title Body
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProductVisual(context, productImages),
                SizedBox(width: 12.w(context)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (description != null && description.isNotEmpty) ...[
                        SizedBox(height: 4.h(context)),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 10.h(context)),
            Divider(height: 1.h(context), color: Colors.grey.withValues(alpha: 0.15)),
            SizedBox(height: 8.h(context)),

            // Footer Validity & CTA
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      size: 14.sp(context),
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
                                  isArabic: currentLang == AppLanguage.ar,
                                ),
                              )
                          : strings.get('special_offer'),
                      style: context.textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 12.sp(context),
                  color: AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductVisual(BuildContext context, List<String> images) {
    if (images.isNotEmpty) {
      if (images.length == 1) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12.w(context)),
          child: CachedNetworkImage(
            imageUrl: images.first,
            width: 60.w(context),
            height: 60.w(context),
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => _placeholder(context),
          ),
        );
      }

      // Multiple participating products
      return SizedBox(
        width: 64.w(context),
        height: 60.w(context),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10.w(context)),
                child: CachedNetworkImage(
                  imageUrl: images[0],
                  width: 42.w(context),
                  height: 42.w(context),
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => _placeholder(context),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10.w(context)),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 2),
                    borderRadius: BorderRadius.circular(10.w(context)),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: images[1],
                    width: 40.w(context),
                    height: 40.w(context),
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => _placeholder(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      width: 60.w(context),
      height: 60.w(context),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.w(context)),
      ),
      child: Center(
        child: Icon(
          Icons.local_offer_outlined,
          color: AppColors.primary,
          size: 28.sp(context),
        ),
      ),
    );
  }
}
