import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:ecommerce/core/config/app_environment.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import '../../data/models/campaign_model.dart';
import '../screens/campaign_detail_screen.dart';

class CampaignMiniBanner extends StatelessWidget {
  final CampaignModel campaign;
  final AppStrings strings;
  final AppLanguage currentLang;
  final bool isDark;

  const CampaignMiniBanner({
    super.key,
    required this.campaign,
    required this.strings,
    required this.currentLang,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final title = campaign.title(currentLang);
    final isArabic = currentLang == AppLanguage.ar;

    return Container(
      width: 220.w(context),
      margin: EdgeInsets.only(right: 10.w(context)),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CampaignDetailScreen(
                campaignId: campaign.id,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(14.w(context)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.w(context)),
            gradient: const LinearGradient(
              colors: [Color(0xFF7A1C33), Color(0xFF4A0E1C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 6.w(context),
                offset: Offset(0, 3.h(context)),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Background Artwork Image
              if (campaign.imageUrl != null && campaign.imageUrl!.isNotEmpty)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14.w(context)),
                    child: CachedNetworkImage(
                      imageUrl: AppEnvironment.resolveImageUrl(
                        campaign.imageUrl!,
                      ),
                      fit: BoxFit.cover,
                      color: Colors.black.withValues(alpha: 0.45),
                      colorBlendMode: BlendMode.darken,
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),

              // Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14.w(context)),
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.7),
                        Colors.black.withValues(alpha: 0.2),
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

              // Content Details
              Padding(
                padding: EdgeInsets.all(10.w(context)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.whiteTitleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2.h(context)),
                    Text(
                      '${campaign.promotionsCount} ${strings.get("offers")}',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
