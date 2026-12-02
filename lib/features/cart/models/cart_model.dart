import 'package:ecommerce/core/config/app_environment.dart';

class CartProductModel {
  final String id;
  final String name;
  final String slug;
  final String basePrice;
  final String? imageUrl;

  const CartProductModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.basePrice,
    this.imageUrl,
  });

  factory CartProductModel.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['imageUrl']?.toString();
    return CartProductModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      basePrice: json['basePrice']?.toString() ?? '0.00',
      imageUrl: rawUrl != null && rawUrl.trim().isNotEmpty
          ? AppEnvironment.resolveImageUrl(rawUrl.trim())
          : null,
    );
  }
}

class CartImageModel {
  final String url;
  final int sortOrder;
  final bool isPrimary;

  const CartImageModel({
    required this.url,
    this.sortOrder = 0,
    this.isPrimary = false,
  });

  factory CartImageModel.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['url']?.toString() ?? '';
    return CartImageModel(
      url: rawUrl.trim().isNotEmpty
          ? AppEnvironment.resolveImageUrl(rawUrl.trim())
          : '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isPrimary: json['isPrimary'] as bool? ?? false,
    );
  }
}

class CartVariantModel {
  final String id;
  final String sku;
  final String price;
  final CartProductModel product;
  final List<CartImageModel> images;

  const CartVariantModel({
    required this.id,
    required this.sku,
    required this.price,
    required this.product,
    required this.images,
  });

  String? get resolvedImageUrl {
    final validImages = images
        .where((img) => img.url.trim().isNotEmpty)
        .toList();

    if (validImages.isNotEmpty) {
      final primaryList = validImages.where((img) => img.isPrimary).toList();
      if (primaryList.isNotEmpty) {
        return primaryList.first.url;
      }

      final sortedImages = List<CartImageModel>.from(validImages)
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return sortedImages.first.url;
    }

    if (product.imageUrl != null && product.imageUrl!.trim().isNotEmpty) {
      return product.imageUrl!.trim();
    }

    return null;
  }

  factory CartVariantModel.fromJson(Map<String, dynamic> json) {
    return CartVariantModel(
      id: json['id']?.toString() ?? '',
      sku: json['sku']?.toString() ?? '',
      price: json['price']?.toString() ?? '0.00',
      product: CartProductModel.fromJson(json['product'] ?? {}),
      images: (json['images'] as List? ?? [])
          .map((img) => CartImageModel.fromJson(img as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CartPromotionPricingLineModel {
  final String id;
  final String source;
  final String? productId;
  final String? variantId;
  final int quantity;
  final String? cartLineId;
  final String? promotionId;
  final String? originalAmount;
  final String? payableAmount;

  const CartPromotionPricingLineModel({
    required this.id,
    required this.source,
    this.productId,
    this.variantId,
    required this.quantity,
    this.cartLineId,
    this.promotionId,
    this.originalAmount,
    this.payableAmount,
  });

  bool get isPaid =>
      source == 'PAID' ||
      source == 'PAID_REWARD' ||
      source == 'DISCOUNTED_REWARD';
  bool get isDerivedReward =>
      source == 'AUTOMATIC' || source == 'SELECTED_GIFT';

  factory CartPromotionPricingLineModel.fromJson(Map<String, dynamic> json) {
    return CartPromotionPricingLineModel(
      id: json['id']?.toString() ?? '',
      source: json['source']?.toString() ?? '',
      productId: json['productId']?.toString(),
      variantId: json['variantId']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      cartLineId: json['cartLineId']?.toString(),
      promotionId: json['promotionId']?.toString(),
      originalAmount: json['originalAmount']?.toString(),
      payableAmount: json['payableAmount']?.toString(),
    );
  }
}

class CartPromotionGuidanceModel {
  final String promotionId;
  final String reason;
  final int? missingQuantity;
  final String? missingSpend;
  final int? currentTier;
  final int? nextTier;

  const CartPromotionGuidanceModel({
    required this.promotionId,
    required this.reason,
    this.missingQuantity,
    this.missingSpend,
    this.currentTier,
    this.nextTier,
  });

  factory CartPromotionGuidanceModel.fromJson(Map<String, dynamic> json) {
    return CartPromotionGuidanceModel(
      promotionId: json['promotionId']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      missingQuantity: json['missingQuantity'] is num
          ? (json['missingQuantity'] as num).toInt()
          : null,
      missingSpend: json['missingSpend']?.toString(),
      currentTier: json['currentTier'] is num
          ? (json['currentTier'] as num).toInt()
          : null,
      nextTier: json['nextTier'] is num
          ? (json['nextTier'] as num).toInt()
          : null,
    );
  }
}

class CartPromotionPricingModel {
  final String status;
  final List<CartPromotionPricingLineModel> lines;
  final String? promotionDiscount;
  final List<String> reasons;

  const CartPromotionPricingModel({
    required this.status,
    this.lines = const [],
    this.promotionDiscount,
    this.reasons = const [],
  });

  factory CartPromotionPricingModel.fromJson(Map<String, dynamic> json) {
    return CartPromotionPricingModel(
      status: json['status']?.toString() ?? 'CONDITIONAL',
      promotionDiscount: json['promotionDiscount']?.toString(),
      lines: (json['lines'] as List<dynamic>? ?? [])
          .map(
            (line) => CartPromotionPricingLineModel.fromJson(
              line as Map<String, dynamic>,
            ),
          )
          .toList(),
      reasons: (json['reasons'] as List<dynamic>? ?? [])
          .map((reason) => reason.toString())
          .toList(),
    );
  }
}

class CartItemModel {
  final String id;
  final String variantId;
  final int quantity;
  final String unitPrice;
  final String finalUnitPrice;
  final String totalPrice;
  final CartVariantModel variant;

  const CartItemModel({
    required this.id,
    required this.variantId,
    required this.quantity,
    required this.unitPrice,
    required this.finalUnitPrice,
    required this.totalPrice,
    required this.variant,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      id: json['id']?.toString() ?? '',
      variantId: json['variantId']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: json['unitPrice']?.toString() ?? '0.00',
      finalUnitPrice: json['finalUnitPrice']?.toString() ?? '0.00',
      totalPrice: json['totalPrice']?.toString() ?? '0.00',
      variant: CartVariantModel.fromJson(json['variant'] ?? {}),
    );
  }
}

class CartModel {
  final String id;
  final String userId;
  final List<CartItemModel> items;
  final int itemCount;
  final String subtotal;
  final CartPromotionPricingModel? promotionPricing;
  final List<CartPromotionGuidanceModel> promotionGuidance;

  const CartModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.itemCount,
    required this.subtotal,
    this.promotionPricing,
    this.promotionGuidance = const [],
  });

  const CartModel.empty()
    : id = '',
      userId = '',
      items = const [],
      itemCount = 0,
      subtotal = '0.00',
      promotionPricing = null,
      promotionGuidance = const [];

  factory CartModel.fromJson(Map<String, dynamic> json) {
    final guidance = json['promotionGuidance'];
    final entries = switch (guidance) {
      final List values => values,
      final Map report => [
        if (report['offers'] case final List offers) ...offers,
        if (report['recommendations'] case final List recommendations)
          ...recommendations,
      ],
      _ => const [],
    };
    return CartModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      items: (json['items'] as List? ?? [])
          .map((item) => CartItemModel.fromJson(item as Map<String, dynamic>))
          .toList(),
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
      subtotal: json['subtotal']?.toString() ?? '0.00',
      promotionPricing: json['promotionPricing'] is Map<String, dynamic>
          ? CartPromotionPricingModel.fromJson(
              json['promotionPricing'] as Map<String, dynamic>,
            )
          : null,
      promotionGuidance: entries
          .whereType<Map<String, dynamic>>()
          .map(CartPromotionGuidanceModel.fromJson)
          .toList(),
    );
  }
}
