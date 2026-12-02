import 'package:ecommerce/core/localization/app_localizations.dart';
import 'promotion_model.dart';

class CampaignModel {
  final String id;
  final String titleAr;
  final String titleEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? imageUrl;
  final String? startsAt;
  final String? endsAt;
  final int promotionsCount;
  final List<PromotionModel> promotions;

  const CampaignModel({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    this.descriptionAr,
    this.descriptionEn,
    this.imageUrl,
    this.startsAt,
    this.endsAt,
    this.promotionsCount = 0,
    this.promotions = const [],
  });

  String title(AppLanguage lang) => lang == AppLanguage.ar ? titleAr : titleEn;

  String? description(AppLanguage lang) =>
      lang == AppLanguage.ar ? descriptionAr : descriptionEn;

  factory CampaignModel.fromJson(Map<String, dynamic> json) {
    return CampaignModel(
      id: json['id'] as String? ?? '',
      titleAr: json['titleAr'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      descriptionAr: json['descriptionAr'] as String?,
      descriptionEn: json['descriptionEn'] as String?,
      imageUrl: json['imageUrl'] as String?,
      startsAt: json['startsAt'] as String?,
      endsAt: json['endsAt'] as String?,
      promotionsCount: json['promotionsCount'] as int? ?? 0,
      promotions: (json['promotions'] as List<dynamic>?)
              ?.map((p) => PromotionModel.fromJson(p as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class PaginatedCampaignsModel {
  final List<CampaignModel> items;
  final int page;
  final int limit;
  final int totalItems;
  final int totalPages;

  const PaginatedCampaignsModel({
    required this.items,
    required this.page,
    required this.limit,
    required this.totalItems,
    required this.totalPages,
  });

  factory PaginatedCampaignsModel.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};
    final itemsList = json['items'] as List<dynamic>? ?? [];

    return PaginatedCampaignsModel(
      items: itemsList
          .map((i) => CampaignModel.fromJson(i as Map<String, dynamic>))
          .toList(),
      page: pagination['page'] as int? ?? 1,
      limit: pagination['limit'] as int? ?? 20,
      totalItems: pagination['totalItems'] as int? ?? itemsList.length,
      totalPages: pagination['totalPages'] as int? ?? 1,
    );
  }
}
