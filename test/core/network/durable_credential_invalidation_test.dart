import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/core/network/session_coordinator.dart';

class _FakeDurableSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _map = {};
  bool failAccessDelete = false;
  bool failRefreshDelete = false;
  bool failMarkerWrite = false;
  bool failWriteCredentials = false;
  bool failRefreshWrite = false;
  bool failMarkerRead = false;
  bool failAccessRead = false;

  Completer<void>? writeBarrier;
  Completer<void>? deleteBarrier;

  _FakeDurableSecureStorage({Map<String, String>? initialData}) {
    if (initialData != null) {
      _map.addAll(initialData);
    }
  }

  Map<String, String> get rawMap => Map.unmodifiable(_map);

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key == 'session_invalidated_v1' && failMarkerRead) {
      throw Exception('KeyStore marker read error');
    }
    if (key == 'access_token' && failAccessRead) {
      throw Exception('KeyStore access_token read error');
    }
    return _map[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (writeBarrier != null) {
      await writeBarrier!.future;
    }
    if (key == 'session_invalidated_v1' && failMarkerWrite) {
      throw Exception('KeyStore marker write error');
    }
    if ((key == 'access_token' || key == 'refresh_token') &&
        failWriteCredentials) {
      throw Exception('KeyStore write error');
    }
    if (key == 'refresh_token' && failRefreshWrite) {
      throw Exception('KeyStore refresh_token write error');
    }
    if (value == null) {
      _map.remove(key);
    } else {
      _map[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (deleteBarrier != null) {
      await deleteBarrier!.future;
    }
    if (key == 'access_token' && failAccessDelete) {
      throw Exception('KeyStore access_token delete error');
    }
    if (key == 'refresh_token' && failRefreshDelete) {
      throw Exception('KeyStore refresh_token delete error');
    }
    _map.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailingSharedPreferences implements SharedPreferences {
  final Map<String, dynamic> _data = {};

  _FailingSharedPreferences([Map<String, dynamic>? initial]) {
    if (initial != null) _data.addAll(initial);
  }

  @override
  Future<bool> remove(String key) async {
    return false; // Force removal to fail
  }

  @override
  String? getString(String key) => _data[key]?.toString();

  @override
  bool? getBool(String key) => _data[key] as bool?;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('SO.7B.1A.3-R Durable Credential Invalidation Tests (D1–D10)', () {
    test(
      'D1 — Normal cold restoration restores correct access and refresh credentials',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator1 = SessionCoordinator(storage);

        final session1 = await coordinator1.startSession(
          accessToken: 'access-100',
          refreshToken: 'refresh-100',
        );
        expect(session1.accessToken, equals('access-100'));

        // Construct a second coordinator simulating cold restart with same storage
        final coordinator2 = SessionCoordinator(storage);
        final restoredSession = await coordinator2.restoreSession();

        expect(restoredSession, isNotNull);
        expect(restoredSession!.accessToken, equals('access-100'));
        expect(restoredSession.refreshToken, equals('refresh-100'));
      },
    );

    test(
      'D2 — Independent deletion attempts occur when access_token deletion fails',
      () async {
        final secureStorage = _FakeDurableSecureStorage(
          initialData: {'access_token': 'acc-d2', 'refresh_token': 'ref-d2'},
        );
        secureStorage.failAccessDelete = true; // access_token delete will throw

        final storage = SecureCredentialStorage(secureStorage);
        final ok = await storage.clearCredentials();

        // clearCredentials returns false because access delete threw, BUT refresh delete and marker write succeeded!
        expect(ok, isFalse);
        expect(secureStorage.rawMap['session_invalidated_v1'], equals('true'));
        expect(
          secureStorage.rawMap['access_token'],
          equals('acc-d2'),
        ); // undeleted physically
        expect(
          secureStorage.rawMap['refresh_token'],
          isNull,
        ); // refresh_token delete was still attempted and succeeded!
      },
    );

    test(
      'D3 — Failed logout cleanup and cold restart prevents restoring invalidated session',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator1 = SessionCoordinator(storage);

        final sessionA = await coordinator1.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );
        expect(coordinator1.currentSessionId, equals(sessionA.sessionId));

        // Block delete barrier to verify immediate in-memory invalidation
        secureStorage.deleteBarrier = Completer<void>();
        secureStorage.failAccessDelete = true;

        final clearFuture = coordinator1.clearSession();

        // In-memory session invalidated fail-closed immediately before queue finishes!
        expect(coordinator1.currentSessionId, isNull);
        expect(coordinator1.currentSession, isNull);

        // Release delete barrier
        secureStorage.deleteBarrier!.complete();
        try {
          await clearFuture;
        } catch (_) {}

        // Physical access token is still present in storage due to failure
        expect(secureStorage.rawMap['access_token'], equals('access-A'));
        // Invalidation marker is stored
        expect(secureStorage.rawMap['session_invalidated_v1'], equals('true'));

        // Cold restart with new coordinator using same storage
        final coordinator2 = SessionCoordinator(storage);
        final restored = await coordinator2.restoreSession();

        // Session A CANNOT be restored even though physical token was present!
        expect(restored, isNull);
        expect(coordinator2.currentSessionId, isNull);
      },
    );

    test(
      'D4 — Permanent refresh failure and cold restart prevents restoring session',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        secureStorage.failAccessDelete = true;

        final storage = SecureCredentialStorage(secureStorage);
        final coordinator1 = SessionCoordinator(storage);

        final sessionA = await coordinator1.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );
        final sessionAId = sessionA.sessionId;

        secureStorage.deleteBarrier = Completer<void>();
        final handleFuture = coordinator1.handleRefreshFailure(sessionAId);

        // Immediate in-memory invalidation check
        expect(coordinator1.currentSessionId, isNull);

        secureStorage.deleteBarrier!.complete();
        final handled = await handleFuture;

        expect(handled, isFalse); // returns false due to storage clear error
        expect(
          coordinator1.currentSessionId,
          isNull,
        ); // memory cleared fail-closed!

        // Cold restart
        final coordinator2 = SessionCoordinator(storage);
        final restored = await coordinator2.restoreSession();

        expect(restored, isNull);
        expect(coordinator2.currentSessionId, isNull);
      },
    );

    test(
      'D5 — Legacy credential resurrection prevention and failed removal handling',
      () async {
        final prefs = _FailingSharedPreferences({
          'access_token': 'legacy-access-d5',
          'refresh_token': 'legacy-refresh-d5',
        });

        final secureStorage = _FakeDurableSecureStorage(
          initialData: {
            'session_invalidated_v1': 'true', // Marker recorded
          },
        );
        final storage = SecureCredentialStorage(secureStorage);

        // Attempt migration and restore
        final coordinator = SessionCoordinator(storage, prefs);
        final restored = await coordinator.restoreSession();

        // Legacy credentials must NOT be migrated into an active session even when remove returns false!
        expect(restored, isNull);
        expect(coordinator.currentSessionId, isNull);

        // Subsequent new login B
        final sessionB = await coordinator.startSession(
          accessToken: 'access-B',
          refreshToken: 'refresh-B',
        );
        expect(sessionB.accessToken, equals('access-B'));

        // Cold restart
        final coordinator2 = SessionCoordinator(storage);
        final restored2 = await coordinator2.restoreSession();
        expect(restored2!.accessToken, equals('access-B'));
      },
    );

    test(
      'D6 — Successful new login after invalidation restores only new session credentials',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator1 = SessionCoordinator(storage);

        await coordinator1.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );
        await coordinator1.clearSession();

        expect(coordinator1.currentSessionId, isNull);
        expect(secureStorage.rawMap['session_invalidated_v1'], equals('true'));

        // New login B
        final sessionB = await coordinator1.startSession(
          accessToken: 'access-B',
          refreshToken: 'refresh-B',
        );
        expect(sessionB.accessToken, equals('access-B'));
        expect(
          secureStorage.rawMap['session_invalidated_v1'],
          isNull,
        ); // Marker cleared on successful new login!

        // Cold restart
        final coordinator2 = SessionCoordinator(storage);
        final restored = await coordinator2.restoreSession();

        expect(restored, isNotNull);
        expect(restored!.accessToken, equals('access-B'));
        expect(restored.refreshToken, equals('refresh-B'));
      },
    );

    test(
      'D7 — Failed replacement login prevents restoring old or partially written credentials',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator1 = SessionCoordinator(storage);

        await coordinator1.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );
        await coordinator1.clearSession();
        expect(secureStorage.rawMap['session_invalidated_v1'], equals('true'));

        // Replacement login B allows access-token write to succeed, but forces refresh-token write to fail
        secureStorage.failRefreshWrite = true;
        secureStorage.failAccessDelete =
            true; // Rollback delete fails so partial access_token stays in storage

        try {
          await coordinator1.startSession(
            accessToken: 'access-B',
            refreshToken: 'refresh-B',
          );
        } catch (e) {
          expect(e, isA<FormatException>());
        }

        expect(coordinator1.currentSessionId, isNull);

        // Cold restart
        final coordinator2 = SessionCoordinator(storage);
        final restored = await coordinator2.restoreSession();

        // Neither A nor partially written B is restored!
        expect(restored, isNull);
        expect(coordinator2.currentSessionId, isNull);
      },
    );

    test(
      'D8 — Reentrant login and persistence ordering prevents A completion from deleting B credentials',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage);

        await coordinator.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );

        bool reentered = false;
        Future<UserSession>? sessionBFuture;

        void listener() {
          if (!reentered && coordinator.currentSessionId == null) {
            reentered = true;
            sessionBFuture = coordinator.startSession(
              accessToken: 'access-B',
              refreshToken: 'refresh-B',
            );
          }
        }

        coordinator.addListener(listener);
        await coordinator.clearSession();
        coordinator.removeListener(listener);

        final sessionB = await sessionBFuture!;
        expect(sessionB.accessToken, equals('access-B'));

        // Cold restart
        final coordinator2 = SessionCoordinator(storage);
        final restored = await coordinator2.restoreSession();

        expect(restored, isNotNull);
        expect(restored!.accessToken, equals('access-B'));
        expect(restored.refreshToken, equals('refresh-B'));
      },
    );

    test(
      'D9 — Total invalidation storage failure reports failure and clears memory',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage);

        final sessionA = await coordinator.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );

        expect(coordinator.currentSessionId, equals(sessionA.sessionId));

        secureStorage.failMarkerWrite = true;
        secureStorage.failAccessDelete = true;
        secureStorage.failRefreshDelete = true;

        final failureFuture = coordinator.handleRefreshFailure(
          sessionA.sessionId,
        );

        expect(coordinator.currentSessionId, isNull);
        expect(coordinator.currentSession, isNull);

        final result = await failureFuture;

        expect(result, isFalse);

        expect(secureStorage.rawMap['session_invalidated_v1'], isNull);

        expect(secureStorage.rawMap['access_token'], equals('access-A'));

        expect(secureStorage.rawMap['refresh_token'], equals('refresh-A'));
      },
    );

    test(
      'Login must not write credentials when durable invalidation fails',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage);

        secureStorage.failMarkerWrite = true;

        await expectLater(
          coordinator.startSession(
            accessToken: 'access-B',
            refreshToken: 'refresh-B',
          ),
          throwsA(isA<FormatException>()),
        );

        expect(coordinator.currentSession, isNull);

        expect(secureStorage.rawMap['access_token'], isNull);

        expect(secureStorage.rawMap['refresh_token'], isNull);
      },
    );

    test(
      'Credential deletion continues when invalidation marker write fails',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage);

        final session = await coordinator.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );

        // Only the marker write fails.
        secureStorage.failMarkerWrite = true;

        final result = await coordinator.handleRefreshFailure(
          session.sessionId,
        );

        expect(result, isFalse);
        expect(coordinator.currentSession, isNull);
        expect(coordinator.currentSessionId, isNull);

        // Both credential deletions must still succeed.
        expect(secureStorage.rawMap['access_token'], isNull);
        expect(secureStorage.rawMap['refresh_token'], isNull);

        // Simulate cold restart.
        final restartedCoordinator = SessionCoordinator(
          SecureCredentialStorage(secureStorage),
        );

        final restored = await restartedCoordinator.restoreSession();

        expect(restored, isNull);
        expect(restartedCoordinator.currentSessionId, isNull);
      },
    );

    test('D10 — Superseded login cannot publish durable validity', () async {
      final secureStorage = _FakeDurableSecureStorage();
      final storage = SecureCredentialStorage(secureStorage);
      final coordinator = SessionCoordinator(storage);

      // Block write queue for login A
      secureStorage.writeBarrier = Completer<void>();
      final loginAFuture = coordinator.startSession(
        accessToken: 'access-A',
        refreshToken: 'refresh-A',
      );

      // Supersede with login B while login A is blocked
      final loginBFuture = coordinator.startSession(
        accessToken: 'access-B',
        refreshToken: 'refresh-B',
      );

      // Release barrier so A completes its storage write
      secureStorage.writeBarrier!.complete();

      try {
        await loginAFuture;
      } catch (e) {
        expect(e, isA<StateError>());
      }

      final sessionB = await loginBFuture;
      expect(sessionB.accessToken, equals('access-B'));

      // Cold restart
      final coordinator2 = SessionCoordinator(storage);
      final restored = await coordinator2.restoreSession();

      expect(restored, isNotNull);
      expect(restored!.accessToken, equals('access-B'));
    });
  });

  group('SO.7B.1A.3-R Additional Focused Storage & Ownership Tests', () {
    test(
      'Marker read failure with legacy credentials present fails closed',
      () async {
        final prefs = _FailingSharedPreferences({
          'access_token': 'legacy-access-add1',
          'refresh_token': 'legacy-refresh-add1',
        });

        final secureStorage = _FakeDurableSecureStorage();
        secureStorage.failMarkerRead = true; // Marker read throws exception

        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage, prefs);
        final restored = await coordinator.restoreSession();

        expect(restored, isNull);
        expect(coordinator.currentSessionId, isNull);
      },
    );

    test(
      'Access-token read failure with legacy credentials present fails closed',
      () async {
        final prefs = _FailingSharedPreferences({
          'access_token': 'legacy-access-add2',
          'refresh_token': 'legacy-refresh-add2',
        });

        final secureStorage = _FakeDurableSecureStorage();
        secureStorage.failAccessRead =
            true; // Access token read throws exception

        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage, prefs);
        final restored = await coordinator.restoreSession();

        expect(restored, isNull);
        expect(coordinator.currentSessionId, isNull);
      },
    );

    test(
      'Failed direct account replacement without preceding successful logout fails closed',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage);

        await coordinator.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );

        secureStorage.failWriteCredentials = true;
        try {
          await coordinator.startSession(
            accessToken: 'access-B',
            refreshToken: 'refresh-B',
          );
        } catch (_) {}

        expect(coordinator.currentSessionId, isNull);

        final coordinator2 = SessionCoordinator(storage);
        final restored = await coordinator2.restoreSession();
        expect(restored, isNull);
      },
    );

    test(
      'Successful token refresh preserves session identity and correct persistent credentials',
      () async {
        final secureStorage = _FakeDurableSecureStorage();
        final storage = SecureCredentialStorage(secureStorage);
        final coordinator = SessionCoordinator(storage);

        final sessionA = await coordinator.startSession(
          accessToken: 'access-A',
          refreshToken: 'refresh-A',
        );
        final originalId = sessionA.sessionId;

        final refreshedSession = await coordinator.commitRefreshedTokens(
          owningSessionId: originalId,
          newAccessToken: 'access-A-refreshed',
        );

        expect(refreshedSession, isNotNull);
        expect(refreshedSession!.sessionId, equals(originalId));
        expect(refreshedSession.accessToken, equals('access-A-refreshed'));

        final coordinator2 = SessionCoordinator(storage);
        final restored = await coordinator2.restoreSession();

        expect(restored, isNotNull);
        expect(restored!.accessToken, equals('access-A-refreshed'));
      },
    );
  });
}
