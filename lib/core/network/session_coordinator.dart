import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class CredentialStorage {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<bool> writeCredentials(String accessToken, String? refreshToken);
  Future<bool> clearCredentials();
  Future<void> migrateLegacyCredentials(SharedPreferences prefs);
}

class SecureCredentialStorage implements CredentialStorage {
  final FlutterSecureStorage _secureStorage;

  SecureCredentialStorage([FlutterSecureStorage? secureStorage])
    : _secureStorage =
          secureStorage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          );

  @override
  Future<String?> readAccessToken() async {
    final invalidated = await _secureStorage.read(
      key: 'session_invalidated_v1',
    );
    if (invalidated == 'true') {
      return null;
    }
    return await _secureStorage.read(key: 'access_token');
  }

  @override
  Future<String?> readRefreshToken() async {
    final invalidated = await _secureStorage.read(
      key: 'session_invalidated_v1',
    );
    if (invalidated == 'true') {
      return null;
    }
    return await _secureStorage.read(key: 'refresh_token');
  }

  @override
  Future<bool> writeCredentials(
    String accessToken,
    String? refreshToken,
  ) async {
    try {
      await _secureStorage.write(key: 'session_invalidated_v1', value: 'true');
    } catch (_) {
      return false;
    }

    try {
      await _secureStorage.write(key: 'access_token', value: accessToken);
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _secureStorage.write(key: 'refresh_token', value: refreshToken);
      } else {
        await _secureStorage.delete(key: 'refresh_token');
      }
      try {
        await _secureStorage.delete(key: 'session_invalidated_v1');
      } catch (_) {}
      return true;
    } catch (_) {
      try {
        await _secureStorage.delete(key: 'access_token');
      } catch (_) {}
      try {
        await _secureStorage.delete(key: 'refresh_token');
      } catch (_) {}
      return false;
    }
  }

  @override
  Future<bool> clearCredentials() async {
    bool markerOk = false;
    bool accessOk = false;
    bool refreshOk = false;

    try {
      await _secureStorage.write(key: 'session_invalidated_v1', value: 'true');
      markerOk = true;
    } catch (_) {
      markerOk = false;
    }

    try {
      await _secureStorage.delete(key: 'access_token');
      accessOk = true;
    } catch (_) {
      accessOk = false;
    }

    try {
      await _secureStorage.delete(key: 'refresh_token');
      refreshOk = true;
    } catch (_) {
      refreshOk = false;
    }

    return markerOk && accessOk && refreshOk;
  }

  Future<bool> clearInvalidatedMarker() async {
    try {
      await _secureStorage.delete(key: 'session_invalidated_v1');
    } catch (_) {}
    return true;
  }

  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {
    final legacyAccess = prefs.getString('access_token');
    final legacyRefresh = prefs.getString('refresh_token');

    if (legacyAccess != null && legacyAccess.isNotEmpty) {
      final String? invalidated;
      try {
        invalidated = await _secureStorage.read(key: 'session_invalidated_v1');
      } catch (_) {
        return;
      }

      if (invalidated == 'true') {
        bool r1 = false;
        bool r2 = false;
        try {
          r1 = await prefs.remove('access_token');
        } catch (_) {}
        try {
          r2 = await prefs.remove('refresh_token');
        } catch (_) {}
        if (!r1 ||
            !r2 ||
            prefs.containsKey('access_token') ||
            prefs.containsKey('refresh_token')) {
          try {
            await prefs.remove('access_token');
            await prefs.remove('refresh_token');
          } catch (_) {}
        }
        return;
      }

      final String? currentAccess;
      try {
        currentAccess = await readAccessToken();
      } catch (_) {
        return;
      }

      if (currentAccess == null || currentAccess.isEmpty) {
        final ok = await writeCredentials(legacyAccess, legacyRefresh);
        if (!ok) {
          throw const FormatException(
            'Failed to migrate legacy credentials to secure storage',
          );
        }
      }
    }

    bool remAccess = false;
    bool remRefresh = false;
    try {
      remAccess = await prefs.remove('access_token');
    } catch (_) {}
    try {
      remRefresh = await prefs.remove('refresh_token');
    } catch (_) {}

    if (!remAccess ||
        !remRefresh ||
        prefs.containsKey('access_token') ||
        prefs.containsKey('refresh_token')) {
      try {
        await prefs.remove('access_token');
        await prefs.remove('refresh_token');
      } catch (_) {}
    }
  }
}

class SharedPreferencesCredentialStorage implements CredentialStorage {
  final SharedPreferences _prefs;

  SharedPreferencesCredentialStorage(this._prefs);

  @override
  Future<String?> readAccessToken() async {
    if (_prefs.getBool('session_invalidated_v1') == true) {
      return null;
    }
    return _prefs.getString('access_token');
  }

  @override
  Future<String?> readRefreshToken() async {
    if (_prefs.getBool('session_invalidated_v1') == true) {
      return null;
    }
    return _prefs.getString('refresh_token');
  }

  @override
  Future<bool> writeCredentials(
    String accessToken,
    String? refreshToken,
  ) async {
    final markerOk = await _prefs.setBool('session_invalidated_v1', true);
    if (!markerOk) return false;

    final accessOk = await _prefs.setString('access_token', accessToken);
    if (!accessOk) return false;

    if (refreshToken != null && refreshToken.isNotEmpty) {
      final refreshOk = await _prefs.setString('refresh_token', refreshToken);
      if (!refreshOk) {
        await _prefs.remove('access_token');
        return false;
      }
    }
    await _prefs.remove('session_invalidated_v1');
    return true;
  }

  @override
  Future<bool> clearCredentials() async {
    final markerOk = await _prefs.setBool('session_invalidated_v1', true);
    final accessOk = await _prefs.remove('access_token');
    final refreshOk = await _prefs.remove('refresh_token');

    final accessExists = _prefs.containsKey('access_token');
    final refreshExists = _prefs.containsKey('refresh_token');

    return markerOk && accessOk && refreshOk && !accessExists && !refreshExists;
  }

  Future<bool> clearInvalidatedMarker() async {
    try {
      await _prefs.remove('session_invalidated_v1');
    } catch (_) {}
    return true;
  }

  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {}
}

class UserSession {
  final String sessionId;
  final String accessToken;
  final String? refreshToken;

  const UserSession({
    required this.sessionId,
    required this.accessToken,
    this.refreshToken,
  });
}

class SessionCoordinator extends ChangeNotifier {
  static int _globalCounter = 0;
  final CredentialStorage _storage;
  final SharedPreferences? _legacyPrefs;
  UserSession? _currentSession;
  int _operationRevision = 0;
  Future<void> _lock = Future.value();
  Future<String?>? inFlightRefreshFuture;

  SessionCoordinator(this._storage, [this._legacyPrefs]) {
    restoreSession().catchError((_) => null);
  }

  static String _generateSessionId() {
    _globalCounter++;
    return 'session_$_globalCounter';
  }

  CredentialStorage get storage => _storage;
  UserSession? get currentSession => _currentSession;
  String? get activeAccessToken => _currentSession?.accessToken;
  String? get currentSessionId => _currentSession?.sessionId;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _lock = _lock
        .then((_) async {
          try {
            final result = await action();
            completer.complete(result);
          } catch (e, st) {
            completer.completeError(e, st);
          }
        })
        .catchError((_) {});
    return completer.future;
  }

  Future<UserSession?> restoreSession() async {
    final currentRev = _operationRevision;
    return _enqueue(() async {
      if (_operationRevision != currentRev || _currentSession != null) {
        return _currentSession;
      }

      if (_legacyPrefs != null) {
        await _storage.migrateLegacyCredentials(_legacyPrefs);
      }

      try {
        final token = await _storage.readAccessToken();
        if (_operationRevision != currentRev || _currentSession != null) {
          return _currentSession;
        }

        if (token != null && token.isNotEmpty) {
          final refreshToken = await _storage.readRefreshToken();
          if (_operationRevision != currentRev || _currentSession != null) {
            return _currentSession;
          }

          _currentSession = UserSession(
            sessionId: _generateSessionId(),
            accessToken: token,
            refreshToken: refreshToken,
          );
          notifyListeners();
        }
      } catch (_) {
        return null;
      }
      return _currentSession;
    });
  }

  Future<bool> _clearInvalidatedMarker(CredentialStorage storage) async {
    if (storage is SecureCredentialStorage) {
      return await storage.clearInvalidatedMarker();
    } else if (storage is SharedPreferencesCredentialStorage) {
      return await storage.clearInvalidatedMarker();
    }
    return true;
  }

  Future<UserSession> startSession({
    required String accessToken,
    String? refreshToken,
  }) async {
    _operationRevision++;
    final currentRev = _operationRevision;
    final pendingSessionId = _generateSessionId();
    inFlightRefreshFuture = null;

    // 1. Invalidate previous session immediately in memory
    _currentSession = null;

    // 2. Register persistence operation in lock queue BEFORE notifying listeners
    final persistenceFuture = _enqueue(() async {
      if (_operationRevision != currentRev) {
        throw StateError(
          'Login operation was superseded by a newer session operation',
        );
      }

      final ok = await _storage.writeCredentials(accessToken, refreshToken);
      if (!ok) {
        throw const FormatException(
          'Failed to persist login credentials to storage',
        );
      }

      if (_operationRevision != currentRev) {
        await _storage.clearCredentials();
        throw StateError(
          'Login operation was superseded by a newer session operation',
        );
      }

      final markerCleared = await _clearInvalidatedMarker(_storage);
      if (!markerCleared) {
        await _storage.clearCredentials();
        throw const FormatException(
          'Failed to clear invalidation marker in storage',
        );
      }

      if (_operationRevision != currentRev) {
        await _storage.clearCredentials();
        throw StateError(
          'Login operation was superseded by a newer session operation',
        );
      }

      final newSession = UserSession(
        sessionId: pendingSessionId,
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      _currentSession = newSession;
      notifyListeners();
      return newSession;
    });

    // 3. Notify listeners of memory invalidation fail-closed
    notifyListeners();

    return persistenceFuture;
  }

  Future<UserSession?> updateToken(String newAccessToken) async {
    if (_currentSession != null) {
      final activeSessionId = _currentSession!.sessionId;
      return commitRefreshedTokens(
        owningSessionId: activeSessionId,
        newAccessToken: newAccessToken,
      );
    } else {
      return startSession(accessToken: newAccessToken);
    }
  }

  Future<void> clearSession() async {
    _operationRevision++;
    final currentRev = _operationRevision;
    _currentSession = null;
    inFlightRefreshFuture = null;

    final clearFuture = _enqueue(() async {
      final ok = await _storage.clearCredentials();
      if (_operationRevision != currentRev) return;
      if (!ok) {
        throw const FormatException('Failed to clear credentials from storage');
      }
    });

    notifyListeners();
    await clearFuture;
  }

  Future<UserSession?> commitRefreshedTokens({
    required String owningSessionId,
    required String newAccessToken,
    String? newRefreshToken,
  }) async {
    return _enqueue(() async {
      if (_currentSession == null ||
          _currentSession!.sessionId != owningSessionId) {
        return null;
      }

      final effectiveRefreshToken =
          newRefreshToken ?? _currentSession!.refreshToken;
      final ok = await _storage.writeCredentials(
        newAccessToken,
        effectiveRefreshToken,
      );
      if (!ok) {
        throw const FormatException('Failed to persist refreshed credentials');
      }

      if (_currentSession == null ||
          _currentSession!.sessionId != owningSessionId) {
        await _storage.clearCredentials();
        return null;
      }

      final markerCleared = await _clearInvalidatedMarker(_storage);
      if (!markerCleared) {
        await _storage.clearCredentials();
        return null;
      }

      if (_currentSession == null ||
          _currentSession!.sessionId != owningSessionId) {
        await _storage.clearCredentials();
        return null;
      }

      _currentSession = UserSession(
        sessionId: owningSessionId,
        accessToken: newAccessToken,
        refreshToken: effectiveRefreshToken,
      );
      notifyListeners();

      return _currentSession;
    });
  }

  Future<bool> handleRefreshFailure(String failedSessionId) async {
    if (_currentSession == null ||
        _currentSession!.sessionId != failedSessionId) {
      return false;
    }

    _operationRevision++;
    final startRev = _operationRevision;
    _currentSession = null;
    inFlightRefreshFuture = null;

    final cleanupFuture = _enqueue(() async {
      bool cleanupSuccess = false;
      try {
        cleanupSuccess = await _storage.clearCredentials();
      } catch (_) {
        cleanupSuccess = false;
      }

      if (_operationRevision != startRev) {
        return false;
      }
      return cleanupSuccess;
    });

    notifyListeners();
    return cleanupFuture;
  }
}
