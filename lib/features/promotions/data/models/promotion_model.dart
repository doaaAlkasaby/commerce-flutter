import 'package:ecommerce/core/localization/app_localizations.dart';
import 'campaign_model.dart';

class PromotionEligibilityModel {
  final bool isEligible;
  final String? reason;
  final String audience;

  const PromotionEligibilityModel({
    required this.isEligible,
    this.reason,
    required this.audience,
  });

  factory PromotionEligibilityModel.fromJson(Map<String, dynamic> json) {
    return PromotionEligibilityModel(
      isEligible: json['isEligible'] as bool? ?? false,
      reason: json['reason'] as String?,
      audience: json['audience'] as String? ?? 'ALL',
    );
  }
}

class PromotionShoppingModel {
  final String action;
  final bool atomicOfferSupported;
  final bool canBrowseEligibleVariants;
  final String? atomicUnavailableReason;

  const PromotionShoppingModel({
    required this.action,
    required this.atomicOfferSupported,
    required this.canBrowseEligibleVariants,
    this.atomicUnavailableReason,
  });

  factory PromotionShoppingModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PromotionShoppingModel(
        action: 'UNAVAILABLE',
        atomicOfferSupported: false,
        canBrowseEligibleVariants: false,
      );
    }
    const allowed = {
      'UNAVAILABLE',
      'CONTINUE_SHOPPING',
      'VIEW_CART',
      'SELECT_QUANTITY',
      'SELECT_GIFT',
      'CONFIGURE_SELECTIONS',
      'ADD_SELECTED_PRODUCTS',
      'ADD_OFFER',
    };
    final action = json['action']?.toString();
    if (action == null || !allowed.contains(action)) {
      throw const FormatException('Invalid promotion shopping action');
    }
    return PromotionShoppingModel(
      action: action,
      atomicOfferSupported: json['atomicOfferSupported'] as bool? ?? false,
      canBrowseEligibleVariants:
          json['canBrowseEligibleVariants'] as bool? ?? false,
      atomicUnavailableReason: json['atomicUnavailableReason']?.toString(),
    );
  }
}

class PromotionConditionItemModel {
  final String? selector;
  final int quantity;

  const PromotionConditionItemModel({this.selector, this.quantity = 1});

  factory PromotionConditionItemModel.fromJson(Map<String, dynamic> json) {
    return PromotionConditionItemModel(
      selector: json['selector'] as String?,
      quantity: json['quantity'] as int? ?? 1,
    );
  }
}

class PromotionQualificationModel {
  final String kind;
  final List<PromotionConditionItemModel> items;
  final String? minimumSpend;
  final int? requiredQuantity;

  const PromotionQualificationModel({
    required this.kind,
    this.items = const [],
    this.minimumSpend,
    this.requiredQuantity,
  });

  factory PromotionQualificationModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return PromotionQualificationModel(
      kind: json['kind'] as String? ?? 'UNCONDITIONAL',
      items: rawItems
          .map(
            (i) =>
                PromotionConditionItemModel.fromJson(i as Map<String, dynamic>),
          )
          .toList(),
      minimumSpend:
          json['minimumSpend'] as String? ?? json['minimum'] as String?,
      requiredQuantity:
          json['requiredQuantity'] as int? ?? json['quantity'] as int?,
    );
  }
}

class PromotionRewardModel {
  final String? kind;
  final String? amount;
  final double? percentage;
  final int? quantity;

  const PromotionRewardModel({
    this.kind,
    this.amount,
    this.percentage,
    this.quantity,
  });

  factory PromotionRewardModel.fromJson(Map<String, dynamic> json) {
    final rawBp = json['basisPoints'] as num?;
    final calcPct = rawBp != null ? (rawBp / 10000.0) * 100.0 : null;

    return PromotionRewardModel(
      kind: json['kind'] as String?,
      amount: json['amount'] as String?,
      percentage: (json['percentage'] as num?)?.toDouble() ?? calcPct,
      quantity: json['quantity'] as int?,
    );
  }
}

class PromotionSelectorModel {
  final String type;
  final String? productId;
  final String? productVariantId;
  final String? categoryId;
  final String? brandId;
  final String? imageUrl;
  final String? productName;

  const PromotionSelectorModel({
    required this.type,
    this.productId,
    this.productVariantId,
    this.categoryId,
    this.brandId,
    this.imageUrl,
    this.productName,
  });

  factory PromotionSelectorModel.fromJson(Map<String, dynamic> json) {
    final rawImg = json['imageUrl'] ?? json['image'] ?? json['productImageUrl'];
    return PromotionSelectorModel(
      type: json['type'] as String? ?? 'PRODUCT',
      productId: json['productId'] as String?,
      productVariantId:
          (json['productVariantId'] ?? json['variantId']) as String?,
      categoryId: json['categoryId'] as String?,
      brandId: json['brandId'] as String?,
      imageUrl: rawImg?.toString(),
      productName: (json['productName'] ?? json['name'] ?? json['title'])
          ?.toString(),
    );
  }
}

class PromotionVariantAttributeModel {
  final String name;
  final String value;

  const PromotionVariantAttributeModel({
    required this.name,
    required this.value,
  });

  factory PromotionVariantAttributeModel.fromJson(Map<String, dynamic> json) {
    return PromotionVariantAttributeModel(
      name: json['name']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
    );
  }
}

class PromotionProductPreviewModel {
  final String productId;
  final String? variantId;
  final String name;
  final String selectorKey;
  final String? productImageUrl;
  final String? variantImageUrl;
  final String? preferredImageUrl;
  final List<PromotionVariantAttributeModel> variantAttributes;
  final PromotionCatalogPricingModel? catalogPricing;

  const PromotionProductPreviewModel({
    required this.productId,
    this.variantId,
    required this.name,
    required this.selectorKey,
    this.productImageUrl,
    this.variantImageUrl,
    this.preferredImageUrl,
    this.variantAttributes = const [],
    this.catalogPricing,
  });

  factory PromotionProductPreviewModel.fromJson(Map<String, dynamic> json) {
    return PromotionProductPreviewModel(
      productId: json['productId']?.toString() ?? '',
      variantId: json['variantId']?.toString(),
      name: json['name']?.toString() ?? '',
      selectorKey: json['selectorKey']?.toString() ?? '',
      productImageUrl: json['productImageUrl']?.toString(),
      variantImageUrl: json['variantImageUrl']?.toString(),
      preferredImageUrl:
          json['preferredImageUrl']?.toString() ??
          json['variantImageUrl']?.toString() ??
          json['productImageUrl']?.toString(),
      variantAttributes:
          (json['variantAttributes'] as List<dynamic>?)
              ?.map(
                (a) => PromotionVariantAttributeModel.fromJson(
                  a as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
      catalogPricing: json['catalogPricing'] is Map<String, dynamic>
          ? PromotionCatalogPricingModel.fromJson(
              json['catalogPricing'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class PromotionSelectionGroupModel {
  final String id;
  final String role;
  final List<String> selectorKeys;
  final int? quantity;
  final bool truncated;
  final List<PromotionProductPreviewModel> products;

  const PromotionSelectionGroupModel({
    required this.id,
    required this.role,
    this.selectorKeys = const [],
    this.quantity,
    this.truncated = false,
    this.products = const [],
  });

  factory PromotionSelectionGroupModel.fromJson(Map<String, dynamic> json) {
    return PromotionSelectionGroupModel(
      id: json['id']?.toString() ?? '',
      role: json['role']?.toString() ?? 'REQUIRED_PRODUCT',
      selectorKeys:
          (json['selectorKeys'] as List<dynamic>?)
              ?.map((s) => s.toString())
              .toList() ??
          [],
      quantity: json['quantity'] as int?,
      truncated: json['truncated'] as bool? ?? false,
      products:
          (json['products'] as List<dynamic>?)
              ?.map(
                (p) => PromotionProductPreviewModel.fromJson(
                  p as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
    );
  }
}

class PromotionCatalogPricingModel {
  final String status;
  final String currency;
  final String? referenceUnitAmount;
  final String? currentUnitAmount;
  final String taxTreatment;

  const PromotionCatalogPricingModel({
    required this.status,
    required this.currency,
    required this.referenceUnitAmount,
    required this.currentUnitAmount,
    required this.taxTreatment,
  });

  factory PromotionCatalogPricingModel.fromJson(Map<String, dynamic> json) {
    final status = json['status']?.toString();
    final currency = json['currency']?.toString();
    if (status == null || currency == null || currency.length != 3) {
      throw const FormatException('Invalid promotion catalog pricing');
    }
    return PromotionCatalogPricingModel(
      status: status,
      currency: currency,
      referenceUnitAmount: json['referenceUnitAmount']?.toString(),
      currentUnitAmount: json['currentUnitAmount']?.toString(),
      taxTreatment: json['taxTreatment']?.toString() ?? 'DESTINATION_DEPENDENT',
    );
  }
}

class PromotionModel {
  final String id;
  final String titleAr;
  final String titleEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? imageUrl;
  final String template;
  final String publication;
  final String? startsAt;
  final String? endsAt;
  final String? campaignId;
  final String? campaignTitleAr;
  final String? campaignTitleEn;
  final String currency;
  final bool addEntireOfferSupported;
  final PromotionEligibilityModel eligibility;
  final PromotionQualificationModel qualification;
  final PromotionRewardModel reward;
  final List<PromotionSelectorModel> selectors;
  final List<PromotionSelectionGroupModel> selectionGroups;
  final PromotionShoppingModel shopping;
  final String? addOfferState;

  bool get permitsAtomicOffer =>
      shopping.atomicOfferSupported && addOfferState == 'CONDITIONAL';

  const PromotionModel({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    this.descriptionAr,
    this.descriptionEn,
    this.imageUrl,
    required this.template,
    required this.publication,
    this.startsAt,
    this.endsAt,
    this.campaignId,
    this.campaignTitleAr,
    this.campaignTitleEn,
    this.currency = 'KWD',
    this.addEntireOfferSupported = false,
    this.addOfferState,
    required this.eligibility,
    required this.qualification,
    required this.reward,
    this.selectors = const [],
    this.selectionGroups = const [],
    this.shopping = const PromotionShoppingModel(
      action: 'UNAVAILABLE',
      atomicOfferSupported: false,
      canBrowseEligibleVariants: false,
    ),
  });

  String title(AppLanguage lang) => lang == AppLanguage.ar ? titleAr : titleEn;

  String? description(AppLanguage lang) =>
      lang == AppLanguage.ar ? descriptionAr : descriptionEn;

  String? campaignTitle(AppLanguage lang) =>
      lang == AppLanguage.ar ? campaignTitleAr : campaignTitleEn;

  factory PromotionModel.fromJson(Map<String, dynamic> json) {
    return PromotionModel(
      id: json['id'] as String? ?? '',
      titleAr: json['titleAr'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      descriptionAr: json['descriptionAr'] as String?,
      descriptionEn: json['descriptionEn'] as String?,
      imageUrl: json['imageUrl'] as String?,
      template: json['template'] as String? ?? 'UNKNOWN',
      publication: json['publication'] as String? ?? 'UNKNOWN',
      startsAt: json['startsAt'] as String?,
      endsAt: json['endsAt'] as String?,
      campaignId: json['campaignId'] as String?,
      campaignTitleAr: json['campaignTitleAr'] as String?,
      campaignTitleEn: json['campaignTitleEn'] as String?,
      currency: (() {
        final currency = json['currency']?.toString();
        return currency ?? '';
      })(),
      addEntireOfferSupported:
          json['addEntireOfferSupported'] as bool? ?? false,
      eligibility: PromotionEligibilityModel.fromJson(
        json['eligibility'] as Map<String, dynamic>? ?? {},
      ),
      qualification: PromotionQualificationModel.fromJson(
        json['qualification'] as Map<String, dynamic>? ?? {},
      ),
      reward: PromotionRewardModel.fromJson(
        json['reward'] as Map<String, dynamic>? ?? {},
      ),
      selectors:
          (json['selectors'] as List<dynamic>?)
              ?.map(
                (s) =>
                    PromotionSelectorModel.fromJson(s as Map<String, dynamic>),
              )
              .toList() ??
          [],
      selectionGroups:
          (json['selectionGroups'] as List<dynamic>?)
              ?.map(
                (g) => PromotionSelectionGroupModel.fromJson(
                  g as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
      addOfferState: (json['actions'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .where((action) => action['action'] == 'ADD_OFFER')
          .firstOrNull?['state']
          ?.toString(),
      shopping: PromotionShoppingModel.fromJson(
        json['shopping'] as Map<String, dynamic>?,
      ),
    );
  }
}

class PaginatedPromotionsModel {
  final List<PromotionModel> items;
  final int page;
  final int limit;
  final int totalItems;
  final int totalPages;

  const PaginatedPromotionsModel({
    required this.items,
    required this.page,
    required this.limit,
    required this.totalItems,
    required this.totalPages,
  });

  factory PaginatedPromotionsModel.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};
    final itemsList = json['items'] as List<dynamic>? ?? [];

    return PaginatedPromotionsModel(
      items: itemsList
          .map((i) => PromotionModel.fromJson(i as Map<String, dynamic>))
          .toList(),
      page: pagination['page'] as int? ?? 1,
      limit: pagination['limit'] as int? ?? 20,
      totalItems: pagination['totalItems'] as int? ?? itemsList.length,
      totalPages: pagination['totalPages'] as int? ?? 1,
    );
  }
}

class HomePromotionsModel {
  final List<PromotionModel> featuredPromotions;
  final List<CampaignModel> activeCampaigns;

  const HomePromotionsModel({
    this.featuredPromotions = const [],
    this.activeCampaigns = const [],
  });

  factory HomePromotionsModel.fromJson(Map<String, dynamic> json) {
    final rawPromotions =
        json['promotions'] as List<dynamic>? ??
        json['featuredPromotions'] as List<dynamic>? ??
        [];
    final rawCampaigns =
        json['campaigns'] as List<dynamic>? ??
        json['activeCampaigns'] as List<dynamic>? ??
        [];

    return HomePromotionsModel(
      featuredPromotions: rawPromotions
          .map((i) => PromotionModel.fromJson(i as Map<String, dynamic>))
          .toList(),
      activeCampaigns: rawCampaigns
          .map((i) => CampaignModel.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }
}
