import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PurchaseService {
  static const _keyPurchased = 'purchased_books';
  static const _keyMeta = 'purchased_meta';
  static const _keyDemoMode = 'demo_mode';

  Future<Set<String>> getPurchasedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyPurchased) ?? [];
    return list.toSet();
  }

  Future<bool> isPurchased(String bookId) async {
    final ids = await getPurchasedIds();
    return ids.contains(bookId);
  }

  Future<Map<String, Map<String, String>>> getPurchasedMeta() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyMeta);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(
          k,
          Map<String, String>.from(v as Map),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> markPurchased(
    String bookId, {
    String method = 'demo',
    String orderId = '',
    String purchaseToken = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyPurchased) ?? [];
    if (!list.contains(bookId)) {
      list.add(bookId);
      await prefs.setStringList(_keyPurchased, list);
    }

    final meta = await getPurchasedMeta();
    meta[bookId] = {
      'date': DateTime.now().toIso8601String(),
      'method': method,
      'orderId': orderId,
      'token': purchaseToken,
    };
    await prefs.setString(_keyMeta, jsonEncode(meta));
  }

  Future<bool> isDemoMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDemoMode) ?? true;
  }

  Future<void> setDemoMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDemoMode, value);
  }

  Future<void> clearDemoPurchases() async {
    final prefs = await SharedPreferences.getInstance();
    final meta = await getPurchasedMeta();
    final list = prefs.getStringList(_keyPurchased) ?? [];

    final remaining = <String>[];
    for (final id in list) {
      final method = meta[id]?['method'] ?? 'demo';
      if (method != 'demo') {
        remaining.add(id);
      }
    }
    await prefs.setStringList(_keyPurchased, remaining);

    meta.removeWhere((_, v) => v['method'] == 'demo');
    await prefs.setString(_keyMeta, jsonEncode(meta));
  }
}
