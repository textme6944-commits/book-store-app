import 'package:shared_preferences/shared_preferences.dart';

class PurchaseService {
  static const _key = 'purchased_books';

  Future<Set<String>> getPurchasedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list.toSet();
  }

  Future<bool> isPurchased(String bookId) async {
    final ids = await getPurchasedIds();
    return ids.contains(bookId);
  }

  Future<void> markPurchased(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    if (!list.contains(bookId)) {
      list.add(bookId);
      await prefs.setStringList(_key, list);
    }
  }
}
