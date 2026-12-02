class ConfirmedSpecialOrderItemModel {
  final String? itemId;
  final String name;
  final String? specifications;
  final int quantity;
  final String unitPrice;
  final bool pricesIncludeTax;
  final String subtotalBeforeTax;
  final String taxAmount;
  final String totalIncludingTax;
  final bool hasImage;

  const ConfirmedSpecialOrderItemModel({
    this.itemId,
    required this.name,
    this.specifications,
    required this.quantity,
    required this.unitPrice,
    this.pricesIncludeTax = false,
    required this.subtotalBeforeTax,
    required this.taxAmount,
    required this.totalIncludingTax,
    this.hasImage = false,
  });

  factory ConfirmedSpecialOrderItemModel.fromJson(Map<String, dynamic> json) {
    return ConfirmedSpecialOrderItemModel(
      itemId: json['itemId']?.toString() ?? json['id']?.toString(),
      name: json['name']?.toString() ?? 'Item',
      specifications: json['specifications']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: json['unitPrice']?.toString() ?? '0.000',
      pricesIncludeTax: json['pricesIncludeTax'] == true,
      subtotalBeforeTax: json['subtotalBeforeTax']?.toString() ?? '0.000',
      taxAmount: json['taxAmount']?.toString() ?? '0.000',
      totalIncludingTax: json['totalIncludingTax']?.toString() ?? '0.000',
      hasImage: json['hasImage'] == true,
    );
  }
}

class ConfirmedSpecialOrderModel {
  final String id;
  final String orderNumber;
  final String requestNumber;
  final String requestId;
  final String status; // PENDING_SOURCING, SOURCING, etc.
  final String paymentStatus; // PENDING, PAID, etc.
  final String fulfillmentStatus; // HOME_DELIVERY, STORE_PICKUP
  final String currency;
  final String subtotal;
  final String sourcingFee;
  final String shippingFee;
  final String taxAmount;
  final String totalAmount;
  final String initialPayment;
  final String remainingBalance;
  final String? verifiedCollected;
  final String? outstanding;
  final String paymentMethod;
  final int estimatedSourcingDays;
  final List<ConfirmedSpecialOrderItemModel> items;
  final Map<String, dynamic>? deliveryAddress;
  final Map<String, dynamic>? pickupLocation;
  final Map<String, dynamic>? shippingMethod;
  final String createdAt;
  final String? updatedAt;

  const ConfirmedSpecialOrderModel({
    required this.id,
    required this.orderNumber,
    this.requestNumber = '',
    required this.requestId,
    required this.status,
    required this.paymentStatus,
    required this.fulfillmentStatus,
    required this.currency,
    required this.subtotal,
    this.sourcingFee = '0.000',
    required this.shippingFee,
    required this.taxAmount,
    required this.totalAmount,
    this.initialPayment = '0.000',
    this.remainingBalance = '0.000',
    this.verifiedCollected,
    this.outstanding,
    this.paymentMethod = 'CASH_ON_FULFILLMENT',
    this.estimatedSourcingDays = 5,
    this.items = const [],
    this.deliveryAddress,
    this.pickupLocation,
    this.shippingMethod,
    required this.createdAt,
    this.updatedAt,
  });

  factory ConfirmedSpecialOrderModel.fromJson(Map<String, dynamic> json) {
    final financials = json['financials'] as Map<String, dynamic>?;
    final paymentSummary = json['paymentSummary'] as Map<String, dynamic>?;
    final paymentTerms = json['paymentTerms'] as Map<String, dynamic>?;

    final rawItems = json['items'] as List? ?? [];
    final itemsList = rawItems
        .map(
          (e) => ConfirmedSpecialOrderItemModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    final statusStr =
        json['state']?.toString() ??
        json['status']?.toString() ??
        'PENDING_SOURCING';

    final paymentStatusStr =
        json['paymentStatus']?.toString() ??
        paymentSummary?['status']?.toString() ??
        'PENDING';

    final fulfillmentStr =
        json['fulfillmentMethod']?.toString() ??
        json['fulfillmentStatus']?.toString() ??
        'HOME_DELIVERY';

    final currencyStr =
        json['currency']?.toString() ??
        financials?['currency']?.toString() ??
        'KWD';

    final grandTotalStr =
        financials?['grandTotal']?.toString() ??
        paymentSummary?['grandTotal']?.toString() ??
        json['totalAmount']?.toString() ??
        '0.000';

    final productsSubtotalStr =
        financials?['productsTotalIncludingTax']?.toString() ??
        financials?['productsSubtotalBeforeTax']?.toString() ??
        json['subtotal']?.toString() ??
        '0.000';

    final sourcingFeeStr =
        financials?['sourcingFeeTotalIncludingTax']?.toString() ??
        financials?['sourcingFeeSubtotalBeforeTax']?.toString() ??
        json['sourcingFee']?.toString() ??
        '0.000';

    final shippingFeeStr =
        financials?['shippingTotalIncludingTax']?.toString() ??
        json['shippingFee']?.toString() ??
        '0.000';

    final taxAmountStr =
        financials?['productsTax']?.toString() ??
        json['taxAmount']?.toString() ??
        '0.000';

    final initialPaymentStr =
        json['initialPayment']?.toString() ??
        paymentSummary?['requiredInitialPayment']?.toString() ??
        '0.000';

    final remainingBalanceStr =
        json['remainingBalance']?.toString() ??
        paymentSummary?['outstanding']?.toString() ??
        grandTotalStr;

    final verifiedCollectedStr = paymentSummary?['verifiedCollected']
        ?.toString();
    final outstandingStr =
        paymentSummary?['outstanding']?.toString() ?? grandTotalStr;

    return ConfirmedSpecialOrderModel(
      id: json['id']?.toString() ?? '',
      orderNumber:
          json['orderNumber']?.toString() ?? json['number']?.toString() ?? 'SO',
      requestNumber:
          json['requestNumber']?.toString() ??
          json['requestId']?.toString() ??
          '',
      requestId: json['requestId']?.toString() ?? '',
      status: statusStr,
      paymentStatus: paymentStatusStr,
      fulfillmentStatus: fulfillmentStr,
      currency: currencyStr,
      subtotal: productsSubtotalStr,
      sourcingFee: sourcingFeeStr,
      shippingFee: shippingFeeStr,
      taxAmount: taxAmountStr,
      totalAmount: grandTotalStr,
      initialPayment: initialPaymentStr,
      remainingBalance: remainingBalanceStr,
      verifiedCollected: verifiedCollectedStr,
      outstanding: outstandingStr,
      paymentMethod:
          paymentTerms?['method']?.toString() ?? 'CASH_ON_FULFILLMENT',
      estimatedSourcingDays:
          (json['estimatedSourcingDays'] as num?)?.toInt() ?? 5,
      items: itemsList,
      deliveryAddress: json['deliveryAddress'] as Map<String, dynamic>?,
      pickupLocation: json['pickupLocation'] as Map<String, dynamic>?,
      shippingMethod: json['shippingMethod'] as Map<String, dynamic>?,
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
