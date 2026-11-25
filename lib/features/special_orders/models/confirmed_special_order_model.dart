String _validateDecimal(dynamic raw, String fieldName) {
  if (raw == null) return '0.00';
  final str = raw.toString().trim();
  if (str.isEmpty || !RegExp(r'^-?\d+(\.\d+)?$').hasMatch(str)) {
    return '0.00';
  }
  return str;
}

String _parseStatus(dynamic raw, Set<String> knownValues, String fallback) {
  if (raw == null) return fallback;
  final str = raw.toString().trim().toUpperCase();
  if (str.isEmpty) return fallback;
  return knownValues.contains(str) ? str : str;
}

class ConfirmedSpecialOrderModel {
  final String id;
  final String orderNumber;
  final String requestId;
  final String status;
  final String paymentStatus;
  final String fulfillmentStatus;
  final String currency;
  final String subtotal;
  final String shippingFee;
  final String taxAmount;
  final String totalAmount;
  final String createdAt;
  final String? updatedAt;

  const ConfirmedSpecialOrderModel({
    required this.id,
    required this.orderNumber,
    required this.requestId,
    required this.status,
    required this.paymentStatus,
    required this.fulfillmentStatus,
    required this.currency,
    required this.subtotal,
    required this.shippingFee,
    required this.taxAmount,
    required this.totalAmount,
    required this.createdAt,
    this.updatedAt,
  });

  factory ConfirmedSpecialOrderModel.fromJson(Map<String, dynamic> json) {
    const knownOrderStatuses = {
      'PENDING',
      'CONFIRMED',
      'PROCESSING',
      'SHIPPED',
      'DELIVERED',
      'COMPLETED',
      'CANCELLED',
    };
    const knownPaymentStatuses = {
      'UNPAID',
      'PARTIALLY_PAID',
      'PAID',
      'REFUNDED',
      'FAILED',
    };
    const knownFulfillmentStatuses = {
      'NOT_FULFILLED',
      'PARTIALLY_FULFILLED',
      'FULFILLED',
    };

    return ConfirmedSpecialOrderModel(
      id: json['id']?.toString() ?? '',
      orderNumber:
          json['orderNumber']?.toString() ??
          json['number']?.toString() ??
          'SO',
      requestId: json['requestId']?.toString() ?? '',
      status: _parseStatus(json['status'], knownOrderStatuses, 'UNKNOWN'),
      paymentStatus: _parseStatus(json['paymentStatus'], knownPaymentStatuses, 'UNKNOWN'),
      fulfillmentStatus: _parseStatus(json['fulfillmentStatus'], knownFulfillmentStatuses, 'UNKNOWN'),
      currency: json['currency']?.toString() ?? 'KWD',
      subtotal: _validateDecimal(json['subtotal'] ?? json['subtotalAmount'], 'subtotal'),
      shippingFee: _validateDecimal(json['shippingFee'] ?? json['shippingAmount'], 'shippingFee'),
      taxAmount: _validateDecimal(json['taxAmount'] ?? json['tax'], 'taxAmount'),
      totalAmount: _validateDecimal(json['totalAmount'] ?? json['grandTotal'] ?? json['total'], 'totalAmount'),
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
