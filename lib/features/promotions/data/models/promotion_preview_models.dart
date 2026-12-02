import 'promotion_model.dart';

class PromotionPreviewItemRequest {
  final String variantId;
  final int quantity;

  const PromotionPreviewItemRequest({
    required this.variantId,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
    'variantId': variantId,
    'quantity': quantity,
  };
}

class PromotionPreviewSelectedGiftRequest {
  final String key;
  final String variantId;

  const PromotionPreviewSelectedGiftRequest({
    required this.key,
    required this.variantId,
  });

  Map<String, dynamic> toJson() => {'key': key, 'variantId': variantId};
}

class PromotionPreviewRequestModel {
  final int groups;
  final List<PromotionPreviewItemRequest> items;
  final List<String>? mixVariantIds;
  final PromotionPreviewSelectedGiftRequest? selectedGift;
  final bool consentToPaidRewards;
  final String? shippingAddressId;

  const PromotionPreviewRequestModel({
    this.groups = 1,
    this.items = const [],
    this.mixVariantIds,
    this.selectedGift,
    this.consentToPaidRewards = false,
    this.shippingAddressId,
  });

  factory PromotionPreviewRequestModel.fromJson(Map<String, dynamic> json) {
    final gift = json['selectedGift'] as Map<String, dynamic>?;
    return PromotionPreviewRequestModel(
      groups: json['groups'] as int,
      items: (json['items'] as List)
          .map(
            (item) => PromotionPreviewItemRequest(
              variantId: item['variantId'] as String,
              quantity: item['quantity'] as int,
            ),
          )
          .toList(),
      mixVariantIds: (json['mixVariantIds'] as List?)?.cast<String>(),
      selectedGift: gift == null
          ? null
          : PromotionPreviewSelectedGiftRequest(
              key: gift['key'] as String,
              variantId: gift['variantId'] as String,
            ),
      consentToPaidRewards: json['consentToPaidRewards'] as bool,
      shippingAddressId: json['shippingAddressId'] as String?,
    );
  }

  Map<String, dynamic> toAddOfferJson(String promotionId) => {
    'action': 'ADD_OFFER',
    'promotionId': promotionId,
    ...toJson(),
  };

  Map<String, dynamic> toJson() => {
    'groups': groups,
    'items': items.map((i) => i.toJson()).toList(),
    if (mixVariantIds != null && mixVariantIds!.isNotEmpty)
      'mixVariantIds': mixVariantIds,
    if (selectedGift != null) 'selectedGift': selectedGift!.toJson(),
    'consentToPaidRewards': consentToPaidRewards,
    if (shippingAddressId != null && shippingAddressId!.isNotEmpty)
      'shippingAddressId': shippingAddressId,
  };
}

class PromotionRequestPayload {
  final List<PromotionPreviewItemRequest> items;
  final List<String>? mixVariantIds;
  final PromotionPreviewSelectedGiftRequest? selectedGift;
  final bool consentToPaidRewards;
  final String? shippingAddressId;

  const PromotionRequestPayload({
    required this.items,
    this.mixVariantIds,
    this.selectedGift,
    this.consentToPaidRewards = false,
    this.shippingAddressId,
  });
}

PromotionRequestPayload buildPromotionRequestPayload(
  PromotionModel promo, {
  Map<String, String>? selectedVariants,
  String? selectedGiftKey,
  String? selectedGiftVariantId,
  bool consentToPaidRewards = false,
  String? shippingAddressId,
}) {
  final items = <PromotionPreviewItemRequest>[];
  final mixIds = <String>[];
  PromotionPreviewSelectedGiftRequest? giftRequest;

  if (selectedGiftKey != null && selectedGiftVariantId != null) {
    giftRequest = PromotionPreviewSelectedGiftRequest(
      key: selectedGiftKey,
      variantId: selectedGiftVariantId,
    );
  }

  for (final group in promo.selectionGroups) {
    // 1. FREE_REWARD: Derived automatically by backend -> DO NOT add to paid items!
    if (group.role == 'FREE_REWARD' || group.role == 'SELECTABLE_GIFT') {
      continue;
    }

    // 2. DISCOUNTED_REWARD: Add to items ONLY if user consented to paid reward additions
    if (group.role == 'DISCOUNTED_REWARD' && !consentToPaidRewards) {
      continue;
    }

    // 3. ELIGIBLE_ALTERNATIVE / MIX_MATCH: Customer must explicitly select items
    if (group.role == 'ELIGIBLE_ALTERNATIVE' ||
        group.role == 'BUNDLE_ALTERNATIVE' ||
        promo.template == 'MIX_MATCH') {
      if (selectedVariants != null) {
        for (final prod in group.products) {
          final chosenVId = selectedVariants[prod.selectorKey];
          if (chosenVId != null && chosenVId.isNotEmpty) {
            final targetQty =
                group.quantity ?? promo.qualification.requiredQuantity ?? 1;
            if (!items.any((i) => i.variantId == chosenVId)) {
              items.add(
                PromotionPreviewItemRequest(
                  variantId: chosenVId,
                  quantity: targetQty,
                ),
              );
            }
            if (!mixIds.contains(chosenVId)) {
              mixIds.add(chosenVId);
            }
          }
        }
      }
      continue;
    }

    // 4. REQUIRED_PRODUCT / BUNDLE_COMPONENT:
    for (final prod in group.products) {
      final vId = selectedVariants?[prod.selectorKey] ?? prod.variantId;
      if (vId != null && vId.isNotEmpty) {
        final existingIdx = items.indexWhere((i) => i.variantId == vId);
        final targetQty = group.quantity ?? 1;

        if (existingIdx < 0) {
          items.add(
            PromotionPreviewItemRequest(variantId: vId, quantity: targetQty),
          );
        }
      }
    }
  }

  // Fallback if selectionGroups was empty: parse selectors
  if (promo.selectionGroups.isEmpty && promo.selectors.isNotEmpty) {
    for (final sel in promo.selectors) {
      final key = sel.productId ?? 'sel';
      final vId = selectedVariants?[key] ?? sel.productVariantId;
      if (vId != null && vId.isNotEmpty) {
        items.add(PromotionPreviewItemRequest(variantId: vId, quantity: 1));
      }
    }
  }

  return PromotionRequestPayload(
    items: items,
    mixVariantIds:
        (promo.qualification.kind == 'MIX_MATCH' ||
                promo.template == 'MIX_MATCH') &&
            mixIds.isNotEmpty
        ? mixIds
        : null,
    selectedGift: giftRequest,
    consentToPaidRewards: consentToPaidRewards,
    shippingAddressId: shippingAddressId,
  );
}

class PromotionPreviewActionModel {
  final String state;
  final String? reason;

  const PromotionPreviewActionModel({required this.state, this.reason});

  factory PromotionPreviewActionModel.fromJson(Map<String, dynamic> json) {
    return PromotionPreviewActionModel(
      state: json['state']?.toString() ?? 'UNAVAILABLE',
      reason: json['reason']?.toString(),
    );
  }
}

class PromotionPreviewOfferTotalsModel {
  final String? beforePromotionAmount;
  final String? adjustedMerchandiseAmount;
  final String? savingsAmount;

  const PromotionPreviewOfferTotalsModel({
    required this.beforePromotionAmount,
    required this.adjustedMerchandiseAmount,
    required this.savingsAmount,
  });

  factory PromotionPreviewOfferTotalsModel.fromJson(Map<String, dynamic> json) {
    return PromotionPreviewOfferTotalsModel(
      beforePromotionAmount: json['beforePromotionAmount']?.toString(),
      adjustedMerchandiseAmount: json['adjustedMerchandiseAmount']?.toString(),
      savingsAmount: json['savingsAmount']?.toString(),
    );
  }
}

class PromotionPreviewSpendModel {
  final String? thresholdAmount;
  final String? eligibleAmount;
  final String? remainingAmount;

  const PromotionPreviewSpendModel({
    required this.thresholdAmount,
    this.eligibleAmount,
    this.remainingAmount,
  });

  factory PromotionPreviewSpendModel.fromJson(Map<String, dynamic> json) {
    return PromotionPreviewSpendModel(
      thresholdAmount: json['thresholdAmount']?.toString(),
      eligibleAmount: json['eligibleAmount']?.toString(),
      remainingAmount: json['remainingAmount']?.toString(),
    );
  }
}

class PromotionPreviewResponseModel {
  final String promotionId;
  final String currency;
  final int applications;
  final bool revalidationRequired;
  final PromotionPreviewActionModel action;
  final PromotionPreviewOfferTotalsModel? selectedOfferTotals;
  final PromotionPreviewSpendModel? spend;
  final List<String> reasons;
  final List<PromotionPreviewRewardModel> rewards;

  bool permitsAdd(int groups) =>
      action.state == 'CONDITIONAL' &&
      (action.reason == null || action.reason == 'GIFT_TAX_CONSENT_REQUIRED') &&
      applications >= groups;

  const PromotionPreviewResponseModel({
    required this.promotionId,
    required this.currency,
    required this.applications,
    required this.revalidationRequired,
    required this.action,
    this.selectedOfferTotals,
    this.spend,
    this.reasons = const [],
    this.rewards = const [],
  });

  factory PromotionPreviewResponseModel.fromJson(Map<String, dynamic> json) {
    return PromotionPreviewResponseModel(
      promotionId: json['promotionId']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'KWD',
      applications: json['applications'] as int? ?? 0,
      revalidationRequired: json['revalidationRequired'] as bool? ?? false,
      action: PromotionPreviewActionModel.fromJson(
        json['action'] as Map<String, dynamic>? ?? {},
      ),
      selectedOfferTotals: json['selectedOfferTotals'] != null
          ? PromotionPreviewOfferTotalsModel.fromJson(
              json['selectedOfferTotals'] as Map<String, dynamic>,
            )
          : null,
      reasons: [
        ...?((json['prospectiveCart']?['pricing']?['reasons']) as List?)
            ?.whereType<String>(),
        ...?((json['guidance']?['recommendations']) as List?)
            ?.where((entry) => entry['promotionId'] == json['promotionId'])
            .map((entry) => entry['reason'])
            .whereType<String>(),
      ],
      rewards: (json['rewards'] as List? ?? [])
          .map(
            (entry) => PromotionPreviewRewardModel(
              catalogAmount: entry['catalogLineAmount']?.toString(),
              charge: entry['merchandiseCharge']?.toString(),
              free: entry['free'] == true,
            ),
          )
          .toList(),
      spend: json['spend'] != null
          ? PromotionPreviewSpendModel.fromJson(
              json['spend'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class PromotionPreviewRewardModel {
  final String? catalogAmount;
  final String? charge;
  final bool free;

  const PromotionPreviewRewardModel({
    this.catalogAmount,
    this.charge,
    required this.free,
  });
}

class CatalogPricingModel {
  final String status;
  final String currency;
  final String? referenceUnitAmount;
  final String? currentUnitAmount;

  const CatalogPricingModel({
    required this.status,
    required this.currency,
    this.referenceUnitAmount,
    this.currentUnitAmount,
  });

  factory CatalogPricingModel.fromJson(Map<String, dynamic> json) {
    return CatalogPricingModel(
      status: json['status']?.toString() ?? 'PRICED',
      currency: json['currency']?.toString() ?? 'KWD',
      referenceUnitAmount: json['referenceUnitAmount']?.toString(),
      currentUnitAmount: json['currentUnitAmount']?.toString(),
    );
  }
}

class SelectorVariantItemModel {
  final String variantId;
  final String productId;
  final String name;
  final String selectorKey;
  final String? preferredImageUrl;
  final CatalogPricingModel? catalogPricing;
  final List<PromotionVariantAttributeModel> variantAttributes;

  const SelectorVariantItemModel({
    required this.variantId,
    required this.productId,
    required this.name,
    required this.selectorKey,
    this.preferredImageUrl,
    this.catalogPricing,
    this.variantAttributes = const [],
  });

  factory SelectorVariantItemModel.fromJson(Map<String, dynamic> json) {
    return SelectorVariantItemModel(
      variantId: json['variantId']?.toString() ?? '',
      productId: json['productId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      selectorKey: json['selectorKey']?.toString() ?? '',
      preferredImageUrl:
          json['preferredImageUrl']?.toString() ??
          json['variantImageUrl']?.toString() ??
          json['productImageUrl']?.toString(),
      catalogPricing: json['catalogPricing'] != null
          ? CatalogPricingModel.fromJson(
              json['catalogPricing'] as Map<String, dynamic>,
            )
          : null,
      variantAttributes:
          (json['variantAttributes'] as List<dynamic>?)
              ?.map(
                (a) => PromotionVariantAttributeModel.fromJson(
                  a as Map<String, dynamic>,
                ),
              )
              .toList() ??
          [],
    );
  }
}

class PaginatedSelectorVariantsModel {
  final List<SelectorVariantItemModel> items;
  final String? nextCursor;

  const PaginatedSelectorVariantsModel({required this.items, this.nextCursor});

  factory PaginatedSelectorVariantsModel.fromJson(Map<String, dynamic> json) {
    final rawList = json['items'] as List<dynamic>? ?? [];
    return PaginatedSelectorVariantsModel(
      items: rawList
          .map(
            (i) => SelectorVariantItemModel.fromJson(i as Map<String, dynamic>),
          )
          .toList(),
      nextCursor: json['nextCursor']?.toString(),
    );
  }
}

class PromotionCartActionResultModel {
  final bool success;
  final String? message;
  final String? code;
  final Map<String, dynamic>? data;

  const PromotionCartActionResultModel({
    required this.success,
    this.message,
    this.code,
    this.data,
  });

  factory PromotionCartActionResultModel.fromResponse(
    Map<String, dynamic> json,
  ) {
    return PromotionCartActionResultModel(
      success: json['success'] as bool? ?? false,
      message: json['message']?.toString(),
      code: json['code']?.toString(),
      data: json['data'] as Map<String, dynamic>?,
    );
  }
}
