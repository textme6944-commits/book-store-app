import 'package:flutter/material.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../services/purchase_service.dart';
import '../services/reading_service.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class ReadingScreen extends StatefulWidget {
  final VoidCallback? onGoToStore;
  final VoidCallback? onGoToLibrary;

  const ReadingScreen({
    super.key,
    this.onGoToStore,
    this.onGoToLibrary,
  });

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  final _bookService = BookService();
  final _purchase = PurchaseService();
  final _reading = ReadingService();

  List<Book> _allBooks = [];
  List<Book> _purchasedBooks = [];
  List<ReadingProgress> _recent = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final all = await _bookService.fetchBooks();
      final purchasedIds = await _purchase.getPurchasedIds();
      final recent = await _reading.getRecentProgress(limit: 10);
      if (!mounted) return;
      setState(() {
        _allBooks = all;
        _purchasedBooks = all.where((b) => purchasedIds.contains(b.id)).toList();
        _recent = recent.where((p) => all.any((b) => b.id == p.bookId)).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Book? _bookById(String id) {
    try {
      return _allBooks.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> _openBook(Book book, {bool resume = false}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookDetailScreen(book: book, autoResume: resume),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('مطالعه'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_recent.isNotEmpty) ...[
                    const Text(
                      'ادامه مطالعه',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._recent.map((p) {
                      final book = _bookById(p.bookId);
                      if (book == null) return const SizedBox.shrink();
                      return _progressCard(p, book, scheme);
                    }),
                    const SizedBox(height: 24),
                  ],
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'کتاب‌های خریداری‌شده',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (widget.onGoToLibrary != null)
                        TextButton(
                          onPressed: widget.onGoToLibrary,
                          child: const Text(
                            'کتابخانه',
                            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_purchasedBooks.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.auto_stories_outlined,
                            size: 64,
                            color: Color(0xFF6C5CE7),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'هنوز کتابی نخریده‌اید',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'کتاب‌های خریداری‌شده شما در این بخش برای مطالعه و ادامه نمایش داده می‌شوند.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              color: Colors.grey,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (widget.onGoToStore != null)
                            ElevatedButton(
                              onPressed: widget.onGoToStore,
                              child: const Text('رفتن به فروشگاه'),
                            ),
                        ],
                      ),
                    )
                  else
                    ..._purchasedBooks.map((b) => _purchasedCard(b, scheme)),
                ],
              ),
            ),
    );
  }

  Widget _progressCard(ReadingProgress p, Book book, ColorScheme scheme) {
    final pct = (p.percentage * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            height: 100,
            child: BookCover(book: book, borderRadius: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: p.percentage,
                    minHeight: 6,
                    backgroundColor: scheme.onSurface.withOpacity(0.1),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF6C5CE7)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'صفحه ${p.currentPage} از ${p.totalPages} — $pct٪',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    color: scheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () => _openBook(book, resume: true),
                  child: Text(
                    'ادامه از صفحه ${p.currentPage}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _purchasedCard(Book book, ColorScheme scheme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            height: 100,
            child: BookCover(book: book, borderRadius: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  book.author ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    color: scheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () => _openBook(book),
                  child: const Text(
                    'مطالعه',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
