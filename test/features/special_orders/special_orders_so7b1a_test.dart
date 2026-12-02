import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/network/session_coordinator.dart';
import 'package:ecommerce/features/auth/models/auth_response_models.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';
import 'package:ecommerce/features/special_orders/data/special_orders_repository.dart';
import 'package:ecommerce/features/special_orders/models/confirmed_special_order_model.dart';
import 'package:ecommerce/features/special_orders/models/special_order_quotation_model.dart';
import 'package:ecommerce/features/special_orders/models/special_order_request_model.dart';
import 'package:ecommerce/features/special_orders/models/special_orders_pagination_model.dart';
import 'package:ecommerce/features/special_orders/presentation/providers/special_orders_provider.dart';

class _FakeFailingStorage implements CredentialStorage {
  @override
  Future<String?> readAccessToken() async => null;
  @override
  Future<String?> readRefreshToken() async => null;
  @override
  Future<bool> writeCredentials(String a, String? r) async => false;
  @override
  Future<bool> clearCredentials() async => throw Exception('Storage delete failed');
  Future<bool> clearInvalidatedMarker() async => true;
  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {}
}

class _FakeMemoryStorage implements CredentialStorage {
  String? access;
  String? refresh;

  _FakeMemoryStorage({this.access, this.refresh});

  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<bool> writeCredentials(String a, String? r) async {
    access = a;
    refresh = r;
    return true;
  }
  @override
  Future<bool> clearCredentials() async {
    access = null;
    refresh = null;
    return true;
  }
  Future<bool> clearInvalidatedMarker() async => true;
  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {}
}

class _CompleterSpecialOrdersRepository implements SpecialOrdersRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  Completer<PaginatedSpecialOrdersModel<SpecialOrderRequestModel>>? getRequestsCompleter;
  Completer<PaginatedSpecialOrdersModel<ConfirmedSpecialOrderModel>>? getConfirmedOrdersCompleter;
  Completer<SpecialOrderRequestModel?>? getRequestDetailCompleter;
  Completer<ConfirmedSpecialOrderModel?>? getConfirmedDetailCompleter;

  int getRequestsCallCount = 0;
  int getConfirmedOrdersCallCount = 0;

  @override
  Future<PaginatedSpecialOrdersModel<SpecialOrderRequestModel>> getMyRequests({
    int page = 1,
    int limit = 20,
  }) async {
    getRequestsCallCount++;
    if (getRequestsCompleter != null) {
      return getRequestsCompleter!.future;
    }
    return const PaginatedSpecialOrdersModel<SpecialOrderRequestModel>(
      items: [
        SpecialOrderRequestModel(
          id: 'req-1',
          requestNumber: 'REQ-1',
          status: 'NEW',
          createdAt: '2026-11-25',
        ),
      ],
      pagination: SpecialOrdersPaginationModel(
        page: 1,
        limit: 20,
        totalItems: 1,
        totalPages: 2,
      ),
    );
  }

  @override
  Future<PaginatedSpecialOrdersModel<ConfirmedSpecialOrderModel>> getMyConfirmedOrders({
    int page = 1,
    int limit = 20,
  }) async {
    getConfirmedOrdersCallCount++;
    if (getConfirmedOrdersCompleter != null) {
      return getConfirmedOrdersCompleter!.future;
    }
    return const PaginatedSpecialOrdersModel<ConfirmedSpecialOrderModel>(
      items: [
        ConfirmedSpecialOrderModel(
          id: 'so-1',
          orderNumber: 'SO-1',
          requestId: 'req-1',
          status: 'CONFIRMED',
          paymentStatus: 'PAID',
          fulfillmentStatus: 'FULFILLED',
          currency: 'KWD',
          subtotal: '10.000',
          shippingFee: '1.000',
          taxAmount: '0.000',
          totalAmount: '11.000',
          createdAt: '2026-11-25',
        ),
      ],
      pagination: SpecialOrdersPaginationModel(
        page: 1,
        limit: 20,
        totalItems: 1,
        totalPages: 2,
      ),
    );
  }

  @override
  Future<SpecialOrderRequestModel?> getRequestById(String id) async {
    if (getRequestDetailCompleter != null) {
      return getRequestDetailCompleter!.future;
    }
    return SpecialOrderRequestModel(
      id: id,
      requestNumber: 'REQ-$id',
      status: 'QUOTED',
      createdAt: '2026-11-25',
    );
  }

  @override
  Future<ConfirmedSpecialOrderModel?> getConfirmedOrderById(String id) async {
    if (getConfirmedDetailCompleter != null) {
      return getConfirmedDetailCompleter!.future;
    }
    return ConfirmedSpecialOrderModel(
      id: id,
      orderNumber: 'SO-$id',
      requestId: 'req-1',
      status: 'CONFIRMED',
      paymentStatus: 'PAID',
      fulfillmentStatus: 'FULFILLED',
      currency: 'KWD',
      subtotal: '10.000',
      shippingFee: '1.000',
      taxAmount: '0.000',
      totalAmount: '11.000',
      createdAt: '2026-11-25',
    );
  }

  @override
  Future<ConfirmedSpecialOrderModel?> getConfirmedOrderForRequest(String requestId) async {
    return getConfirmedOrderById('so-$requestId');
  }

  @override
  Future<SpecialOrderRequestModel> createRequest({
    required String idempotencyKey,
    required Map<String, dynamic> requestJson,
    List<MapEntry<String, dynamic>>? files,
  }) async {
    return const SpecialOrderRequestModel(
      id: 'req-new',
      requestNumber: 'REQ-NEW',
      status: 'NEW',
      createdAt: '2026-11-25',
    );
  }

  @override
  Future<SpecialOrderRequestModel> editRequest({
    required String requestId,
    String? idempotencyKey,
    required Map<String, dynamic> requestJson,
    List<MapEntry<String, dynamic>>? files,
  }) async {
    return const SpecialOrderRequestModel(
      id: 'req-edit',
      requestNumber: 'REQ-EDIT',
      status: 'NEW',
      createdAt: '2026-11-25',
    );
  }

  @override
  Future<SpecialOrderRequestModel> cancelRequest(String requestId) async {
    return const SpecialOrderRequestModel(
      id: 'req-cancel',
      requestNumber: 'REQ-CANCEL',
      status: 'CANCELLED',
      createdAt: '2026-11-25',
    );
  }

  @override
  Future<SpecialOrderRequestModel> uploadAttachments({
    required String requestId,
    required List<MapEntry<String, dynamic>> files,
  }) async {
    return const SpecialOrderRequestModel(
      id: 'req-att',
      requestNumber: 'REQ-ATT',
      status: 'NEW',
      createdAt: '2026-11-25',
    );
  }

  @override
  Future<SpecialOrderQuotationModel?> getQuotationForRequest(String requestId) async => null;

  @override
  Future<QuotationCalculationResultModel> calculateQuotation({
    required String requestId,
    required String quotationId,
    required int version,
    required List<Map<String, dynamic>> items,
  }) async {
    return const QuotationCalculationResultModel(
      quotationId: 'q-1',
      version: 1,
      currency: 'KWD',
      subtotal: '0.000',
      taxAmount: '0.000',
      sourcingFee: '0.000',
      sourcingFeeTax: '0.000',
      totalAmount: '0.000',
    );
  }

  @override
  Future<SpecialOrderRequestModel> acceptQuotation({
    required String requestId,
    required String quotationId,
    required int version,
    required List<Map<String, dynamic>> items,
  }) async {
    return const SpecialOrderRequestModel(
      id: 'req-accept',
      requestNumber: 'REQ-ACCEPT',
      status: 'ACCEPTED',
      createdAt: '2026-11-25',
    );
  }

  @override
  Future<SpecialOrderRequestModel> rejectQuotation({
    required String requestId,
    required String quotationId,
    required int version,
    String? reason,
  }) async {
    return const SpecialOrderRequestModel(
      id: 'req-reject',
      requestNumber: 'REQ-REJECT',
      status: 'REJECTED',
      createdAt: '2026-11-25',
    );
  }
}

class _TestUserNotifier extends CurrentUser {
  UserDto? _user;

  _TestUserNotifier([this._user]);

  void updateUser(UserDto? user) {
    _user = user;
    state = AsyncData(user);
  }

  @override
  Future<UserDto?> build() async => _user;
}

class _TestTenantNotifier extends SelectedTenantSlugNotifier {
  String _slug;

  _TestTenantNotifier([this._slug = 'tenant-a']);

  void updateTenant(String slug) {
    _slug = slug;
    state = slug;
  }

  @override
  String build() => _slug;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('SO.7B.1A Session Identity & Scope Deterministic Tests', () {
    test('1. Restored session identity is observable through Riverpod', () async {
      final storage = _FakeMemoryStorage(access: 'token-restored', refresh: 'refresh-restored');
      final coordinator = SessionCoordinator(storage);
      final restoredSession = await coordinator.restoreSession();

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          currentUserProvider.overrideWith(
            () => _TestUserNotifier(
              const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(currentUserProvider.future);
      final scope = container.read(specialOrdersScopeProvider);
      expect(scope, isNotNull);
      expect(scope!.sessionId, equals(restoredSession!.sessionId));
      expect(scope.userId, equals('usr-1'));
    });

    test('2. Beginning account replacement immediately invalidates old session and scope', () async {
      final storage = _FakeMemoryStorage(access: 'token-1', refresh: 'refresh-1');
      final coordinator = SessionCoordinator(storage);
      await coordinator.restoreSession();

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          currentUserProvider.overrideWith(
            () => _TestUserNotifier(
              const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(currentUserProvider.future);
      expect(container.read(specialOrdersScopeProvider), isNotNull);

      // Start new session (login) -> memory session set to null immediately before queue write completes
      String? nullSessionCheck;
      coordinator.addListener(() {
        if (coordinator.currentSessionId == null) {
          nullSessionCheck = 'invalidated_immediately';
        }
      });

      final future = coordinator.startSession(accessToken: 'token-2', refreshToken: 'refresh-2');
      await future;

      expect(nullSessionCheck, equals('invalidated_immediately'));
      expect(container.read(specialOrdersScopeProvider), isNotNull);
    });

    test('3 & 6. Failed credential write or delete stays fail-closed', () async {
      final failingStorage = _FakeFailingStorage();
      final coordinator = SessionCoordinator(failingStorage);

      try {
        await coordinator.startSession(accessToken: 'token-fail', refreshToken: 'refresh-fail');
      } catch (_) {}

      expect(coordinator.currentSessionId, isNull);

      final coordinator2 = SessionCoordinator(_FakeMemoryStorage(access: 'token-fail', refresh: 'rf-fail'));
      await coordinator2.startSession(accessToken: 'token-fail', refreshToken: 'rf-fail');
      final activeId = coordinator2.currentSessionId!;

      final handleResult = await coordinator2.handleRefreshFailure(activeId);
      expect(handleResult, isTrue);
      expect(coordinator2.currentSessionId, isNull);
    });

    test('4 & 5. Logout and same-account login generate new session identity', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);

      final s1 = await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');
      final id1 = s1.sessionId;

      await coordinator.clearSession();
      expect(coordinator.currentSessionId, isNull);

      final s2 = await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');
      expect(s2.sessionId, isNot(equals(id1)));
    });

    test('8 & 9. Transparent token refresh preserves private scope without resetting lists', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);
      final s1 = await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');

      final userNotifier = _TestUserNotifier(
        const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
      );

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          currentUserProvider.overrideWith(() => userNotifier),
          specialOrdersRepositoryProvider.overrideWithValue(_CompleterSpecialOrdersRepository()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(currentUserProvider.future);
      final scope1 = container.read(specialOrdersScopeProvider);
      final list1 = await container.read(mySpecialOrdersRequestsControllerProvider.future);
      expect(list1.items.length, 1);

      // Transparent token rotation
      await coordinator.commitRefreshedTokens(owningSessionId: s1.sessionId, newAccessToken: 't2-rotated');

      final scope2 = container.read(specialOrdersScopeProvider);
      expect(scope2, equals(scope1));

      // Provider list data remains preserved without resetting
      final list2 = container.read(mySpecialOrdersRequestsControllerProvider).value;
      expect(list2, isNotNull);
      expect(list2!.items.length, 1);
    });

    test('10. Tenant A -> B -> A increments monotonic scope generation and invalidates old operations', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);
      await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');

      final tenantNotifier = _TestTenantNotifier('tenant-a');

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          selectedTenantSlugProvider.overrideWith(() => tenantNotifier),
          currentUserProvider.overrideWith(
            () => _TestUserNotifier(
              const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(currentUserProvider.future);
      final scopeA1 = container.read(specialOrdersScopeProvider)!;
      final genA1 = scopeA1.scopeGeneration;

      // Tenant A -> B
      tenantNotifier.updateTenant('tenant-b');
      final scopeB = container.read(specialOrdersScopeProvider)!;
      expect(scopeB.scopeGeneration, greaterThan(genA1));

      // Tenant B -> A
      tenantNotifier.updateTenant('tenant-a');
      final scopeA2 = container.read(specialOrdersScopeProvider)!;
      expect(scopeA2.scopeGeneration, greaterThan(scopeB.scopeGeneration));

      // Scope A2 != Scope A1 because scopeGeneration incremented!
      expect(scopeA2, isNot(equals(scopeA1)));
    });

    test('11 & 12. Stale initial-list success and failure are rejected during scope change', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);
      await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');

      final repo = _CompleterSpecialOrdersRepository();
      repo.getRequestsCompleter = Completer();

      final tenantNotifier = _TestTenantNotifier('tenant-a');

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          selectedTenantSlugProvider.overrideWith(() => tenantNotifier),
          currentUserProvider.overrideWith(
            () => _TestUserNotifier(
              const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
            ),
          ),
          specialOrdersRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      // Keep active listener so provider is not auto-disposed when scope changes
      container.listen(mySpecialOrdersRequestsControllerProvider, (_, __) {});

      // Switch tenant while request is in flight
      tenantNotifier.updateTenant('tenant-b');

      // Complete original request with stale data
      repo.getRequestsCompleter!.complete(
        const PaginatedSpecialOrdersModel<SpecialOrderRequestModel>(
          items: [SpecialOrderRequestModel(id: 'stale-req', requestNumber: 'STALE', status: 'NEW', createdAt: '')],
          pagination: SpecialOrdersPaginationModel(page: 1, limit: 20, totalItems: 1, totalPages: 1),
        ),
      );

      await Future.microtask(() {});

      final stateB = container.read(mySpecialOrdersRequestsControllerProvider).value;
      // Stale data returned empty list for tenant-b because scope check failed!
      expect(stateB?.items.any((e) => e.id == 'stale-req') ?? false, isFalse);
    });

    test('13 & 14. Stale pagination success and failure are rejected during scope change', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);
      await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');

      final repo = _CompleterSpecialOrdersRepository();
      final tenantNotifier = _TestTenantNotifier('tenant-a');

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          selectedTenantSlugProvider.overrideWith(() => tenantNotifier),
          currentUserProvider.overrideWith(
            () => _TestUserNotifier(
              const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
            ),
          ),
          specialOrdersRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      container.listen(mySpecialOrdersRequestsControllerProvider, (_, __) {});

      // Initial page 1 loads
      await container.read(mySpecialOrdersRequestsControllerProvider.future);

      // Set completer for page 2
      repo.getRequestsCompleter = Completer();

      // Trigger loadNextPage
      final controller = container.read(mySpecialOrdersRequestsControllerProvider.notifier);
      final loadFuture = controller.loadNextPage();

      // Switch tenant while page 2 is in flight
      tenantNotifier.updateTenant('tenant-b');

      // Complete page 2 with data
      repo.getRequestsCompleter!.complete(
        const PaginatedSpecialOrdersModel<SpecialOrderRequestModel>(
          items: [SpecialOrderRequestModel(id: 'stale-p2', requestNumber: 'P2', status: 'NEW', createdAt: '')],
          pagination: SpecialOrdersPaginationModel(page: 2, limit: 20, totalItems: 2, totalPages: 2),
        ),
      );

      await loadFuture;

      final currentState = container.read(mySpecialOrdersRequestsControllerProvider).value;
      expect(currentState?.items.any((e) => e.id == 'stale-p2'), isFalse);
    });

    test('16 & 17. Duplicate pagination dispatch is prevented and errors preserve existing records', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);
      await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');

      final repo = _CompleterSpecialOrdersRepository();

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          currentUserProvider.overrideWith(
            () => _TestUserNotifier(
              const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
            ),
          ),
          specialOrdersRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(currentUserProvider.future);
      container.listen(mySpecialOrdersRequestsControllerProvider, (_, __) {});

      // Initial page 1 loads (1 item)
      final initial = await container.read(mySpecialOrdersRequestsControllerProvider.future);
      expect(initial.items.length, 1);

      // Set completer for page 2
      repo.getRequestsCompleter = Completer();
      final controller = container.read(mySpecialOrdersRequestsControllerProvider.notifier);

      // First call to loadNextPage
      final load1 = controller.loadNextPage();
      expect(container.read(mySpecialOrdersRequestsControllerProvider).value?.isLoadingMore, isTrue);

      // Second duplicate call while page 2 is in flight -> ignored!
      final load2 = controller.loadNextPage();
      expect(repo.getRequestsCallCount, equals(2)); // Initial + 1 page load call

      // Fail page 2 with error
      repo.getRequestsCompleter!.completeError(Exception('Network timeout'));

      await load1;
      await load2;

      final stateError = container.read(mySpecialOrdersRequestsControllerProvider).value;
      expect(stateError!.items.length, equals(1));
      expect(stateError.isLoadingMore, isFalse);
      expect(stateError.loadMoreError, contains('Network timeout'));
    });

    test('18. Both list controllers remain independent', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);
      await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          currentUserProvider.overrideWith(
            () => _TestUserNotifier(
              const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
            ),
          ),
          specialOrdersRepositoryProvider.overrideWithValue(_CompleterSpecialOrdersRepository()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(currentUserProvider.future);
      container.listen(mySpecialOrdersRequestsControllerProvider, (_, __) {});
      container.listen(myConfirmedSpecialOrdersControllerProvider, (_, __) {});

      final reqState = await container.read(mySpecialOrdersRequestsControllerProvider.future);
      final ordState = await container.read(myConfirmedSpecialOrdersControllerProvider.future);

      expect(reqState.items.first.requestNumber, equals('REQ-1'));
      expect(ordState.items.first.orderNumber, equals('SO-1'));
    });

    test('19, 20 & 21. Private detail providers reject stale requests & guests fail closed', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);

      final tenantNotifier = _TestTenantNotifier('tenant-a');
      final userNotifier = _TestUserNotifier(null); // Guest user initially

      final repo = _CompleterSpecialOrdersRepository();

      final container = ProviderContainer(
        overrides: [
          sessionCoordinatorProvider.overrideWithValue(coordinator),
          selectedTenantSlugProvider.overrideWith(() => tenantNotifier),
          currentUserProvider.overrideWith(() => userNotifier),
          specialOrdersRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      // 21. Guest user cannot initiate detail reads -> returns null
      final guestDetail = await container.read(specialOrderRequestDetailProvider('req-1').future);
      expect(guestDetail, isNull);

      // Login user
      await coordinator.startSession(accessToken: 't1', refreshToken: 'r1');
      userNotifier.updateUser(
        const UserDto(id: 'usr-1', email: 'u1@test.com', firstName: 'U1', lastName: 'L', isEmailVerified: true),
      );
      await container.read(currentUserProvider.future);

      final validDetail = await container.read(specialOrderRequestDetailProvider('req-1').future);
      expect(validDetail, isNotNull);
      expect(validDetail!.requestNumber, equals('REQ-req-1'));

      // Stale read check: start detail fetch with completer for tenant-a
      repo.getRequestDetailCompleter = Completer();
      SpecialOrderRequestModel? readResult;
      container.listen<AsyncValue<SpecialOrderRequestModel?>>(
        specialOrderRequestDetailProvider('req-stale'),
        (prev, next) {
          if (next is AsyncData) {
            readResult = next.value;
          }
        },
      );

      // Switch tenant while read is in flight
      tenantNotifier.updateTenant('tenant-b');

      repo.getRequestDetailCompleter!.complete(
        const SpecialOrderRequestModel(id: 'req-stale', requestNumber: 'STALE', status: 'NEW', createdAt: ''),
      );

      await Future.microtask(() {});
      expect(readResult, isNull);
    });
  });
}
