import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce/features/home/models/home_response_model.dart';
import 'package:ecommerce/features/storefront/presentation/providers/storefront_provider.dart';

import '../../data/product_repository.dart';

part 'similar_products_provider.g.dart';

@Riverpod(keepAlive: true)
ProductRepository productRepository(Ref ref) {
  final dio = ref.watch(dioClientProvider);
  return ProductRepository(dio);
}

@Riverpod(keepAlive: true)
Future<ProductRecommendationsResultModel> productRecommendations(
  Ref ref,
  String productId,
) async {
  final storefrontAsync = ref.watch(storefrontProvider);

  // Unresolved, loading, or failed settings state -> do NOT request recommendations!
  if (!storefrontAsync.hasValue ||
      storefrontAsync.isLoading ||
      storefrontAsync.hasError) {
    return const ProductRecommendationsResultModel(
      similarEnabled: false,
      similarItems: [],
      complementaryEnabled: false,
      complementaryItems: [],
    );
  }

  final storefront = storefrontAsync.value;
  if (storefront == null) {
    return const ProductRecommendationsResultModel(
      similarEnabled: false,
      similarItems: [],
      complementaryEnabled: false,
      complementaryItems: [],
    );
  }

  final showSimilar = storefront.showSimilarProducts;
  final showComplementary = storefront.showComplementaryProducts;

  if (!showSimilar && !showComplementary) {
    return const ProductRecommendationsResultModel(
      similarEnabled: false,
      similarItems: [],
      complementaryEnabled: false,
      complementaryItems: [],
    );
  }

  final repository = ref.watch(productRepositoryProvider);
  try {
    final result = await repository.getRecommendations(
      productId,
      limit: 8,
      includeComplementary: showComplementary,
      complementaryLimit: 15,
    );

    final seenIds = <String>{productId};

    final filteredComplementary = <ProductModel>[];
    if (showComplementary && result.complementaryEnabled) {
      for (final item in result.complementaryItems) {
        if (item.id.isNotEmpty &&
            item.id != productId &&
            !seenIds.contains(item.id)) {
          seenIds.add(item.id);
          filteredComplementary.add(item);
          if (filteredComplementary.length == 15) break;
        }
      }
    }

    final filteredSimilar = <ProductModel>[];
    if (showSimilar && result.similarEnabled) {
      for (final item in result.similarItems) {
        if (item.id.isNotEmpty &&
            item.id != productId &&
            !seenIds.contains(item.id)) {
          seenIds.add(item.id);
          filteredSimilar.add(item);
          if (filteredSimilar.length == 8) break;
        }
      }
    }

    return ProductRecommendationsResultModel(
      similarEnabled: showSimilar && result.similarEnabled,
      similarItems: filteredSimilar,
      complementaryEnabled: showComplementary && result.complementaryEnabled,
      complementaryItems: filteredComplementary,
    );
  } catch (_) {
    return const ProductRecommendationsResultModel(
      similarEnabled: false,
      similarItems: [],
      complementaryEnabled: false,
      complementaryItems: [],
    );
  }
}

@Riverpod(keepAlive: true)
Future<List<ProductModel>> similarProducts(Ref ref, String productId) async {
  final recs = await ref.watch(
    productRecommendationsProvider(productId).future,
  );
  return recs.similarEnabled ? recs.similarItems : const [];
}

@Riverpod(keepAlive: true)
Future<List<ProductModel>> complementaryProducts(
  Ref ref,
  String productId,
) async {
  final recs = await ref.watch(
    productRecommendationsProvider(productId).future,
  );
  return recs.complementaryEnabled ? recs.complementaryItems : const [];
}

@Riverpod(keepAlive: true)
class CartSourceProductIds extends _$CartSourceProductIds {
  Set<String>? _previousState;
  String? _scopeKey;

  @override
  Set<String> build() {
    final tenantSlug = ref.watch(selectedTenantSlugProvider);
    final session = ref.watch(sessionCoordinatorProvider).currentSession;
    final sessionId = session?.sessionId;

    if (tenantSlug.isEmpty || sessionId == null) {
      _scopeKey = null;
      _previousState = null;
      return const {};
    }

    final currentScopeKey = '${tenantSlug}_$sessionId';

    if (_scopeKey != currentScopeKey) {
      _scopeKey = currentScopeKey;
      _previousState = null;
    }

    final cartAsync = ref.watch(cartProvider);

    if (!cartAsync.hasValue &&
        _previousState != null &&
        _previousState!.isNotEmpty) {
      return _previousState!;
    }

    final items = cartAsync.value?.items ?? [];
    final newSet = items
        .map((item) => item.variant.product.id)
        .where((id) => id.isNotEmpty)
        .toSet();

    if (_previousState != null && setEquals(_previousState, newSet)) {
      return _previousState!;
    }

    _previousState = newSet;
    return newSet;
  }
}

@Riverpod(keepAlive: true)
class CartRecommendations extends _$CartRecommendations {
  String? _lastSessionId;
  String? _lastTenantSlug;
  Set<String>? _lastCartProductIds;
  int _requestGeneration = 0;

  @override
  Future<List<ProductModel>> build() async {
    final storefrontAsync = ref.watch(storefrontProvider);

    if (!storefrontAsync.hasValue ||
        storefrontAsync.isLoading ||
        storefrontAsync.hasError) {
      return const [];
    }

    final storefront = storefrontAsync.value;
    if (storefront == null || !storefront.showCartRecommendations) {
      return const [];
    }

    final token = ref.watch(authTokenProvider);
    if (token == null || token.isEmpty) {
      _lastSessionId = null;
      _lastTenantSlug = null;
      _lastCartProductIds = null;
      return const [];
    }

    final tenantSlug = ref.watch(selectedTenantSlugProvider);
    final session = ref.watch(sessionCoordinatorProvider).currentSession;
    final sessionId = session?.sessionId;

    if (tenantSlug.isEmpty || sessionId == null) {
      _lastSessionId = null;
      _lastTenantSlug = null;
      _lastCartProductIds = null;
      return const [];
    }

    final cartProductIds = ref.watch(cartSourceProductIdsProvider);
    if (cartProductIds.isEmpty) {
      return const [];
    }

    // Protection against token rotation: if tenant, session, and cart Product IDs are unchanged, return cached recommendations!
    if (_lastTenantSlug == tenantSlug &&
        _lastSessionId == sessionId &&
        _lastCartProductIds != null &&
        setEquals(_lastCartProductIds, cartProductIds) &&
        state.hasValue) {
      return state.value!;
    }

    final isFirstLoad = (_lastTenantSlug != tenantSlug ||
        _lastSessionId != sessionId ||
        _lastCartProductIds == null);

    _lastTenantSlug = tenantSlug;
    _lastSessionId = sessionId;
    _lastCartProductIds = Set.from(cartProductIds);

    _requestGeneration++;
    final currentGeneration = _requestGeneration;

    // Debounce 400ms ONLY when Product IDs change dynamically after initial load
    if (!isFirstLoad) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }

    // Stale response fencing
    if (_requestGeneration != currentGeneration ||
        ref.read(selectedTenantSlugProvider) != tenantSlug ||
        ref.read(sessionCoordinatorProvider).currentSession?.sessionId !=
            sessionId) {
      return const [];
    }

    final repository = ref.watch(productRepositoryProvider);
    try {
      final result = await repository.getCartRecommendations(limit: 15);

      if (_requestGeneration != currentGeneration ||
          ref.read(selectedTenantSlugProvider) != tenantSlug ||
          ref.read(sessionCoordinatorProvider).currentSession?.sessionId !=
              sessionId) {
        return const [];
      }

      if (!result.enabled || result.items.isEmpty) {
        return const [];
      }

      final filtered = result.items
          .where(
            (item) => item.id.isNotEmpty && !cartProductIds.contains(item.id),
          )
          .take(15)
          .toList();

      return filtered;
    } catch (_) {
      return const [];
    }
  }
}
