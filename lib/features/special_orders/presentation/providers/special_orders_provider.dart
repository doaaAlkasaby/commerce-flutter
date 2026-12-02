import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';
import 'package:ecommerce/main.dart';
import '../../data/special_orders_draft_storage.dart';
import '../../data/special_orders_repository.dart';
import '../../models/confirmed_special_order_model.dart';
import '../../models/special_checkout_models.dart';
import '../../models/special_order_payment_models.dart';
import '../../models/special_order_quotation_model.dart';
import '../../models/special_order_request_model.dart';

part 'special_orders_provider.g.dart';

class SpecialOrdersScope {
  final String sessionId;
  final String userId;
  final String tenantSlug;
  final int scopeGeneration;

  const SpecialOrdersScope({
    required this.sessionId,
    required this.userId,
    required this.tenantSlug,
    required this.scopeGeneration,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpecialOrdersScope &&
          runtimeType == other.runtimeType &&
          sessionId == other.sessionId &&
          userId == other.userId &&
          tenantSlug == other.tenantSlug &&
          scopeGeneration == other.scopeGeneration;

  @override
  int get hashCode =>
      Object.hash(sessionId, userId, tenantSlug, scopeGeneration);
}

@Riverpod(keepAlive: true)
class SpecialOrdersScopeNotifier extends _$SpecialOrdersScopeNotifier {
  int _scopeGeneration = 0;
  String? _lastSessionId;
  String? _lastUserId;
  String? _lastTenantSlug;
  SpecialOrdersScope? _cachedScope;

  @override
  SpecialOrdersScope? build() {
    final sessionCoordinator = ref.watch(sessionCoordinatorProvider);
    final userAsync = ref.watch(currentUserProvider);
    final tenantSlug = ref.watch(selectedTenantSlugProvider);

    final sessionId = sessionCoordinator.currentSessionId;
    final user = userAsync.value;

    if (sessionId == null || sessionId.isEmpty || user == null) {
      _lastSessionId = null;
      _lastUserId = null;
      _lastTenantSlug = null;
      _cachedScope = null;
      return null;
    }

    if (sessionId != _lastSessionId ||
        user.id != _lastUserId ||
        tenantSlug != _lastTenantSlug) {
      _scopeGeneration++;
      _lastSessionId = sessionId;
      _lastUserId = user.id;
      _lastTenantSlug = tenantSlug;
      _cachedScope = SpecialOrdersScope(
        sessionId: sessionId,
        userId: user.id,
        tenantSlug: tenantSlug,
        scopeGeneration: _scopeGeneration,
      );
    }

    return _cachedScope;
  }
}

@Riverpod(keepAlive: true)
SpecialOrdersRepository specialOrdersRepository(Ref ref) {
  final dio = ref.watch(dioClientProvider);
  return SpecialOrdersRepository(dio);
}

@Riverpod(keepAlive: true)
SpecialOrdersDraftStorage specialOrdersDraftStorage(Ref ref) {
  return SpecialOrdersDraftStorage(
    const FlutterSecureStorage(),
    sharedPreferences,
  );
}

class PaginatedRequestsState {
  final List<SpecialOrderRequestModel> items;
  final int page;
  final int totalPages;
  final bool isLoadingMore;
  final String? loadMoreError;

  const PaginatedRequestsState({
    required this.items,
    required this.page,
    required this.totalPages,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  bool get hasMore => page < totalPages;

  PaginatedRequestsState copyWith({
    List<SpecialOrderRequestModel>? items,
    int? page,
    int? totalPages,
    bool? isLoadingMore,
    String? loadMoreError,
  }) {
    return PaginatedRequestsState(
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: loadMoreError,
    );
  }
}

class PaginatedConfirmedOrdersState {
  final List<ConfirmedSpecialOrderModel> items;
  final int page;
  final int totalPages;
  final bool isLoadingMore;
  final String? loadMoreError;

  const PaginatedConfirmedOrdersState({
    required this.items,
    required this.page,
    required this.totalPages,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  bool get hasMore => page < totalPages;

  PaginatedConfirmedOrdersState copyWith({
    List<ConfirmedSpecialOrderModel>? items,
    int? page,
    int? totalPages,
    bool? isLoadingMore,
    String? loadMoreError,
  }) {
    return PaginatedConfirmedOrdersState(
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: loadMoreError,
    );
  }
}

@riverpod
class MySpecialOrdersRequestsController
    extends _$MySpecialOrdersRequestsController {
  int _requestRevision = 0;

  @override
  Future<PaginatedRequestsState> build() async {
    _requestRevision++;
    final currentRev = _requestRevision;

    final scope = ref.watch(specialOrdersScopeProvider);

    if (scope == null) {
      return const PaginatedRequestsState(items: [], page: 1, totalPages: 1);
    }

    final repository = ref.watch(specialOrdersRepositoryProvider);
    final res = await repository.getMyRequests(page: 1, limit: 20);

    if (!ref.mounted) {
      return const PaginatedRequestsState(items: [], page: 1, totalPages: 1);
    }

    if (_requestRevision != currentRev ||
        ref.read(specialOrdersScopeProvider) != scope) {
      return const PaginatedRequestsState(items: [], page: 1, totalPages: 1);
    }

    return PaginatedRequestsState(
      items: res.items,
      page: res.pagination.page,
      totalPages: res.pagination.totalPages,
    );
  }

  Future<void> loadNextPage() async {
    final currentState = state.value;
    final scope = ref.read(specialOrdersScopeProvider);
    if (currentState == null ||
        !currentState.hasMore ||
        currentState.isLoadingMore ||
        scope == null) {
      return;
    }

    final currentRev = _requestRevision;
    state = AsyncValue.data(currentState.copyWith(isLoadingMore: true));

    try {
      final repository = ref.read(specialOrdersRepositoryProvider);
      final res = await repository.getMyRequests(
        page: currentState.page + 1,
        limit: 20,
      );

      if (!ref.mounted) return;
      if (_requestRevision != currentRev ||
          ref.read(specialOrdersScopeProvider) != scope) {
        return;
      }

      final existingIds = currentState.items.map((e) => e.id).toSet();
      final newItems = res.items
          .where((e) => !existingIds.contains(e.id))
          .toList();

      state = AsyncValue.data(
        currentState.copyWith(
          items: [...currentState.items, ...newItems],
          page: res.pagination.page,
          totalPages: res.pagination.totalPages,
          isLoadingMore: false,
          loadMoreError: null,
        ),
      );
    } catch (e) {
      if (!ref.mounted) return;
      if (_requestRevision != currentRev ||
          ref.read(specialOrdersScopeProvider) != scope) {
        return;
      }
      state = AsyncValue.data(
        currentState.copyWith(
          isLoadingMore: false,
          loadMoreError: e.toString(),
        ),
      );
    }
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

@riverpod
class MyConfirmedSpecialOrdersController
    extends _$MyConfirmedSpecialOrdersController {
  int _requestRevision = 0;

  @override
  Future<PaginatedConfirmedOrdersState> build() async {
    _requestRevision++;
    final currentRev = _requestRevision;

    final scope = ref.watch(specialOrdersScopeProvider);

    if (scope == null) {
      return const PaginatedConfirmedOrdersState(
        items: [],
        page: 1,
        totalPages: 1,
      );
    }

    final repository = ref.watch(specialOrdersRepositoryProvider);
    final res = await repository.getMyConfirmedOrders(page: 1, limit: 20);

    if (!ref.mounted) {
      return const PaginatedConfirmedOrdersState(
        items: [],
        page: 1,
        totalPages: 1,
      );
    }

    if (_requestRevision != currentRev ||
        ref.read(specialOrdersScopeProvider) != scope) {
      return const PaginatedConfirmedOrdersState(
        items: [],
        page: 1,
        totalPages: 1,
      );
    }

    return PaginatedConfirmedOrdersState(
      items: res.items,
      page: res.pagination.page,
      totalPages: res.pagination.totalPages,
    );
  }

  Future<void> loadNextPage() async {
    final currentState = state.value;
    final scope = ref.read(specialOrdersScopeProvider);
    if (currentState == null ||
        !currentState.hasMore ||
        currentState.isLoadingMore ||
        scope == null) {
      return;
    }

    final currentRev = _requestRevision;
    state = AsyncValue.data(currentState.copyWith(isLoadingMore: true));

    try {
      final repository = ref.read(specialOrdersRepositoryProvider);
      final res = await repository.getMyConfirmedOrders(
        page: currentState.page + 1,
        limit: 20,
      );

      if (!ref.mounted) return;
      if (_requestRevision != currentRev ||
          ref.read(specialOrdersScopeProvider) != scope) {
        return;
      }

      final existingIds = currentState.items.map((e) => e.id).toSet();
      final newItems = res.items
          .where((e) => !existingIds.contains(e.id))
          .toList();

      state = AsyncValue.data(
        currentState.copyWith(
          items: [...currentState.items, ...newItems],
          page: res.pagination.page,
          totalPages: res.pagination.totalPages,
          isLoadingMore: false,
          loadMoreError: null,
        ),
      );
    } catch (e) {
      if (!ref.mounted) return;
      if (_requestRevision != currentRev ||
          ref.read(specialOrdersScopeProvider) != scope) {
        return;
      }
      state = AsyncValue.data(
        currentState.copyWith(
          isLoadingMore: false,
          loadMoreError: e.toString(),
        ),
      );
    }
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

@riverpod
Future<SpecialOrderRequestModel?> specialOrderRequestDetail(
  Ref ref,
  String id,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return null;

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getRequestById(id);

  if (ref.read(specialOrdersScopeProvider) != scope) return null;

  return res;
}

@riverpod
Future<ConfirmedSpecialOrderModel?> confirmedSpecialOrderDetail(
  Ref ref,
  String id,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return null;

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getConfirmedOrderById(id);

  if (ref.read(specialOrdersScopeProvider) != scope) return null;

  return res;
}

@riverpod
Future<ConfirmedSpecialOrderModel?> confirmedSpecialOrderForRequest(
  Ref ref,
  String requestId,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return null;

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getConfirmedOrderForRequest(requestId);

  if (ref.read(specialOrdersScopeProvider) != scope) return null;

  return res;
}

@riverpod
Future<SpecialOrderQuotationModel?> specialOrderQuotation(
  Ref ref,
  String requestId,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return null;

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getQuotationForRequest(requestId);

  if (ref.read(specialOrdersScopeProvider) != scope) return null;

  return res;
}

@riverpod
Future<SpecialCheckoutContextModel?> specialCheckoutContext(
  Ref ref,
  String requestId,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return null;

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getCheckoutContext(requestId);

  if (ref.read(specialOrdersScopeProvider) != scope) return null;

  return res;
}

@riverpod
Future<SpecialCheckoutOptionsModel?> specialCheckoutOptions(
  Ref ref,
  String requestId,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return null;

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getCheckoutOptions(requestId);

  if (ref.read(specialOrdersScopeProvider) != scope) return null;

  return res;
}

@riverpod
Future<SpecialOrderPaymentSummaryModel?> specialOrderPaymentDetails(
  Ref ref,
  String orderId,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return null;

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getPaymentDetails(orderId);

  if (ref.read(specialOrdersScopeProvider) != scope) return null;

  return res;
}

@riverpod
Future<List<SpecialOrderPaymentObligationModel>> specialOrderPaymentOptions(
  Ref ref,
  String orderId,
) async {
  final scope = ref.watch(specialOrdersScopeProvider);
  if (scope == null) return [];

  final repository = ref.watch(specialOrdersRepositoryProvider);
  final res = await repository.getPaymentOptions(orderId);

  if (ref.read(specialOrdersScopeProvider) != scope) return [];

  return res;
}
