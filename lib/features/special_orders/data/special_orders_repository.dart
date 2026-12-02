import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:ecommerce/core/constants/api_endpoints.dart';
import '../models/confirmed_special_order_model.dart';
import '../models/special_checkout_models.dart';
import '../models/special_order_payment_models.dart';
import '../models/special_order_quotation_model.dart';
import '../models/special_order_request_model.dart';
import '../models/special_orders_pagination_model.dart';

class SpecialOrdersRepository {
  final Dio _dio;

  SpecialOrdersRepository(this._dio);

  /// Fetch paginated customer special order requests
  Future<PaginatedSpecialOrdersModel<SpecialOrderRequestModel>> getMyRequests({
    int page = 1,
    int limit = 20,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};

    final response = await _dio.get(
      ApiEndpoints.specialOrdersMy,
      queryParameters: queryParams,
    );

    final rawData = response.data['data'] as Map<String, dynamic>? ?? {};
    final rawList =
        rawData['items'] as List? ?? (response.data['data'] as List? ?? []);
    final items = rawList
        .map(
          (e) => SpecialOrderRequestModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();

    final paginationMap =
        rawData['pagination'] as Map<String, dynamic>? ??
        <String, dynamic>{
          'page': page,
          'limit': limit,
          'totalItems': items.length,
          'totalPages': 1,
        };

    return PaginatedSpecialOrdersModel<SpecialOrderRequestModel>(
      items: items,
      pagination: SpecialOrdersPaginationModel.fromJson(paginationMap),
    );
  }

  /// Fetch request details by ID
  Future<SpecialOrderRequestModel?> getRequestById(String id) async {
    final response = await _dio.get(ApiEndpoints.specialOrderMyById(id));
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    if (data.isEmpty || data['id'] == null) {
      return null;
    }
    return SpecialOrderRequestModel.fromJson(data);
  }

  /// Submit a new special order request
  Future<SpecialOrderRequestModel> createRequest({
    required String idempotencyKey,
    required Map<String, dynamic> requestJson,
    List<MapEntry<String, MultipartFile>>? files,
  }) async {
    dynamic bodyData;
    final headers = <String, dynamic>{'Idempotency-Key': idempotencyKey};

    if (files != null && files.isNotEmpty) {
      final formDataMap = <String, dynamic>{'request': jsonEncode(requestJson)};

      final formData = FormData.fromMap(formDataMap);
      for (final entry in files) {
        formData.files.add(entry);
      }
      bodyData = formData;
    } else {
      bodyData = requestJson;
    }

    final response = await _dio.post(
      ApiEndpoints.specialOrdersMy,
      data: bodyData,
      options: Options(headers: headers),
    );

    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderRequestModel.fromJson(data);
  }

  /// Edit / resubmit an existing special order request
  Future<SpecialOrderRequestModel> editRequest({
    required String requestId,
    String? idempotencyKey,
    required Map<String, dynamic> requestJson,
    List<MapEntry<String, MultipartFile>>? files,
  }) async {
    dynamic bodyData;
    final headers = <String, dynamic>{};
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }

    if (files != null && files.isNotEmpty) {
      final formDataMap = <String, dynamic>{'request': jsonEncode(requestJson)};

      final formData = FormData.fromMap(formDataMap);
      for (final entry in files) {
        formData.files.add(entry);
      }
      bodyData = formData;
    } else {
      bodyData = requestJson;
    }

    final response = await _dio.patch(
      ApiEndpoints.specialOrderMyById(requestId),
      data: bodyData,
      options: Options(headers: headers),
    );

    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderRequestModel.fromJson(data);
  }

  /// Cancel a customer special order request
  Future<SpecialOrderRequestModel> cancelRequest(String requestId) async {
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyCancel(requestId),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderRequestModel.fromJson(data);
  }

  /// Upload attachments for a customer special order request
  Future<SpecialOrderRequestModel> uploadAttachments({
    required String requestId,
    required List<MapEntry<String, MultipartFile>> files,
  }) async {
    final formData = FormData();
    for (final file in files) {
      formData.files.add(file);
    }
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyAttachments(requestId),
      data: formData,
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderRequestModel.fromJson(data);
  }

  /// Read customer quotation for request
  Future<SpecialOrderQuotationModel?> getQuotationForRequest(
    String requestId,
  ) async {
    final response = await _dio.get(
      ApiEndpoints.specialOrderMyQuotation(requestId),
    );
    final data = response.data['data'] as Map<String, dynamic>?;
    if (data == null || data.isEmpty) {
      return null;
    }

    final quotationMap =
        (data.containsKey('current') && data['current'] is Map<String, dynamic>)
        ? data['current'] as Map<String, dynamic>
        : data;

    if (quotationMap.isEmpty ||
        (quotationMap['quotationId'] == null && quotationMap['id'] == null)) {
      return null;
    }

    return SpecialOrderQuotationModel.fromJson(quotationMap);
  }

  /// Calculate quotation totals for selected items
  Future<QuotationCalculationResultModel> calculateQuotation({
    required String requestId,
    required String quotationId,
    required int version,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyQuotationCalculate(requestId),
      data: {'quotationId': quotationId, 'version': version, 'items': items},
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return QuotationCalculationResultModel.fromJson(data);
  }

  /// Accept quotation
  Future<SpecialOrderRequestModel> acceptQuotation({
    required String requestId,
    required String quotationId,
    required int version,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyQuotationAccept(requestId),
      data: {'quotationId': quotationId, 'version': version, 'items': items},
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderRequestModel.fromJson(data);
  }

  /// Reject quotation
  Future<SpecialOrderRequestModel> rejectQuotation({
    required String requestId,
    required String quotationId,
    required int version,
    String? reason,
  }) async {
    final payload = <String, dynamic>{
      'quotationId': quotationId,
      'version': version,
    };
    if (reason != null && reason.trim().isNotEmpty) {
      payload['reason'] = reason.trim();
    }

    final response = await _dio.post(
      ApiEndpoints.specialOrderMyQuotationReject(requestId),
      data: payload,
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderRequestModel.fromJson(data);
  }

  /// Fetch paginated confirmed customer special orders
  Future<PaginatedSpecialOrdersModel<ConfirmedSpecialOrderModel>>
  getMyConfirmedOrders({int page = 1, int limit = 20}) async {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};

    final response = await _dio.get(
      ApiEndpoints.specialOrdersMyOrders,
      queryParameters: queryParams,
    );

    final rawData = response.data['data'] as Map<String, dynamic>? ?? {};
    final rawList =
        rawData['items'] as List? ?? (response.data['data'] as List? ?? []);
    final items = rawList
        .map(
          (e) => ConfirmedSpecialOrderModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();

    final paginationMap =
        rawData['pagination'] as Map<String, dynamic>? ??
        <String, dynamic>{
          'page': page,
          'limit': limit,
          'totalItems': items.length,
          'totalPages': 1,
        };

    return PaginatedSpecialOrdersModel<ConfirmedSpecialOrderModel>(
      items: items,
      pagination: SpecialOrdersPaginationModel.fromJson(paginationMap),
    );
  }

  /// Fetch confirmed special order details by ID
  Future<ConfirmedSpecialOrderModel?> getConfirmedOrderById(String id) async {
    final response = await _dio.get(ApiEndpoints.specialOrderMyOrderById(id));
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    if (data.isEmpty || data['id'] == null) {
      return null;
    }
    return ConfirmedSpecialOrderModel.fromJson(data);
  }

  /// Fetch confirmed order associated with a request ID
  Future<ConfirmedSpecialOrderModel?> getConfirmedOrderForRequest(
    String requestId,
  ) async {
    final response = await _dio.get(
      ApiEndpoints.specialOrderMyOrderForRequest(requestId),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    if (data.isEmpty || data['id'] == null) {
      return null;
    }
    return ConfirmedSpecialOrderModel.fromJson(data);
  }

  /// Get Special Checkout context (accepted quotation metadata)
  Future<SpecialCheckoutContextModel> getCheckoutContext(
    String requestId,
  ) async {
    final response = await _dio.get(
      ApiEndpoints.specialOrderMyCheckout(requestId),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialCheckoutContextModel.fromJson(data);
  }

  /// Get Special Checkout options (saved addresses, pickup locations, payment terms)
  Future<SpecialCheckoutOptionsModel> getCheckoutOptions(
    String requestId, {
    String? addressId,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.specialOrderMyCheckoutOptions(
        requestId,
        addressId: addressId,
      ),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialCheckoutOptionsModel.fromJson(data);
  }

  /// Preview Special Checkout
  Future<SpecialCheckoutPreviewModel> previewCheckout({
    required String requestId,
    required Map<String, dynamic> previewJson,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyCheckoutPreview(requestId),
      data: previewJson,
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialCheckoutPreviewModel.fromJson(data);
  }

  /// Confirm Special Checkout and create Special Order
  Future<ConfirmedSpecialOrderModel> confirmCheckout({
    required String requestId,
    required String idempotencyKey,
    required Map<String, dynamic> confirmJson,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyCheckoutConfirm(requestId),
      data: confirmJson,
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return ConfirmedSpecialOrderModel.fromJson(data);
  }

  /// Get Special Order payment details & summary
  Future<SpecialOrderPaymentSummaryModel> getPaymentDetails(
    String orderId,
  ) async {
    final response = await _dio.get(
      ApiEndpoints.specialOrderMyOrderPaymentDetails(orderId),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderPaymentSummaryModel.fromJson(data);
  }

  /// Get Special Order payment options & obligations
  Future<List<SpecialOrderPaymentObligationModel>> getPaymentOptions(
    String orderId,
  ) async {
    final response = await _dio.get(
      ApiEndpoints.specialOrderMyOrderPaymentOptions(orderId),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    final rawList = data['obligations'] as List? ?? [];
    return rawList
        .map(
          (e) => SpecialOrderPaymentObligationModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  /// Get Special Order payment attempt status
  Future<SpecialOrderPaymentAttemptModel> getPaymentAttempt(
    String orderId,
    String attemptId,
  ) async {
    final response = await _dio.get(
      ApiEndpoints.specialOrderMyOrderPaymentAttempt(orderId, attemptId),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderPaymentAttemptModel.fromJson(data);
  }

  /// Initiate Special Order payment attempt
  Future<SpecialOrderPaymentAttemptModel> initiateSpecialPayment({
    required String orderId,
    required String obligationId,
    required String idempotencyKey,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyOrderPaymentAttempts(orderId),
      data: {'obligationId': obligationId},
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderPaymentAttemptModel.fromJson(data);
  }

  /// Verify Special Order payment attempt status
  Future<SpecialOrderPaymentAttemptModel> verifySpecialPayment({
    required String orderId,
    required String attemptId,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.specialOrderMyOrderPaymentAttemptVerify(orderId, attemptId),
      data: const {},
    );
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return SpecialOrderPaymentAttemptModel.fromJson(data);
  }
}
