bool _isValidDecimalString(String? raw) {
  if (raw == null) return false;
  final str = raw.trim();
  if (str.isEmpty) return false;
  return RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(str);
}

class SpecialOrderPaymentObligationModel {
  final String? id;
  final String kind; // INITIAL, BALANCE
  final String method; // CASH, ONLINE
  final String amount;
  final String currency;
  final String status; // PENDING, PAID, CANCELLED
  final bool payable;
  final String? deadline;

  String get type => kind;

  const SpecialOrderPaymentObligationModel({
    this.id,
    required this.kind,
    required this.method,
    required this.amount,
    this.currency = 'KWD',
    required this.status,
    this.payable = false,
    this.deadline,
  });

  factory SpecialOrderPaymentObligationModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final kind = json['kind']?.toString() ?? json['type']?.toString();
    final method = json['method']?.toString();
    final amount = json['amount']?.toString();
    final status = json['status']?.toString() ?? 'PENDING';

    if (kind == null || kind.trim().isEmpty) {
      throw const FormatException('Missing required obligation kind');
    }

    if (method == null || method.trim().isEmpty) {
      throw const FormatException('Missing required obligation method');
    }

    if (!_isValidDecimalString(amount)) {
      throw const FormatException(
        'Invalid or missing obligation amount decimal',
      );
    }

    return SpecialOrderPaymentObligationModel(
      id: json['id']?.toString(),
      kind: kind.trim().toUpperCase(),
      method: method.trim().toUpperCase(),
      amount: amount!,
      status: status.trim().toUpperCase(),
      payable: json['payable'] == true,
      deadline: json['deadline']?.toString() ?? json['expiresAt']?.toString(),
    );
  }
}

class SpecialOrderPaymentSummaryModel {
  final String currency;
  final String grandTotal;
  final String requiredInitialPayment;
  final String verifiedCollected;
  final String outstanding;
  final String status; // PENDING, PARTIALLY_PAID, PAID, REFUNDED
  final String? initialPaymentDeadline;
  final bool initialSourcingPrerequisiteSatisfied;
  final bool furtherPaymentAllowed;
  final bool onlinePaymentPrerequisiteSatisfied;
  final String? financialConflict;
  final List<SpecialOrderPaymentObligationModel> obligations;

  const SpecialOrderPaymentSummaryModel({
    required this.currency,
    required this.grandTotal,
    required this.requiredInitialPayment,
    required this.verifiedCollected,
    required this.outstanding,
    required this.status,
    this.initialPaymentDeadline,
    this.initialSourcingPrerequisiteSatisfied = false,
    this.furtherPaymentAllowed = false,
    this.onlinePaymentPrerequisiteSatisfied = false,
    this.financialConflict,
    this.obligations = const [],
  });

  factory SpecialOrderPaymentSummaryModel.fromJson(Map<String, dynamic> json) {
    final currency = json['currency']?.toString();
    final grandTotal = json['grandTotal']?.toString();
    final requiredInitial = json['requiredInitialPayment']?.toString();
    final verifiedCollected = json['verifiedCollected']?.toString();
    final outstanding = json['outstanding']?.toString();
    final status = json['status']?.toString();

    if (currency == null || currency.trim().isEmpty) {
      throw const FormatException(
        'Missing required currency in payment summary',
      );
    }

    if (!_isValidDecimalString(grandTotal) ||
        !_isValidDecimalString(requiredInitial) ||
        !_isValidDecimalString(verifiedCollected) ||
        !_isValidDecimalString(outstanding)) {
      throw const FormatException(
        'Missing or invalid monetary decimal fields in payment summary',
      );
    }

    if (status == null || status.trim().isEmpty) {
      throw const FormatException('Missing required payment summary status');
    }

    final rawObligations = json['obligations'] as List? ?? [];
    final obligationsList = rawObligations
        .map(
          (e) => SpecialOrderPaymentObligationModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    return SpecialOrderPaymentSummaryModel(
      currency: currency.trim(),
      grandTotal: grandTotal!,
      requiredInitialPayment: requiredInitial!,
      verifiedCollected: verifiedCollected!,
      outstanding: outstanding!,
      status: status.trim().toUpperCase(),
      initialPaymentDeadline: json['initialPaymentDeadline']?.toString(),
      initialSourcingPrerequisiteSatisfied:
          json['initialSourcingPrerequisiteSatisfied'] == true,
      furtherPaymentAllowed: json['furtherPaymentAllowed'] == true,
      onlinePaymentPrerequisiteSatisfied:
          json['onlinePaymentPrerequisiteSatisfied'] == true,
      financialConflict: json['financialConflict']?.toString(),
      obligations: obligationsList,
    );
  }
}

class SpecialOrderPaymentAttemptModel {
  final String id;
  final String obligationId;
  final String status; // PENDING, VERIFIED, FAILED
  final String amount;
  final String currency;
  final String? invoiceId;
  final String? checkoutUrl;
  final String createdAt;

  const SpecialOrderPaymentAttemptModel({
    required this.id,
    required this.obligationId,
    required this.status,
    required this.amount,
    required this.currency,
    this.invoiceId,
    this.checkoutUrl,
    required this.createdAt,
  });

  factory SpecialOrderPaymentAttemptModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final obligationId = json['obligationId']?.toString();
    final status = json['status']?.toString();
    final amount = json['amount']?.toString();
    final currency = json['currency']?.toString();

    if (id == null ||
        id.isEmpty ||
        obligationId == null ||
        obligationId.isEmpty ||
        currency == null ||
        currency.trim().isEmpty) {
      throw const FormatException(
        'Missing required payment attempt identifiers',
      );
    }

    if (!_isValidDecimalString(amount)) {
      throw const FormatException(
        'Missing or invalid payment attempt amount decimal',
      );
    }

    if (status == null || status.trim().isEmpty) {
      throw const FormatException('Missing required payment attempt status');
    }

    return SpecialOrderPaymentAttemptModel(
      id: id,
      obligationId: obligationId,
      status: status.trim().toUpperCase(),
      amount: amount!,
      currency: currency.trim(),
      invoiceId: json['invoiceId']?.toString(),
      checkoutUrl: json['checkoutUrl']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}
