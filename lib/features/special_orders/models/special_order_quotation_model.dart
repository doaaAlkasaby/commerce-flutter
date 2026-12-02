class SpecialOrderQuotationItemModel {
  final String id;
  final String type; // AVAILABLE, SUGGESTED
  final String name;
  final String? specifications;
  final String? notes;
  final int offeredQuantity;
  final String unitPrice;
  final bool pricesIncludeTax;
  final String? productId;
  final String? variantId;
  final String? requestedItemId;
  final bool hasImage;
  final Map<String, dynamic>? tax;

  const SpecialOrderQuotationItemModel({
    required this.id,
    required this.type,
    required this.name,
    this.specifications,
    this.notes,
    required this.offeredQuantity,
    required this.unitPrice,
    this.pricesIncludeTax = false,
    this.productId,
    this.variantId,
    this.requestedItemId,
    this.hasImage = false,
    this.tax,
  });

  bool get isAvailable => type.toUpperCase() == 'AVAILABLE';
  bool get isSuggested => type.toUpperCase() == 'SUGGESTED';

  factory SpecialOrderQuotationItemModel.fromJson(Map<String, dynamic> json) {
    return SpecialOrderQuotationItemModel(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'AVAILABLE',
      name: json['name']?.toString() ?? 'Quoted Item',
      specifications: json['specifications']?.toString(),
      notes: json['notes']?.toString(),
      offeredQuantity: (json['offeredQuantity'] as num?)?.toInt() ?? 1,
      unitPrice: json['unitPrice']?.toString() ?? '0.000',
      pricesIncludeTax: json['pricesIncludeTax'] == true,
      productId: json['productId']?.toString(),
      variantId: json['variantId']?.toString(),
      requestedItemId: json['requestedItemId']?.toString(),
      hasImage: json['hasImage'] == true,
      tax: json['tax'] as Map<String, dynamic>?,
    );
  }
}

class QuotationAcceptanceSnapshotModel {
  final String? acceptedAt;
  final List<dynamic> items;
  final String subtotal;
  final String taxAmount;
  final String sourcingFee;
  final String sourcingFeeTax;
  final String totalAmount;

  const QuotationAcceptanceSnapshotModel({
    this.acceptedAt,
    this.items = const [],
    required this.subtotal,
    required this.taxAmount,
    required this.sourcingFee,
    required this.sourcingFeeTax,
    required this.totalAmount,
  });

  factory QuotationAcceptanceSnapshotModel.fromJson(Map<String, dynamic> json) {
    final snapshot = (json['snapshot'] is Map<String, dynamic>)
        ? json['snapshot'] as Map<String, dynamic>
        : json;

    return QuotationAcceptanceSnapshotModel(
      acceptedAt:
          json['createdAt']?.toString() ??
          json['acceptedAt']?.toString() ??
          snapshot['acceptedAt']?.toString(),
      items: (snapshot['items'] as List? ?? json['items'] as List? ?? []),
      subtotal:
          snapshot['subtotal']?.toString() ??
          snapshot['productsTotalIncludingTax']?.toString() ??
          snapshot['productsSubtotalBeforeTax']?.toString() ??
          json['subtotal']?.toString() ??
          '0.000',
      taxAmount:
          snapshot['taxAmount']?.toString() ??
          snapshot['productsTax']?.toString() ??
          json['taxAmount']?.toString() ??
          '0.000',
      sourcingFee:
          snapshot['sourcingFee']?.toString() ??
          json['sourcingFee']?.toString() ??
          '0.000',
      sourcingFeeTax:
          snapshot['sourcingFeeTax']?.toString() ??
          json['sourcingFeeTax']?.toString() ??
          '0.000',
      totalAmount:
          snapshot['totalAmount']?.toString() ??
          snapshot['totalBeforeShipping']?.toString() ??
          json['totalAmount']?.toString() ??
          '0.000',
    );
  }
}

class SpecialOrderQuotationModel {
  final String id;
  final String requestId;
  final String tenantId;
  final int version;
  final String status; // DRAFT, PUBLISHED, ACCEPTED, REJECTED, EXPIRED
  final String currency;
  final String? taxCountryCode;
  final int sourcingDays;
  final int validityHours;
  final String? notes;
  final String sourcingFee;
  final String? sourcingFeeDescription;
  final String sourcingFeeTax;
  final String createdAt;
  final String? publishedAt;
  final String? expiresAt;
  final List<SpecialOrderQuotationItemModel> availableProducts;
  final List<SpecialOrderQuotationItemModel> suggestedProducts;
  final QuotationAcceptanceSnapshotModel? acceptance;

  const SpecialOrderQuotationModel({
    required this.id,
    required this.requestId,
    required this.tenantId,
    required this.version,
    required this.status,
    required this.currency,
    this.taxCountryCode,
    required this.sourcingDays,
    required this.validityHours,
    this.notes,
    required this.sourcingFee,
    this.sourcingFeeDescription,
    required this.sourcingFeeTax,
    required this.createdAt,
    this.publishedAt,
    this.expiresAt,
    this.availableProducts = const [],
    this.suggestedProducts = const [],
    this.acceptance,
  });

  bool get isPublished => status.toUpperCase() == 'PUBLISHED';
  bool get isAccepted => status.toUpperCase() == 'ACCEPTED';
  bool get isRejected => status.toUpperCase() == 'REJECTED';
  bool get isExpired {
    if (status.toUpperCase() == 'EXPIRED') return true;
    if (expiresAt != null && expiresAt!.isNotEmpty) {
      final exp = DateTime.tryParse(expiresAt!);
      if (exp != null && exp.isBefore(DateTime.now())) {
        return true;
      }
    }
    return false;
  }

  factory SpecialOrderQuotationModel.fromJson(Map<String, dynamic> json) {
    final rawAvailable = json['availableProducts'] as List? ?? [];
    final availableList = rawAvailable
        .map(
          (e) => SpecialOrderQuotationItemModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final rawSuggested = json['suggestedProducts'] as List? ?? [];
    final suggestedList = rawSuggested
        .map(
          (e) => SpecialOrderQuotationItemModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final rawAcceptance = json['acceptance'] as Map<String, dynamic>?;
    final acceptanceModel = rawAcceptance != null
        ? QuotationAcceptanceSnapshotModel.fromJson(rawAcceptance)
        : null;

    final qId = json['quotationId']?.toString() ?? json['id']?.toString() ?? '';

    return SpecialOrderQuotationModel(
      id: qId,
      requestId: json['requestId']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      status: json['status']?.toString() ?? 'PUBLISHED',
      currency: json['currency']?.toString() ?? 'KWD',
      taxCountryCode: json['taxCountryCode']?.toString(),
      sourcingDays: (json['sourcingDays'] as num?)?.toInt() ?? 1,
      validityHours: (json['validityHours'] as num?)?.toInt() ?? 48,
      notes: json['notes']?.toString(),
      sourcingFee: json['sourcingFee']?.toString() ?? '0.000',
      sourcingFeeDescription: json['sourcingFeeDescription']?.toString(),
      sourcingFeeTax: json['sourcingFeeTax']?.toString() ?? '0.000',
      createdAt: json['createdAt']?.toString() ?? '',
      publishedAt: json['publishedAt']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      availableProducts: availableList,
      suggestedProducts: suggestedList,
      acceptance: acceptanceModel,
    );
  }
}

class QuotationCalculationItemResultModel {
  final String itemId;
  final int quantity;
  final String unitPrice;
  final String lineSubtotal;
  final String lineTax;
  final String lineTotal;

  const QuotationCalculationItemResultModel({
    required this.itemId,
    required this.quantity,
    required this.unitPrice,
    required this.lineSubtotal,
    required this.lineTax,
    required this.lineTotal,
  });

  factory QuotationCalculationItemResultModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return QuotationCalculationItemResultModel(
      itemId: json['itemId']?.toString() ?? json['id']?.toString() ?? '',
      quantity:
          (json['quantity'] as num?)?.toInt() ??
          (json['selectedQuantity'] as num?)?.toInt() ??
          1,
      unitPrice: json['unitPrice']?.toString() ?? '0.000',
      lineSubtotal:
          json['lineSubtotal']?.toString() ??
          json['subtotalBeforeTax']?.toString() ??
          '0.000',
      lineTax:
          json['lineTax']?.toString() ??
          json['taxAmount']?.toString() ??
          '0.000',
      lineTotal:
          json['lineTotal']?.toString() ??
          json['totalIncludingTax']?.toString() ??
          '0.000',
    );
  }
}

class QuotationCalculationResultModel {
  final String quotationId;
  final int version;
  final String currency;
  final String subtotal;
  final String taxAmount;
  final String sourcingFee;
  final String sourcingFeeTax;
  final String totalAmount;
  final List<QuotationCalculationItemResultModel> items;

  const QuotationCalculationResultModel({
    required this.quotationId,
    required this.version,
    required this.currency,
    required this.subtotal,
    required this.taxAmount,
    required this.sourcingFee,
    required this.sourcingFeeTax,
    required this.totalAmount,
    this.items = const [],
  });

  factory QuotationCalculationResultModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? [];
    final itemsList = rawItems
        .map(
          (e) => QuotationCalculationItemResultModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final subtotalStr =
        json['subtotal']?.toString() ??
        json['productsTotalIncludingTax']?.toString() ??
        json['productsSubtotalBeforeTax']?.toString() ??
        '0.000';

    final taxStr =
        json['taxAmount']?.toString() ??
        json['productsTax']?.toString() ??
        '0.000';

    final totalStr =
        json['totalAmount']?.toString() ??
        json['totalBeforeShipping']?.toString() ??
        '0.000';

    return QuotationCalculationResultModel(
      quotationId: json['quotationId']?.toString() ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      currency: json['currency']?.toString() ?? 'KWD',
      subtotal: subtotalStr,
      taxAmount: taxStr,
      sourcingFee: json['sourcingFee']?.toString() ?? '0.000',
      sourcingFeeTax: json['sourcingFeeTax']?.toString() ?? '0.000',
      totalAmount: totalStr,
      items: itemsList,
    );
  }
}
