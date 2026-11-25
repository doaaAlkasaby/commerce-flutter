import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SpecialOrderDraftItem {
  final String name;
  final int quantity;
  final String? specifications;
  final String? productId;
  final String? variantId;

  const SpecialOrderDraftItem({
    required this.name,
    required this.quantity,
    this.specifications,
    this.productId,
    this.variantId,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        if (specifications != null) 'specifications': specifications,
        if (productId != null) 'productId': productId,
        if (variantId != null) 'variantId': variantId,
      };

  factory SpecialOrderDraftItem.fromJson(Map<String, dynamic> json) {
    return SpecialOrderDraftItem(
      name: json['name']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      specifications: json['specifications']?.toString(),
      productId: json['productId']?.toString(),
      variantId: json['variantId']?.toString(),
    );
  }
}

class SpecialOrderDraft {
  final String? contactPhone;
  final String? notes;
  final List<SpecialOrderDraftItem> items;
  final DateTime savedAt;

  const SpecialOrderDraft({
    this.contactPhone,
    this.notes,
    required this.items,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
        if (contactPhone != null) 'contactPhone': contactPhone,
        if (notes != null) 'notes': notes,
        'items': items.map((i) => i.toJson()).toList(),
        'savedAt': savedAt.toIso8601String(),
      };

  factory SpecialOrderDraft.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? [];
    return SpecialOrderDraft(
      contactPhone: json['contactPhone']?.toString(),
      notes: json['notes']?.toString(),
      items: rawItems
          .map((i) => SpecialOrderDraftItem.fromJson(i as Map<String, dynamic>))
          .toList(),
      savedAt: DateTime.tryParse(json['savedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class SpecialOrdersDraftStorage {
  final FlutterSecureStorage _secureStorage;
  final SharedPreferences? _legacyPrefs;

  SpecialOrdersDraftStorage([
    FlutterSecureStorage? secureStorage,
    SharedPreferences? legacyPrefs,
  ])  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            ),
        _legacyPrefs = legacyPrefs;

  static String _secureKey(String tenantSlug, String userId) =>
      'special_order_draft_v1_${tenantSlug}_$userId';

  static String _legacyKey(String tenantSlug, String userId) =>
      'special_order_draft_${tenantSlug}_$userId';

  Future<void> saveDraft({
    required String tenantSlug,
    required String userId,
    required SpecialOrderDraft draft,
  }) async {
    try {
      final key = _secureKey(tenantSlug, userId);
      await _secureStorage.write(key: key, value: jsonEncode(draft.toJson()));
      await _cleanupLegacyKey(tenantSlug, userId);
    } catch (_) {}
  }

  Future<SpecialOrderDraft?> getDraft({
    required String tenantSlug,
    required String userId,
  }) async {
    try {
      final secureKey = _secureKey(tenantSlug, userId);
      final raw = await _secureStorage.read(key: secureKey);

      if (raw != null && raw.isNotEmpty) {
        return SpecialOrderDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }

      // Check and migrate legacy SharedPreferences entry if present for this tenant & user
      if (_legacyPrefs != null) {
        final legacyKey = _legacyKey(tenantSlug, userId);
        final legacyRaw = _legacyPrefs.getString(legacyKey);
        if (legacyRaw != null && legacyRaw.isNotEmpty) {
          try {
            final draft = SpecialOrderDraft.fromJson(jsonDecode(legacyRaw) as Map<String, dynamic>);
            await _secureStorage.write(key: secureKey, value: jsonEncode(draft.toJson()));
            await _legacyPrefs.remove(legacyKey);
            return draft;
          } catch (_) {
            await _legacyPrefs.remove(legacyKey);
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearDraft({
    required String tenantSlug,
    required String userId,
  }) async {
    try {
      final secureKey = _secureKey(tenantSlug, userId);
      await _secureStorage.delete(key: secureKey);
      await _cleanupLegacyKey(tenantSlug, userId);
    } catch (_) {}
  }

  Future<void> _cleanupLegacyKey(String tenantSlug, String userId) async {
    if (_legacyPrefs == null) return;
    try {
      final legacyKey = _legacyKey(tenantSlug, userId);
      await _legacyPrefs.remove(legacyKey);

      // Clean up any remaining legacy special_order_draft_* entries without reading contents
      final keys = _legacyPrefs.getKeys().where((k) => k.startsWith('special_order_draft_')).toList();
      for (final k in keys) {
        await _legacyPrefs.remove(k);
      }
    } catch (_) {}
  }
}
