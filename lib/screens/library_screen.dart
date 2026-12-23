import 'package:flutter/material.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../services/favorites_service.dart';
import '../services/iap_service.dart';
import '../services/purchase_service.dart';
import '../services/reading_service.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  final VoidCallback? onGoToStore;
  const LibraryScreen({super.key, this.onGoToStore});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  final _bookService = BookService();
  final _purchase = PurchaseService();
  final _favorites = FavoritesService();
  final _reading = ReadingService();
  final _iap = IapService();

  late TabController _tab;
  List<Book> _all = [];
  List<Book> _purchasedBooks = [];
  List<Book> _favoriteBooks = [];
  List<Book> _downloadedBooks = [];
  bool _loading = true;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final all = await _bookService.fetchBooks();
      final purchased = await _purchase.getPurchasedIds();
      final favorites = await _favorites.getIds();
      final downloaded = await _reading.getDownloadedIds();
      if (!mounted) return;
      setState(() {
        _all = all;
        _purchasedBooks = all.where((b) => purchased.contains(b.id)).toList();
        _favoriteBooks = all.where((b) => favorites.contains(b.id)).toList();
        _downloadedBooks = all.where((b) => downloaded.contains(b.id)).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _restoreFromStore() async {
    setState(() => _restoring = true);
    final store = await _iap.detectStore();
    if (store == 'none') {
      if (!mounted) return;
      setState(() => _restoring = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بازار یا مایکت روی گوشی نصب نیست')),
      );
      return;
    }
    final products = await _iap.restorePurchases(store);
    for (final id in products) {
      await _purchase.markPurchased(id, method: store);
    }
    if (!mounted) return;
    setState(() => _restoring = false);
    await _load();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          products.isEmpty
              ? 'خرید جدیدی پیدا نشد'
              : '${products.length} خرید بازیابی شد ✅',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('کتابخانه من'),
        actions: [
          IconButton(
            tooltip: 'بازیابی خریدها',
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
        bottom: TabBar(
          controller: _tab,
          labelColor: const Color(0xFF6C5CE7),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF6C5CE7),
          labelStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          unselectedLabelStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
          ),
          tabs: [
            Tab(text: 'خریداری (${_purchasedBooks.length})'),
            Tab(text: 'علاقه‌مندی (${_favoriteBooks.length})'),
            Tab(text: 'دانلودها (${_downloadedBooks.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: [
                _buildList(
                  books: _purchasedBooks,
                  emptyIcon: Icons.auto_stories_outlined,
                  emptyTitle: 'هنوز کتابی نخریده‌اید',
                  emptyDesc:
                      'کتاب‌های خریداری‌شده شما در این بخش نگهداری می‌شوند و در هر زمان قابل مطالعه و ذخیره هستند.',
                  showStoreButton: true,
                ),
                _buildList(
                  books: _favoriteBooks,
                  emptyIcon: Icons.favorite_border_rounded,
                  emptyTitle: 'علاقه‌مندی‌ها خالی است',
                  emptyDesc:
                      'روی آیکون قلب کتاب‌ها در فروشگاه بزنید تا اینجا نگه‌داری شوند.',
                  showStoreButton: true,
                ),
                _buildList(
                  books: _downloadedBooks,
                  emptyIcon: Icons.download_done_rounded,
                  emptyTitle: 'هنوز دانلودی ندارید',
                  emptyDesc:
                      'پس از خرید کتاب و ذخیره PDF در گوشی، در این بخش قابل مشاهده است.',
                  showStoreButton: false,
                ),
              ],
            ),
    );
  }

  Widget _buildList({
    required List<Book> books,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptyDesc,
    required bool showStoreButton,
  }) {
    if (books.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(emptyIcon, size: 84, color: const Color(0xFF6C5CE7)),
              const SizedBox(height: 16),
              Text(
                emptyTitle,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                emptyDesc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: Colors.grey,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              if (showStoreButton)
                ElevatedButton(
                  onPressed: widget.onGoToStore,
                  child: const Text('رفتن به فروشگاه'),
                ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: books.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _rowCard(books[i]),
      ),
    );
  }

  Widget _rowCard(Book book) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)),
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
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        color: scheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 14, color: Colors.amber),
                        Text(
                          ' ${book.rating}',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            color: scheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'مطالعه ←',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            color: Color(0xFF6C5CE7),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
