import 'package:dio/dio.dart';
import 'package:ecommerce/core/constants/api_endpoints.dart';
import 'package:uuid/uuid.dart';
import 'models/campaign_model.dart';
import 'models/promotion_model.dart';
import 'models/promotion_preview_models.dart';

class PromotionsRepository {
  final Dio _dio;

  PromotionsRepository(this._dio);

  /// Fetch paginated customer-discoverable promotions
  Future<PaginatedPromotionsModel> getPromotions({
    int page = 1,
    int limit = 20,
    String? template,
    String? campaignId,
    String? productId,
    String? categoryId,
    String? brandId,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};
    if (template != null && template.isNotEmpty) {
      queryParams['template'] = template;
    }
    if (campaignId != null && campaignId.isNotEmpty) {
      queryParams['campaignId'] = campaignId;
    }
    if (productId != null && productId.isNotEmpty) {
      queryParams['productId'] = productId;
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      queryParams['categoryId'] = categoryId;
    }
    if (brandId != null && brandId.isNotEmpty) {
      queryParams['brandId'] = brandId;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final response = await _dio.get(
      ApiEndpoints.promotions,
      queryParameters: queryParams,
    );

    final rawData = response.data['data'] as Map<String, dynamic>? ?? {};
    return PaginatedPromotionsModel.fromJson(rawData);
  }

  /// Get details for a single promotion
  Future<PromotionModel?> getPromotionById(String id) async {
    final response = await _dio.get(ApiEndpoints.promotionById(id));
    final rawData = response.data['data'] as Map<String, dynamic>?;
    if (rawData == null) return null;
    return PromotionModel.fromJson(rawData);
  }

  /// Fetch home discovery featured promotions and active campaigns
  Future<HomePromotionsModel> getHomePromotions() async {
    final response = await _dio.get(ApiEndpoints.homePromotions);
    final rawData = response.data['data'] as Map<String, dynamic>? ?? {};
    return HomePromotionsModel.fromJson(rawData);
  }

  /// Fetch paginated customer-visible campaigns
  Future<PaginatedCampaignsModel> getCampaigns({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final response = await _dio.get(
      ApiEndpoints.campaigns,
      queryParameters: queryParams,
    );

    final rawData = response.data['data'] as Map<String, dynamic>? ?? {};
    return PaginatedCampaignsModel.fromJson(rawData);
  }

  /// Get details for a single campaign
  Future<CampaignModel?> getCampaignById(String id) async {
    final response = await _dio.get(ApiEndpoints.campaignById(id));
    final rawData = response.data['data'] as Map<String, dynamic>?;
    if (rawData == null) return null;
    return CampaignModel.fromJson(rawData);
  }

  /// Fetch promotions related to a specific product or variant
  Future<List<PromotionModel>> getProductPromotions(
    String productId, {
    String? variantId,
  }) async {
    final url = ApiEndpoints.productPromotions(productId, variantId: variantId);
    final response = await _dio.get(url);
    final rawData = response.data['data'];
    if (rawData is List) {
      return rawData
          .map((i) => PromotionModel.fromJson(i as Map<String, dynamic>))
          .toList();
    } else if (rawData is Map<String, dynamic>) {
      final items = rawData['items'] as List? ?? [];
      return items
          .map((i) => PromotionModel.fromJson(i as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  /// Fetch variants matching a selector key for a promotion
  Future<PaginatedSelectorVariantsModel> getSelectorVariants({
    required String promotionId,
    required String selectorKey,
    int limit = 20,
    String? after,
  }) async {
    final queryParams = <String, dynamic>{
      'limit': limit,
      if (after != null && after.isNotEmpty) 'after': after,
    };

    final response = await _dio.get(
      '/promotions/$promotionId/selectors/$selectorKey/variants',
      queryParameters: queryParams,
    );

    final rawData = response.data['data'] as Map<String, dynamic>? ?? {};
    return PaginatedSelectorVariantsModel.fromJson(rawData);
  }

  /// Request authoritative configuration preview for a proposed selection
  Future<PromotionPreviewResponseModel> getPromotionPreview({
    required String promotionId,
    required PromotionPreviewRequestModel request,
  }) async {
    final response = await _dio.post(
      '/promotions/$promotionId/preview',
      data: request.toJson(),
    );

    final rawData = response.data['data'] as Map<String, dynamic>? ?? {};
    return PromotionPreviewResponseModel.fromJson(rawData);
  }

  /// Submit atomic ADD_OFFER action to Cart
  Future<bool> addOfferToCart({
    required String promotionId,
    int groups = 1,
    List<PromotionPreviewItemRequest> items = const [],
    List<String>? mixVariantIds,
    bool consentToPaidRewards = false,
    String? idempotencyKey,
    PromotionPreviewSelectedGiftRequest? selectedGift,
    String? shippingAddressId,
    bool shippingAddressSpecified = false,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError.value(
        items,
        'items',
        'Atomic offer requires merchandise',
      );
    }
    final key = idempotencyKey ?? const Uuid().v4();
    final payload = <String, dynamic>{
      'action': 'ADD_OFFER',
      'promotionId': promotionId,
      'groups': groups,
      'items': items.map((i) => i.toJson()).toList(),
      if (mixVariantIds != null && mixVariantIds.isNotEmpty)
        'mixVariantIds': mixVariantIds,
      'consentToPaidRewards': consentToPaidRewards,
      if (selectedGift != null) 'selectedGift': selectedGift.toJson(),
      if (shippingAddressSpecified) 'shippingAddressId': shippingAddressId,
    };

    final response = await _dio.post(
      ApiEndpoints.cartPromotions,
      data: payload,
      options: Options(headers: {'Idempotency-Key': key}),
    );
    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<PromotionCartActionResultModel> applyOfferToCart({
    required String promotionId,
    required int groups,
    required List<PromotionPreviewItemRequest> items,
    List<String>? mixVariantIds,
    bool consentToPaidRewards = false,
    PromotionPreviewSelectedGiftRequest? selectedGift,
    String? shippingAddressId,
    bool shippingAddressSpecified = false,
    required String idempotencyKey,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError.value(
        items,
        'items',
        'Atomic offer requires merchandise',
      );
    }
    final payload = <String, dynamic>{
      'action': 'ADD_OFFER',
      'promotionId': promotionId,
      'groups': groups,
      'items': items.map((i) => i.toJson()).toList(),
      if (mixVariantIds != null && mixVariantIds.isNotEmpty)
        'mixVariantIds': mixVariantIds,
      'consentToPaidRewards': consentToPaidRewards,
      if (selectedGift != null) 'selectedGift': selectedGift.toJson(),
      if (shippingAddressSpecified) 'shippingAddressId': shippingAddressId,
    };
    final response = await _dio.post(
      ApiEndpoints.cartPromotions,
      data: payload,
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final raw = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{};
    return PromotionCartActionResultModel.fromResponse(raw);
  }

  Future<PromotionCartActionResultModel> performCartPromotionAction({
    required Map<String, dynamic> payload,
    required String idempotencyKey,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.cartPromotions,
      data: payload,
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final raw = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{};
    return PromotionCartActionResultModel.fromResponse(raw);
  }
}
