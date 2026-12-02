class SpecialCheckoutProductItemModel {
  final String itemId;
  final String name;
  final String? specifications;
  final String? productId;
  final String? variantId;
  final int selectedQuantity;
  final String unitPrice;
  final bool pricesIncludeTax;
  final String? notes;
  final String subtotalBeforeTax;
  final String taxAmount;
  final String totalIncludingTax;
  final bool hasImage;

  const SpecialCheckoutProductItemModel({
    required this.itemId,
    required this.name,
    this.specifications,
    this.productId,
    this.variantId,
    required this.selectedQuantity,
    required this.unitPrice,
    this.pricesIncludeTax = false,
    this.notes,
    required this.subtotalBeforeTax,
    required this.taxAmount,
    required this.totalIncludingTax,
    this.hasImage = false,
  });

  factory SpecialCheckoutProductItemModel.fromJson(Map<String, dynamic> json) {
    return SpecialCheckoutProductItemModel(
      itemId: json['itemId']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      specifications: json['specifications']?.toString(),
      productId: json['productId']?.toString(),
      variantId: json['variantId']?.toString(),
      selectedQuantity:
          (json['selectedQuantity'] as num?)?.toInt() ??
          (json['offeredQuantity'] as num?)?.toInt() ??
          (json['quantity'] as num?)?.toInt() ??
          1,
      unitPrice: json['unitPrice']?.toString() ?? '0.000',
      pricesIncludeTax: json['pricesIncludeTax'] == true,
      notes: json['notes']?.toString(),
      subtotalBeforeTax:
          json['subtotalBeforeTax']?.toString() ??
          json['lineSubtotal']?.toString() ??
          '0.000',
      taxAmount:
          json['taxAmount']?.toString() ??
          json['lineTax']?.toString() ??
          '0.000',
      totalIncludingTax:
          json['totalIncludingTax']?.toString() ??
          json['lineTotal']?.toString() ??
          '0.000',
      hasImage: json['hasImage'] == true,
    );
  }
}

class SpecialCheckoutAcceptedFinancialsModel {
  final String productsSubtotalBeforeTax;
  final String productsTax;
  final String productsTotalIncludingTax;
  final String sourcingFeeSubtotalBeforeTax;
  final String sourcingFeeTax;
  final String sourcingFeeTotalIncludingTax;

  const SpecialCheckoutAcceptedFinancialsModel({
    required this.productsSubtotalBeforeTax,
    required this.productsTax,
    required this.productsTotalIncludingTax,
    required this.sourcingFeeSubtotalBeforeTax,
    required this.sourcingFeeTax,
    required this.sourcingFeeTotalIncludingTax,
  });

  String get totalBeforeShipping {
    final productsMinor = _toMinorUnits(productsTotalIncludingTax);
    final sourcingMinor = _toMinorUnits(sourcingFeeTotalIncludingTax);
    return _fromMinorUnits(productsMinor + sourcingMinor);
  }

  static int _toMinorUnits(String amount) {
    final parsed = double.tryParse(amount) ?? 0.0;
    return (parsed * 1000).round();
  }

  static String _fromMinorUnits(int minor) {
    return (minor / 1000.0).toStringAsFixed(3);
  }

  factory SpecialCheckoutAcceptedFinancialsModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SpecialCheckoutAcceptedFinancialsModel(
      productsSubtotalBeforeTax:
          json['productsSubtotalBeforeTax']?.toString() ?? '0.000',
      productsTax: json['productsTax']?.toString() ?? '0.000',
      productsTotalIncludingTax:
          json['productsTotalIncludingTax']?.toString() ?? '0.000',
      sourcingFeeSubtotalBeforeTax:
          json['sourcingFeeSubtotalBeforeTax']?.toString() ?? '0.000',
      sourcingFeeTax: json['sourcingFeeTax']?.toString() ?? '0.000',
      sourcingFeeTotalIncludingTax:
          json['sourcingFeeTotalIncludingTax']?.toString() ?? '0.000',
    );
  }
}

class SpecialCheckoutContextModel {
  final String requestId;
  final String requestNumber;
  final String acceptanceId;
  final String quotationId;
  final int quotationVersion;
  final String acceptedAt;
  final List<SpecialCheckoutProductItemModel> products;
  final SpecialCheckoutAcceptedFinancialsModel? acceptedFinancials;
  final String? quotationNotes;
  final int estimatedSourcingDays;
  final String currency;
  final List<SpecialCheckoutPaymentTermModel> quotedPaymentTerms;

  const SpecialCheckoutContextModel({
    required this.requestId,
    required this.requestNumber,
    required this.acceptanceId,
    required this.quotationId,
    required this.quotationVersion,
    required this.acceptedAt,
    this.products = const [],
    this.acceptedFinancials,
    this.quotationNotes,
    required this.estimatedSourcingDays,
    required this.currency,
    this.quotedPaymentTerms = const [],
  });

  factory SpecialCheckoutContextModel.fromJson(Map<String, dynamic> json) {
    final currency = json['currency']?.toString();
    if (currency == null || currency.isEmpty) {
      throw const FormatException(
        'Missing required currency in checkout context',
      );
    }

    final rawProducts = json['products'] as List? ?? [];
    final productsList = rawProducts
        .map(
          (e) => SpecialCheckoutProductItemModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final rawTerms = json['quotedPaymentTerms'] as List? ?? [];
    final termsList = rawTerms
        .map(
          (e) => SpecialCheckoutPaymentTermModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final rawFinancials = json['acceptedFinancials'] as Map<String, dynamic>?;
    final financials = rawFinancials != null
        ? SpecialCheckoutAcceptedFinancialsModel.fromJson(rawFinancials)
        : null;

    return SpecialCheckoutContextModel(
      requestId: json['requestId']?.toString() ?? '',
      requestNumber: json['requestNumber']?.toString() ?? '',
      acceptanceId: json['acceptanceId']?.toString() ?? '',
      quotationId: json['quotationId']?.toString() ?? '',
      quotationVersion: (json['quotationVersion'] as num?)?.toInt() ?? 1,
      acceptedAt: json['acceptedAt']?.toString() ?? '',
      products: productsList,
      acceptedFinancials: financials,
      quotationNotes: json['quotationNotes']?.toString(),
      estimatedSourcingDays:
          (json['estimatedSourcingDays'] as num?)?.toInt() ?? 1,
      currency: currency,
      quotedPaymentTerms: termsList,
    );
  }
}

class SpecialCheckoutPickupLocationModel {
  final String id;
  final String name;
  final String? address;
  final String countryCode;
  final String? regionCode;

  const SpecialCheckoutPickupLocationModel({
    required this.id,
    required this.name,
    this.address,
    required this.countryCode,
    this.regionCode,
  });

  factory SpecialCheckoutPickupLocationModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return SpecialCheckoutPickupLocationModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Store Pickup',
      address: json['address']?.toString() ?? json['street']?.toString(),
      countryCode: json['countryCode']?.toString() ?? 'KW',
      regionCode: json['regionCode']?.toString(),
    );
  }
}

class SpecialCheckoutShippingOptionModel {
  final String code;
  final String name;
  final String shippingSubtotalBeforeTax;
  final String shippingTax;
  final String shippingTotalIncludingTax;
  final String? deliveryEstimate;

  const SpecialCheckoutShippingOptionModel({
    required this.code,
    required this.name,
    required this.shippingSubtotalBeforeTax,
    required this.shippingTax,
    required this.shippingTotalIncludingTax,
    this.deliveryEstimate,
  });

  factory SpecialCheckoutShippingOptionModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final code =
        json['code']?.toString() ?? json['shippingMethodCode']?.toString();
    if (code == null || code.isEmpty) {
      throw const FormatException('Missing shipping option code');
    }

    return SpecialCheckoutShippingOptionModel(
      code: code,
      name: json['name']?.toString() ?? json['title']?.toString() ?? code,
      shippingSubtotalBeforeTax:
          json['shippingSubtotalBeforeTax']?.toString() ?? '0.000',
      shippingTax: json['shippingTax']?.toString() ?? '0.000',
      shippingTotalIncludingTax:
          json['shippingTotalIncludingTax']?.toString() ??
          json['shippingFee']?.toString() ??
          '0.000',
      deliveryEstimate: json['deliveryEstimate']?.toString(),
    );
  }
}

class SpecialCheckoutPaymentTermModel {
  final String method; // CASH_ON_FULFILLMENT, etc.
  final bool executable;
  final Map<String, dynamic>? deposit;
  final String? initialPaymentAmount;
  final String? remainingBalance;
  final String? reason;

  const SpecialCheckoutPaymentTermModel({
    required this.method,
    this.executable = true,
    this.deposit,
    this.initialPaymentAmount,
    this.remainingBalance,
    this.reason,
  });

  factory SpecialCheckoutPaymentTermModel.fromJson(Map<String, dynamic> json) {
    final rawDeposit = json['deposit'] as Map<String, dynamic>?;
    final initAmount =
        rawDeposit?['depositAmount']?.toString() ??
        json['initialPaymentAmount']?.toString();
    final remBalance =
        rawDeposit?['remainingBalance']?.toString() ??
        json['remainingBalance']?.toString();

    return SpecialCheckoutPaymentTermModel(
      method: json['method']?.toString() ?? 'CASH_ON_FULFILLMENT',
      executable: json['executable'] != false,
      deposit: rawDeposit,
      initialPaymentAmount: initAmount,
      remainingBalance: remBalance,
      reason: json['reason']?.toString(),
    );
  }
}

class SpecialCheckoutFinancialsModel {
  final String currency;
  final String productsSubtotalBeforeTax;
  final String productsTax;
  final String productsTotalIncludingTax;
  final String sourcingFeeSubtotalBeforeTax;
  final String sourcingFeeTax;
  final String sourcingFeeTotalIncludingTax;
  final String shippingSubtotalBeforeTax;
  final String shippingTax;
  final String shippingTotalIncludingTax;
  final String grandTotal;

  const SpecialCheckoutFinancialsModel({
    required this.currency,
    required this.productsSubtotalBeforeTax,
    required this.productsTax,
    required this.productsTotalIncludingTax,
    required this.sourcingFeeSubtotalBeforeTax,
    required this.sourcingFeeTax,
    required this.sourcingFeeTotalIncludingTax,
    required this.shippingSubtotalBeforeTax,
    required this.shippingTax,
    required this.shippingTotalIncludingTax,
    required this.grandTotal,
  });

  factory SpecialCheckoutFinancialsModel.fromJson(Map<String, dynamic> json) {
    final currency = json['currency']?.toString();
    final grandTotal = json['grandTotal']?.toString();

    if (currency == null ||
        currency.isEmpty ||
        grandTotal == null ||
        grandTotal.isEmpty) {
      throw const FormatException(
        'Missing required currency or grandTotal in checkout financials',
      );
    }

    return SpecialCheckoutFinancialsModel(
      currency: currency,
      productsSubtotalBeforeTax:
          json['productsSubtotalBeforeTax']?.toString() ?? '0.000',
      productsTax: json['productsTax']?.toString() ?? '0.000',
      productsTotalIncludingTax:
          json['productsTotalIncludingTax']?.toString() ?? '0.000',
      sourcingFeeSubtotalBeforeTax:
          json['sourcingFeeSubtotalBeforeTax']?.toString() ?? '0.000',
      sourcingFeeTax: json['sourcingFeeTax']?.toString() ?? '0.000',
      sourcingFeeTotalIncludingTax:
          json['sourcingFeeTotalIncludingTax']?.toString() ?? '0.000',
      shippingSubtotalBeforeTax:
          json['shippingSubtotalBeforeTax']?.toString() ?? '0.000',
      shippingTax: json['shippingTax']?.toString() ?? '0.000',
      shippingTotalIncludingTax:
          json['shippingTotalIncludingTax']?.toString() ?? '0.000',
      grandTotal: grandTotal,
    );
  }
}

class SpecialCheckoutOptionsModel {
  final List<dynamic> savedAddresses;
  final List<SpecialCheckoutPickupLocationModel> eligiblePickupLocations;
  final Map<String, dynamic>? selectedAddress;
  final List<SpecialCheckoutPaymentTermModel> availablePaymentTerms;

  const SpecialCheckoutOptionsModel({
    this.savedAddresses = const [],
    this.eligiblePickupLocations = const [],
    this.selectedAddress,
    this.availablePaymentTerms = const [],
  });

  factory SpecialCheckoutOptionsModel.fromJson(Map<String, dynamic> json) {
    final rawAddresses =
        json['deliveryAddresses'] as List? ??
        json['savedAddresses'] as List? ??
        [];

    final rawLocations =
        json['pickupLocations'] as List? ??
        json['eligiblePickupLocations'] as List? ??
        [];
    final locationsList = rawLocations
        .map(
          (e) => SpecialCheckoutPickupLocationModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final rawTerms =
        json['availablePaymentTerms'] as List? ??
        json['quotedPaymentTerms'] as List? ??
        [];
    final termsList = rawTerms
        .map(
          (e) => SpecialCheckoutPaymentTermModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    return SpecialCheckoutOptionsModel(
      savedAddresses: rawAddresses,
      eligiblePickupLocations: locationsList,
      selectedAddress: json['selectedAddress'] as Map<String, dynamic>?,
      availablePaymentTerms: termsList,
    );
  }
}

class SpecialCheckoutPreviewModel {
  final String? previewToken;
  final String fulfillmentMethod;
  final Map<String, dynamic>? deliveryAddress;
  final SpecialCheckoutPickupLocationModel? pickupLocation;
  final List<SpecialCheckoutShippingOptionModel> shippingOptions;
  final SpecialCheckoutShippingOptionModel? selectedShippingMethod;
  final SpecialCheckoutPaymentTermModel? selectedPaymentTerms;
  final SpecialCheckoutFinancialsModel financials;
  final String? deliveryEstimate;

  const SpecialCheckoutPreviewModel({
    this.previewToken,
    required this.fulfillmentMethod,
    this.deliveryAddress,
    this.pickupLocation,
    this.shippingOptions = const [],
    this.selectedShippingMethod,
    this.selectedPaymentTerms,
    required this.financials,
    this.deliveryEstimate,
  });

  factory SpecialCheckoutPreviewModel.fromJson(Map<String, dynamic> json) {
    final rawLocation = json['pickupLocation'] as Map<String, dynamic>?;
    final location = rawLocation != null
        ? SpecialCheckoutPickupLocationModel.fromJson(rawLocation)
        : null;

    final rawShippingList = json['shippingOptions'] as List? ?? [];
    final optionsList = rawShippingList
        .map(
          (e) => SpecialCheckoutShippingOptionModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final rawShippingMethod = json['shippingMethod'] as Map<String, dynamic>?;
    final selectedMethod = rawShippingMethod != null
        ? SpecialCheckoutShippingOptionModel.fromJson(rawShippingMethod)
        : null;

    final rawTerms = json['selectedPaymentTerms'] as Map<String, dynamic>?;
    final terms = rawTerms != null
        ? SpecialCheckoutPaymentTermModel.fromJson(rawTerms)
        : null;

    final rawFinancials = json['financials'] as Map<String, dynamic>?;
    if (rawFinancials == null || rawFinancials.isEmpty) {
      throw const FormatException('Missing financials in checkout preview');
    }

    return SpecialCheckoutPreviewModel(
      previewToken: json['previewToken']?.toString(),
      fulfillmentMethod:
          json['fulfillmentMethod']?.toString() ?? 'HOME_DELIVERY',
      deliveryAddress: json['deliveryAddress'] as Map<String, dynamic>?,
      pickupLocation: location,
      shippingOptions: optionsList,
      selectedShippingMethod: selectedMethod,
      selectedPaymentTerms: terms,
      financials: SpecialCheckoutFinancialsModel.fromJson(rawFinancials),
      deliveryEstimate: json['deliveryEstimate']?.toString(),
    );
  }
}
