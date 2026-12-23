import 'package:flutter/material.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../services/iap_service.dart';
import '../services/purchase_service.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  final VoidCallback? onGoToStore;

  const LibraryScreen({super.key, this.onGoToStore});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _bookService = BookService();
  final _purchaseService = PurchaseService();
  final _iapService = IapService();

  List<Book> _purchasedBooks = [];
  Map<String, Map<String, String>> _meta = {};
  bool _loading = true;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final all = await _bookService.fetchBooks();
      final ids = await _purchaseService.getPurchasedIds();
      final meta = await _purchaseService.getPurchasedMeta();
      if (!mounted) return;
      setState(() {
        _purchasedBooks = all.where((b) => ids.contains(b.id)).toList();
        _meta = meta;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _restoreFromStore() async {
    setState(() => _restoring = true);
    final store = await _iapService.detectStore();
    if (store == 'none') {
      if (!mounted) return;
      setState(() => _restoring = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بازار یا مایکت روی گوشی نصب نیست')),
      );
      return;
    }

    final products = await _iapService.restorePurchases(store);
    for (final id in products) {
      await _purchaseService.markPurchased(id, method: store);
    }

    if (!mounted) return;
    setState(() => _restoring = false);
    await _load();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content
