import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_empty_widget.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import '../providers/promotions_provider.dart';
import 'campaign_detail_screen.dart';

class CampaignsScreen extends ConsumerWidget {
  const CampaignsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaignsAsync = ref.watch(campaignsControllerProvider);
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      appBar: AppBar(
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
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(campaignsControllerProvider);
          },
          child: campaignsAsync.when(
            data: (paginated) {
              final items = paginated.items;

              if (items.isEmpty) {
                return AppEmptyWidget(
                  title: strings.get('no_promotions_found'),
                  icon: Icons.campaign_outlined,
                );
              }

              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.all(16.w(context)),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final camp = items[index];

                  return Container(
                    margin: EdgeInsets.only(bottom: 12.h(context)),
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CampaignDetailScreen(
                              campaignId: camp.id,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(16.w(context)),
                      child: Container(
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
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.2 : 0.03,
                              ),
                              blurRadius: 8.w(context),
                              offset: Offset(0, 3.h(context)),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46.w(context),
                              height: 46.w(context),
                              decoration: BoxDecoration(
                                color: AppColors.peach.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.campaign_outlined,
                                color: AppColors.peach,
                                size: 24.sp(context),
                              ),
                            ),
                            SizedBox(width: 12.w(context)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    camp.title(currentLang),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.textTheme.titleMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (camp.description(currentLang) !=
                                      null) ...[
                                    SizedBox(height: 2.h(context)),
                                    Text(
                                      camp.description(currentLang)!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.textTheme.bodySmall
                                          ?.copyWith(
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                  ],
                                  SizedBox(height: 4.h(context)),
                                  Text(
                                    '${camp.promotionsCount} ${strings.get("items_count_suffix")}',
                                    style: context.textTheme.labelSmall
                                        ?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 14.sp(context),
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => AppErrorWidget(
              message: strings.failedToLoadSpecialOrders,
              onRetry: () => ref.invalidate(campaignsControllerProvider),
            ),
          ),
        ),
      ),
    );
  }
}
