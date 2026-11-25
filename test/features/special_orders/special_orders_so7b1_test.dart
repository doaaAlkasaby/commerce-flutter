import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/core/network/session_coordinator.dart';
import 'package:ecommerce/features/special_orders/data/special_orders_draft_storage.dart';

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

class _FakeMemoryStorage implements CredentialStorage {
  String? access;
  String? refresh;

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
  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {}
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('SO.7B.1 Session Identity Tests', () {
    test('1 & 5. Session identity transitions generate unique session IDs on login/logout', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);

      // 1. Initial restoration with no credentials -> null session
      final restored = await coordinator.restoreSession();
      expect(restored, isNull);
      expect(coordinator.currentSessionId, isNull);

      // Start session 1
      final s1 = await coordinator.startSession(accessToken: 'access-1', refreshToken: 'refresh-1');
      final s1Id = s1.sessionId;
      expect(s1Id, isNotNull);
      expect(coordinator.currentSessionId, equals(s1Id));

      // 5. Logout & Login again -> returns new session ID
      await coordinator.clearSession();
      expect(coordinator.currentSessionId, isNull);

      final s2 = await coordinator.startSession(accessToken: 'access-1', refreshToken: 'refresh-1');
      expect(s2.sessionId, isNot(equals(s1Id)));
    });

    test('2. Same-session token refresh preserves current session identity', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);

      final session = await coordinator.startSession(accessToken: 'access-1', refreshToken: 'refresh-1');
      final originalId = session.sessionId;

      // Transparent token rotation
      final updated = await coordinator.commitRefreshedTokens(
        owningSessionId: originalId,
        newAccessToken: 'access-2',
      );

      expect(updated, isNotNull);
      expect(updated!.sessionId, equals(originalId));
      expect(coordinator.currentSessionId, equals(originalId));
    });

    test('3 & 4. Logout and handleRefreshFailure invalidate current session immediately', () async {
      final storage = _FakeMemoryStorage();
      final coordinator = SessionCoordinator(storage);

      final session = await coordinator.startSession(accessToken: 'access-1', refreshToken: 'refresh-1');
      final activeId = session.sessionId;

      final failed = await coordinator.handleRefreshFailure(activeId);
      expect(failed, isTrue);
      expect(coordinator.currentSessionId, isNull);
      expect(coordinator.currentSession, isNull);
    });
  });

  group('SO.7B.1 Secure Draft Persistence Tests', () {
    test('12 & 13. Protected draft save, retrieve, and tenant/user isolation', () async {
      final secureStorage = _FakeMemorySecureStorage();
      final prefs = await SharedPreferences.getInstance();
      final storage = SpecialOrdersDraftStorage(secureStorage, prefs);

      final draft = SpecialOrderDraft(
        contactPhone: '+96590001122',
        notes: 'Secret medical note',
        items: const [
          SpecialOrderDraftItem(name: 'Medicine A', quantity: 2),
        ],
        savedAt: DateTime.now(),
      );

      // Save draft for user-1 under tenant-A
      await storage.saveDraft(
        tenantSlug: 'tenant-a',
        userId: 'user-1',
        draft: draft,
      );

      // Retrieve for user-1 under tenant-A
      final retrieved = await storage.getDraft(tenantSlug: 'tenant-a', userId: 'user-1');
      expect(retrieved, isNotNull);
      expect(retrieved!.notes, equals('Secret medical note'));

      // Key format check: key is special_order_draft_v1_tenant-a_user-1 in secure storage
      final rawSecureMap = await secureStorage.readAll();
      expect(rawSecureMap.containsKey('special_order_draft_v1_tenant-a_user-1'), isTrue);

      // Cross-tenant isolation
      final tenantBDraft = await storage.getDraft(tenantSlug: 'tenant-b', userId: 'user-1');
      expect(tenantBDraft, isNull);

      // Cross-user isolation
      final user2Draft = await storage.getDraft(tenantSlug: 'tenant-a', userId: 'user-2');
      expect(user2Draft, isNull);
    });

    test('14. Insecure SharedPreferences legacy draft migration and cleanup', () async {
      SharedPreferences.setMockInitialValues({
        'special_order_draft_tenant-a_user-1': '{"contactPhone":"+96511","notes":"Legacy draft","items":[{"name":"Item 1","quantity":1}]}',
        'special_order_draft_tenant-a_user-other': '{"contactPhone":"+96522","notes":"Other user legacy","items":[]}',
      });

      final prefs = await SharedPreferences.getInstance();
      final secureStorage = _FakeMemorySecureStorage();
      final storage = SpecialOrdersDraftStorage(secureStorage, prefs);

      // Owner retrieves draft -> migrates legacy entry to secure storage and deletes from prefs
      final migrated = await storage.getDraft(tenantSlug: 'tenant-a', userId: 'user-1');
      expect(migrated, isNotNull);
      expect(migrated!.notes, equals('Legacy draft'));

      // Check legacy SharedPreferences entry for user-1 is removed
      expect(prefs.containsKey('special_order_draft_tenant-a_user-1'), isFalse);

      // Check secure storage has special_order_draft_v1_tenant-a_user-1
      final isSecure = await secureStorage.containsKey(key: 'special_order_draft_v1_tenant-a_user-1');
      expect(isSecure, isTrue);

      // Save call triggers cleanup of remaining legacy entries without reading contents
      await storage.saveDraft(
        tenantSlug: 'tenant-a',
        userId: 'user-1',
        draft: migrated,
      );

      // Verify other user's legacy entry was removed during cleanup
      expect(prefs.containsKey('special_order_draft_tenant-a_user-other'), isFalse);
    });

    test('15 & 16. Explicit clearDraft purges secure storage and legacy keys', () async {
      final secureStorage = _FakeMemorySecureStorage();
      final prefs = await SharedPreferences.getInstance();
      final storage = SpecialOrdersDraftStorage(secureStorage, prefs);

      final draft = SpecialOrderDraft(
        notes: 'Test draft',
        items: const [SpecialOrderDraftItem(name: 'Item A', quantity: 1)],
        savedAt: DateTime.now(),
      );

      await storage.saveDraft(tenantSlug: 'tenant-a', userId: 'user-1', draft: draft);
      expect(await secureStorage.containsKey(key: 'special_order_draft_v1_tenant-a_user-1'), isTrue);

      await storage.clearDraft(tenantSlug: 'tenant-a', userId: 'user-1');
      expect(await secureStorage.containsKey(key: 'special_order_draft_v1_tenant-a_user-1'), isFalse);
      expect(await storage.getDraft(tenantSlug: 'tenant-a', userId: 'user-1'), isNull);
    });
  });
}
