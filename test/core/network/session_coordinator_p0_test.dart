import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/core/network/session_coordinator.dart';

class _P0TestStorage implements CredentialStorage {
  String? access;
  String? refresh;
  bool clearResult;
  bool shouldThrowOnClear;
  Completer<bool>? writeCompleter;

  int clearCount = 0;

  _P0TestStorage({
    this.clearResult = true,
    this.shouldThrowOnClear = false,
  });

  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<bool> writeCredentials(String a, String? r) async {
    if (writeCompleter != null) {
      await writeCompleter!.future;
    }
    access = a;
    refresh = r;
    return true;
  }

  @override
  Future<bool> clearCredentials() async {
    clearCount++;
    if (shouldThrowOnClear) {
      throw Exception('Storage hardware error');
    }
    if (clearResult) {
      access = null;
      refresh = null;
    }
    return clearResult;
  }

  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {}
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('SO.7B.1A.1 Focused P0 Session Ownership Tests', () {
    test('1. Obsolete session A failure after session B becomes active', () async {
      final storage = _P0TestStorage();
      final coordinator = SessionCoordinator(storage);

      final sessionA = await coordinator.startSession(accessToken: 'token-A', refreshToken: 'refresh-A');
      final sessionAId = sessionA.sessionId;

      final sessionB = await coordinator.startSession(accessToken: 'token-B', refreshToken: 'refresh-B');
      final sessionBId = sessionB.sessionId;

      expect(coordinator.currentSessionId, equals(sessionBId));
      storage.clearCount = 0;

      // Obsolete session A refresh failure arrives
      final result = await coordinator.handleRefreshFailure(sessionAId);

      expect(result, isFalse);
      expect(coordinator.currentSessionId, equals(sessionBId));
      expect(coordinator.activeAccessToken, equals('token-B'));
      expect(storage.clearCount, equals(0));
    });

    test('2. Obsolete session A failure while session B persistence is pending', () async {
      final storage = _P0TestStorage();
      final coordinator = SessionCoordinator(storage);

      final sessionA = await coordinator.startSession(accessToken: 'token-A', refreshToken: 'refresh-A');
      final sessionAId = sessionA.sessionId;

      // Block write queue for session B
      storage.writeCompleter = Completer<bool>();
      final sessionBFuture = coordinator.startSession(accessToken: 'token-B', refreshToken: 'refresh-B');

      // Call handleRefreshFailure for obsolete session A while session B is pending
      final obsoleteResult = await coordinator.handleRefreshFailure(sessionAId);
      expect(obsoleteResult, isFalse);

      // Release write queue
      storage.writeCompleter!.complete(true);
      final sessionB = await sessionBFuture;

      expect(coordinator.currentSessionId, equals(sessionB.sessionId));
    });

    test('3. Obsolete session A failure while session B has its own refresh in flight', () async {
      final storage = _P0TestStorage();
      final coordinator = SessionCoordinator(storage);

      final sessionA = await coordinator.startSession(accessToken: 'token-A', refreshToken: 'refresh-A');
      final sessionAId = sessionA.sessionId;

      final sessionB = await coordinator.startSession(accessToken: 'token-B', refreshToken: 'refresh-B');

      final sessionBRefreshCompleter = Completer<String?>();
      coordinator.inFlightRefreshFuture = sessionBRefreshCompleter.future;

      final obsoleteResult = await coordinator.handleRefreshFailure(sessionAId);

      expect(obsoleteResult, isFalse);
      expect(coordinator.inFlightRefreshFuture, isNotNull);
      expect(coordinator.currentSessionId, equals(sessionB.sessionId));
    });

    test('4. Active session failure with successful credential cleanup', () async {
      final storage = _P0TestStorage(clearResult: true);
      final coordinator = SessionCoordinator(storage);

      final session = await coordinator.startSession(accessToken: 'token-A', refreshToken: 'refresh-A');
      final activeId = session.sessionId;

      final result = await coordinator.handleRefreshFailure(activeId);

      expect(result, isTrue);
      expect(coordinator.currentSessionId, isNull);
      expect(storage.clearCount, equals(1));
      expect(storage.access, isNull);
    });

    test('5. Active session failure with cleanup returning false', () async {
      final storage = _P0TestStorage(clearResult: false);
      final coordinator = SessionCoordinator(storage);

      final session = await coordinator.startSession(accessToken: 'token-A', refreshToken: 'refresh-A');
      final activeId = session.sessionId;

      final result = await coordinator.handleRefreshFailure(activeId);

      // Returns false (cleanup failed), but in-memory session is cleared fail-closed!
      expect(result, isFalse);
      expect(coordinator.currentSessionId, isNull);
      expect(coordinator.currentSession, isNull);
      expect(storage.clearCount, equals(1));
    });

    test('6. Active session failure with cleanup throwing an exception', () async {
      final storage = _P0TestStorage(shouldThrowOnClear: true);
      final coordinator = SessionCoordinator(storage);

      final session = await coordinator.startSession(accessToken: 'token-A', refreshToken: 'refresh-A');
      final activeId = session.sessionId;

      final result = await coordinator.handleRefreshFailure(activeId);

      // Returns false (exception caught), but in-memory session is cleared fail-closed!
      expect(result, isFalse);
      expect(coordinator.currentSessionId, isNull);
      expect(coordinator.currentSession, isNull);
      expect(storage.clearCount, equals(1));
    });

    test('7. Active session failure while an earlier storage operation is blocked, proving immediate in-memory invalidation', () async {
      final storage = _P0TestStorage();
      final coordinator = SessionCoordinator(storage);

      final session = await coordinator.startSession(accessToken: 'token-A', refreshToken: 'refresh-A');
      final activeId = session.sessionId;

      // Block storage queue with a pending write operation
      storage.writeCompleter = Completer<bool>();
      final uncompletedWriteFuture = coordinator.updateToken('token-A-updated');

      String? invalidatedCheck;
      coordinator.addListener(() {
        if (coordinator.currentSessionId == null) {
          invalidatedCheck = 'invalidated_immediately';
        }
      });

      // Call handleRefreshFailure for active session while write queue is blocked
      final failureFuture = coordinator.handleRefreshFailure(activeId);

      // Verify immediate in-memory invalidation BEFORE queue is unblocked!
      expect(invalidatedCheck, equals('invalidated_immediately'));
      expect(coordinator.currentSessionId, isNull);

      // Release queue
      storage.writeCompleter!.complete(true);
      await uncompletedWriteFuture;
      await failureFuture;
    });
  });
}
