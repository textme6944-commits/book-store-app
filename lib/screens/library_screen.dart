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
        content: Text(
          products.isEmpty
              ? 'خرید جدیدی برای بازیابی پیدا نشد'
              : '${products.length} خرید از فروشگاه بازیابی شد ✅',
        ),
      ),
    );
  }

  String _formatPrice(int p) => p.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('کتابخانه من'),
        actions: [
          IconButton(
            tooltip: 'بازیابی خریدها از فروشگاه',
            onPressed: _restoring ? null : _restoreFromStore,
            icon: _restoring
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.restore_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _purchasedBooks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_stories_outlined,
                          size: 84,
                          color: Color(0xFF6C5CE7),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'هنوز کتابی نخریده‌اید',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'کتاب‌های خریداری‌شده شما در این بخش نگهداری می‌شوند و در هر زمان قابل مطالعه و ذخیره هستند.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            color: Color(0xFF7A7A90),
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: widget.onGoToStore,
                          child: const Text('رفتن به فروشگاه'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _purchasedBooks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final book = _purchasedBooks[i];
                    final method = _meta[book.id]?['method'] ?? 'خرید';
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookDetailScreen(book: book),
                            ),
                          );
                          _load();
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 74,
                                height: 106,
                                child: BookCover(book: book, borderRadius: 12),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      book.title,
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      book.author ?? '',
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 12,
                                        color: Color(0xFF7A7A90),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        method == 'demo'
                                            ? 'خرید آزمایشی'
                                            : 'خریداری شده (${method == 'bazaar' ? 'بازار' : method == 'myket' ? 'مایکت' : method})',
                                        style: const TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 11,
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'مطالعه و ذخیره PDF ←',
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 12,
                                        color: Color(0xFF6C5CE7),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
