import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/network/session_coordinator.dart';
import 'package:ecommerce/features/auth/models/auth_response_models.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';
import 'package:ecommerce/features/special_orders/data/special_orders_draft_storage.dart';
import 'package:ecommerce/features/special_orders/data/special_orders_repository.dart';
import 'package:ecommerce/features/special_orders/models/confirmed_special_order_model.dart';
import 'package:ecommerce/features/special_orders/models/special_order_quotation_model.dart';
import 'package:ecommerce/features/special_orders/models/special_order_request_model.dart';
import 'package:ecommerce/features/special_orders/models/special_orders_pagination_model.dart';
import 'package:ecommerce/features/special_orders/presentation/providers/special_orders_availability_provider.dart';
import 'package:ecommerce/features/special_orders/presentation/providers/special_orders_provider.dart';
import 'package:ecommerce/features/special_orders/presentation/screens/special_order_create_screen.dart';
import 'package:ecommerce/features/special_orders/presentation/screens/special_order_request_detail_screen.dart';
import 'package:ecommerce/features/storefront/models/storefront_model.dart';
import 'package:ecommerce/features/storefront/presentation/providers/storefront_provider.dart';
import 'package:ecommerce/main.dart';

class _FakeMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _map = {};

  @override
  Future<String?> read({required String key, IOSOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, MacOsOptions? mOptions, WindowsOptions? wOptions}) async {
    return _map[key];
  }

  @override
  Future<void> write({required String key, required String? value, IOSOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, MacOsOptions? mOptions, WindowsOptions? wOptions}) async {
    if (value == null) {
      _map.remove(key);
    } else {
      _map[key] = value;
    }
  }

  @override
  Future<void> delete({required String key, IOSOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, MacOsOptions? mOptions, WindowsOptions? wOptions}) async {
    _map.remove(key);
  }

  @override
  Future<Map<String, String>> readAll({IOSOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, MacOsOptions? mOptions, WindowsOptions? wOptions}) async {
    return Map.from(_map);
  }

  @override
  Future<void> deleteAll({IOSOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, MacOsOptions? mOptions, WindowsOptions? wOptions}) async {
    _map.clear();
  }

  @override
  Future<bool> containsKey({required String key, IOSOptions? iOptions, AndroidOptions? aOptions, LinuxOptions? lOptions, WebOptions? webOptions, MacOsOptions? mOptions, WindowsOptions? wOptions}) async {
    return _map.containsKey(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    sharedPreferences = await SharedPreferences.getInstance();
  });

  group('1. Special Orders Local Draft Persistence Tests', () {
    test('SpecialOrdersDraftStorage saves, retrieves, and clears tenant & user scoped drafts', () async {
      final storage = SpecialOrdersDraftStorage(_FakeMemorySecureStorage(), sharedPreferences);

      final draft = SpecialOrderDraft(
        contactPhone: '+96590001122',
        notes: 'Urgent medical request',
        items: const [
          SpecialOrderDraftItem(
            name: 'Panadol Extra',
            quantity: 3,
            specifications: '500mg 24 Tablets',
          ),
        ],
        savedAt: DateTime.parse('2026-11-25T10:00:00Z'),
      );

      await storage.saveDraft(
        tenantSlug: 'kuwait-fashion',
        userId: 'usr-101',
        draft: draft,
      );

      final retrieved = await storage.getDraft(
        tenantSlug: 'kuwait-fashion',
        userId: 'usr-101',
      );

      expect(retrieved, isNotNull);
      expect(retrieved!.contactPhone, '+96590001122');
      expect(retrieved.notes, 'Urgent medical request');
      expect(retrieved.items.length, 1);
      expect(retrieved.items.first.name, 'Panadol Extra');
      expect(retrieved.items.first.quantity, 3);

      // Verify cross-user and cross-tenant isolation
      final otherUserDraft = await storage.getDraft(
        tenantSlug: 'kuwait-fashion',
        userId: 'usr-999',
      );
      expect(otherUserDraft, isNull);

      final otherTenantDraft = await storage.getDraft(
        tenantSlug: 'other-store',
        userId: 'usr-101',
      );
      expect(otherTenantDraft, isNull);

      // Clear draft
      await storage.clearDraft(
        tenantSlug: 'kuwait-fashion',
        userId: 'usr-101',
      );
      expect(
        await storage.getDraft(tenantSlug: 'kuwait-fashion', userId: 'usr-101'),
        isNull,
      );
    });
  });

  group('2. Special Orders Creation & Editing Screen UI Tests', () {
    testWidgets('SpecialOrderCreateScreen renders form fields and pre-fills product name', (tester) async {
      final sessionCoordinator = await _createTestSessionCoordinator();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appLocalizationLoaderProvider.overrideWith(() => _MockLocalizationLoader()),
            sessionCoordinatorProvider.overrideWithValue(sessionCoordinator),
            authTokenProvider.overrideWith(() => _MockAuthTokenNotifier()),
            currentUserProvider.overrideWith(() => _MockCurrentUserNotifier()),
            storefrontProvider.overrideWith((ref) => _mockEnabledStorefront()),
            specialOrdersAvailabilityProvider.overrideWith(
              () => _EnabledSpecialOrdersAvailability(),
            ),
            specialOrdersDraftStorageProvider.overrideWithValue(
              SpecialOrdersDraftStorage(_FakeMemorySecureStorage(), sharedPreferences),
            ),
            specialOrdersRepositoryProvider.overrideWithValue(_MockSpecialOrdersRepository()),
          ],
          child: MaterialApp(
            home: SpecialOrderCreateScreen(
              prefilledProductName: 'Omega 3 Fish Oil',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Request a Product'), findsOneWidget);
      expect(find.text('Omega 3 Fish Oil'), findsOneWidget);
      expect(find.text('Submit Request'), findsOneWidget);
    });

    testWidgets('Submitting form calls createRequest and navigates to detail screen', (tester) async {
      final sessionCoordinator = await _createTestSessionCoordinator();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appLocalizationLoaderProvider.overrideWith(() => _MockLocalizationLoader()),
            sessionCoordinatorProvider.overrideWithValue(sessionCoordinator),
            authTokenProvider.overrideWith(() => _MockAuthTokenNotifier()),
            currentUserProvider.overrideWith(() => _MockCurrentUserNotifier()),
            storefrontProvider.overrideWith((ref) => _mockEnabledStorefront()),
            specialOrdersAvailabilityProvider.overrideWith(
              () => _EnabledSpecialOrdersAvailability(),
            ),
            specialOrdersDraftStorageProvider.overrideWithValue(
              SpecialOrdersDraftStorage(_FakeMemorySecureStorage(), sharedPreferences),
            ),
            specialOrdersRepositoryProvider.overrideWithValue(_MockSpecialOrdersRepository()),
          ],
          child: MaterialApp(
            home: SpecialOrderCreateScreen(
              prefilledProductName: 'Panadol Extra',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Fill all TextFormFields to pass validation
      final textFormFields = find.byType(TextFormField);
      for (int i = 0; i < textFormFields.evaluate().length; i++) {
        final widget = tester.widget<TextFormField>(textFormFields.at(i));
        if (widget.controller?.text.isEmpty ?? true) {
          await tester.enterText(textFormFields.at(i), '96590001122');
        }
      }

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      expect(find.byType(SpecialOrderRequestDetailScreen), findsOneWidget);
      expect(find.text('Panadol Extra'), findsWidgets);
    });

    testWidgets('Editing QUOTED request displays quotation invalidation warning notice', (tester) async {
      final sessionCoordinator = await _createTestSessionCoordinator();

      const editingReq = SpecialOrderRequestModel(
        id: 'req-101',
        requestNumber: 'REQ-1001',
        status: 'QUOTED',
        createdAt: '2026-11-25 10:00',
        items: [
          SpecialRequestedItemModel(
            id: 'item-1',
            name: 'Panadol Extra',
            quantity: 3,
            specifications: '500mg',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appLocalizationLoaderProvider.overrideWith(() => _MockLocalizationLoader()),
            sessionCoordinatorProvider.overrideWithValue(sessionCoordinator),
            authTokenProvider.overrideWith(() => _MockAuthTokenNotifier()),
            currentUserProvider.overrideWith(() => _MockCurrentUserNotifier()),
            storefrontProvider.overrideWith((ref) => _mockEnabledStorefront()),
            specialOrdersAvailabilityProvider.overrideWith(
              () => _EnabledSpecialOrdersAvailability(),
            ),
            specialOrdersDraftStorageProvider.overrideWithValue(
              SpecialOrdersDraftStorage(_FakeMemorySecureStorage(), sharedPreferences),
            ),
            specialOrdersRepositoryProvider.overrideWithValue(_MockSpecialOrdersRepository()),
          ],
          child: MaterialApp(
            home: SpecialOrderCreateScreen(
              editingRequest: editingReq,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text(
          'Notice: Resubmitting this request will invalidate the current quotation offer.',
        ),
        findsOneWidget,
      );
    });
  });
}

class _MockLocalizationLoader extends AppLocalizationLoader {
  @override
  Future<Map<String, String>> build() async => const <String, String>{};
}

class _EnabledSpecialOrdersAvailability extends SpecialOrdersAvailability {
  @override
  bool build() => true;
}

class _MockAuthTokenNotifier extends AuthTokenNotifier {
  @override
  String? build() => 'valid-jwt-token';
}

class _MockCurrentUserNotifier extends CurrentUser {
  @override
  Future<UserDto?> build() async {
    state = const AsyncData(
      UserDto(
        id: 'usr-101',
        email: 'customer@example.com',
        firstName: 'Test',
        lastName: 'Customer',
        isEmailVerified: true,
      ),
    );
    return state.value;
  }
}

class _MockStorage implements CredentialStorage {
  String? _access = 'valid-jwt-token';
  String? _refresh = 'valid-refresh-token';

  @override
  Future<String?> readAccessToken() async => _access;
  @override
  Future<String?> readRefreshToken() async => _refresh;
  @override
  Future<bool> writeCredentials(String access, String? refresh) async {
    _access = access;
    _refresh = refresh;
    return true;
  }
  @override
  Future<bool> clearCredentials() async {
    _access = null;
    _refresh = null;
    return true;
  }
  Future<bool> clearInvalidatedMarker() async => true;
  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {}
}

Future<SessionCoordinator> _createTestSessionCoordinator() async {
  final coordinator = SessionCoordinator(_MockStorage());
  await coordinator.startSession(
    accessToken: 'valid-jwt-token',
    refreshToken: 'valid-refresh-token',
  );
  return coordinator;
}

StorefrontModel _mockEnabledStorefront() {
  return const StorefrontModel(
    id: 'st-1',
    slug: 'test-slug',
    name: 'Test Store',
    currency: 'KWD',
    settings: {
      'specialOrders': {
        'enabled': true,
        'instructionsEn': 'Please list product specifications accurately.',
      },
    },
  );
}

class _MockSpecialOrdersRepository implements SpecialOrdersRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<PaginatedSpecialOrdersModel<SpecialOrderRequestModel>> getMyRequests({
    int page = 1,
    int limit = 20,
  }) async {
    return const PaginatedSpecialOrdersModel<SpecialOrderRequestModel>(
      items: [
        SpecialOrderRequestModel(
          id: 'req-101',
          requestNumber: 'REQ-1001',
          status: 'QUOTED',
          createdAt: '2026-11-25 10:00',
          items: [
            SpecialRequestedItemModel(
              id: 'item-1',
              name: 'Panadol Extra',
              quantity: 3,
              specifications: '500mg',
            ),
          ],
        ),
      ],
      pagination: SpecialOrdersPaginationModel(
        page: 1,
        limit: 20,
        totalItems: 1,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<SpecialOrderRequestModel?> getRequestById(String id) async {
    return const SpecialOrderRequestModel(
      id: 'req-101',
      requestNumber: 'REQ-1001',
      status: 'QUOTED',
      createdAt: '2026-11-25 10:00',
      items: [
        SpecialRequestedItemModel(
          id: 'item-1',
          name: 'Panadol Extra',
          quantity: 3,
          specifications: '500mg',
        ),
      ],
    );
  }

  @override
  Future<SpecialOrderRequestModel> createRequest({
    required String idempotencyKey,
    required Map<String, dynamic> requestJson,
    List<MapEntry<String, dynamic>>? files,
  }) async {
    return const SpecialOrderRequestModel(
      id: 'req-101',
      requestNumber: 'REQ-1001',
      status: 'NEW',
      createdAt: '2026-11-25 10:00',
      items: [
        SpecialRequestedItemModel(
          id: 'item-1',
          name: 'Panadol Extra',
          quantity: 3,
          specifications: '500mg',
        ),
      ],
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
      id: 'req-101',
      requestNumber: 'REQ-1001',
      status: 'NEW',
      createdAt: '2026-11-25 10:00',
      items: [
        SpecialRequestedItemModel(
          id: 'item-1',
          name: 'Panadol Extra',
          quantity: 3,
          specifications: '500mg',
        ),
      ],
    );
  }

  @override
  Future<SpecialOrderRequestModel> cancelRequest(String requestId) async {
    return const SpecialOrderRequestModel(
      id: 'req-101',
      requestNumber: 'REQ-1001',
      status: 'CANCELLED',
      createdAt: '2026-11-25 10:00',
    );
  }

  @override
  Future<SpecialOrderRequestModel> uploadAttachments({
    required String requestId,
    required List<MapEntry<String, dynamic>> files,
  }) async {
    return const SpecialOrderRequestModel(
      id: 'req-101',
      requestNumber: 'REQ-1001',
      status: 'NEW',
      createdAt: '2026-11-25 10:00',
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
      id: 'req-101',
      requestNumber: 'REQ-1001',
      status: 'ACCEPTED',
      createdAt: '2026-11-25 10:00',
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
      id: 'req-101',
      requestNumber: 'REQ-1001',
      status: 'REJECTED',
      createdAt: '2026-11-25 10:00',
    );
  }

  @override
  Future<PaginatedSpecialOrdersModel<ConfirmedSpecialOrderModel>> getMyConfirmedOrders({
    int page = 1,
    int limit = 20,
  }) async {
    return const PaginatedSpecialOrdersModel<ConfirmedSpecialOrderModel>(
      items: [],
      pagination: SpecialOrdersPaginationModel(
        page: 1,
        limit: 20,
        totalItems: 0,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<ConfirmedSpecialOrderModel?> getConfirmedOrderById(String id) async {
    return null;
  }

  @override
  Future<ConfirmedSpecialOrderModel?> getConfirmedOrderForRequest(String requestId) async {
    return null;
  }
}
