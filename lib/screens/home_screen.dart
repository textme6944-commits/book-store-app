import 'package:flutter/material.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../services/favorites_service.dart';
import '../services/purchase_service.dart';
import '../services/reading_service.dart';
import '../services/settings_service.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onGoToLibrary;
  const HomeScreen({super.key, this.onGoToLibrary});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = BookService();
  final _purchase = PurchaseService();
  final _favorites = FavoritesService();
  final _reading = ReadingService();
  final _settings = SettingsService();

  List<Book> _allBooks = [];
  Set<String> _purchased = {};
  Set<String> _favoriteIds = {};
  List<ReadingProgress> _recent = [];
  String _selectedCategory = 'همه';
  String _searchQuery = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final books = await _service.fetchBooks();
      final purchased = await _purchase.getPurchasedIds();
      final favIds = await _favorites.getIds();
      final recent = await _reading.getRecentProgress(limit: 5);
      if (!mounted) return;
      setState(() {
        _allBooks = books;
        _purchased = purchased;
        _favoriteIds = favIds;
        _recent = recent;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<String> get _categories {
    final set = <String>{'همه'};
    for (final b in _allBooks) {
      if (b.category.isNotEmpty) set.add(b.category);
    }
    return set.toList();
  }

  List<Book> get _filteredBooks {
    return _allBooks.where((b) {
      final matchCat =
          _selectedCategory == 'همه' || b.category == _selectedCategory;
      final q = _searchQuery.trim();
      final matchQ = q.isEmpty ||
          b.title.contains(q) ||
          (b.author ?? '').contains(q) ||
          (b.description ?? '').contains(q);
      return matchCat && matchQ;
    }).toList();
  }

  Book? _bookById(String id) {
    try {
      return _allBooks.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> _onSearchSubmit(String value) async {
    await _settings.addSearchQuery(value);
  }

  Future<void> _toggleFavorite(Book book) async {
    await _favorites.toggle(book.id);
    final ids = await _favorites.getIds();
    if (mounted) setState(() => _favoriteIds = ids);
  }

  String _formatPrice(int p) => p.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _errorView()
                  : CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: _header(scheme)),
                        if (_recent.isNotEmpty)
                          SliverToBoxAdapter(child: _continueReading(scheme)),
                        if (_searchQuery.isEmpty && _selectedCategory == 'همه')
                          SliverToBoxAdapter(child: _featured(scheme)),
                        SliverToBoxAdapter(child: _categoriesBar()),
                        if (_filteredBooks.isEmpty)
                          const SliverFillRemaining(
                            child: Center(
                              child: Text(
                                'کتابی پیدا نشد',
                                style: TextStyle(fontFamily: 'Vazirmatn'),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 0.56,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, i) {
                                  final book = _filteredBooks[i];
                                  return _bookCard(book, scheme);
                                },
                                childCount: _filteredBooks.length,
                              ),
                            ),
                          ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _errorView() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
        const SizedBox(height: 16),
        Text(
          'خطا در بارگذاری: $_error',
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: 'Vazirmatn'),
        ),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
      ],
    );
  }

  Widget _header(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سلام 👋',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'فروشگاه کتاب',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'کتابخانه من',
                onPressed: widget.onGoToLibrary,
                icon: const Icon(Icons.collections_bookmark_outlined),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            onSubmitted: _onSearchSubmit,
            decoration: const InputDecoration(
              hintText: 'جستجوی کتاب، نویسنده یا موضوع...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ],
      ),
    );
  }

  Widget _continueReading(ColorScheme scheme) {
    final items = _recent
        .map((p) {
          final book = _bookById(p.bookId);
          if (book == null) return null;
          return MapEntry(p, book);
        })
        .whereType<MapEntry<ReadingProgress, Book>>()
        .toList();

    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(
            'ادامه مطالعه',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final entry = items[i];
              return _continueCard(entry.key, entry.value, scheme);
            },
          ),
        ),
      ],
    );
  }

  Widget _continueCard(ReadingProgress p, Book book, ColorScheme scheme) {
    final pct = (p.percentage * 100).round();
    return SizedBox(
      width: 260,
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        elevation: 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BookDetailScreen(
                  book: book,
                  autoResume: true,
                ),
              ),
            );
            _load();
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                SizedBox(
                  width: 66,
                  height: 100,
                  child: BookCover(book: book, borderRadius: 10),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: p.percentage,
                          minHeight: 6,
                          backgroundColor:
                              scheme.onSurface.withOpacity(0.1),
                          valueColor: const AlwaysStoppedAnimation(
                              Color(0xFF6C5CE7)),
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _featured(ColorScheme scheme) {
    if (_allBooks.isEmpty) return const SizedBox.shrink();
    final top = _allBooks.reduce((a, b) => a.rating >= b.rating ? a : b);
    final color = Color(int.parse('FF${top.colorHex}', radix: 16));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [color, color.withOpacity(0.7)],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BookDetailScreen(book: top),
                ),
              );
              _load();
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'کتاب ویژه ⭐',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          top.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          top.author ?? '',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${top.rating}',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              top.price == 0
                                  ? 'رایگان'
                                  : '${_formatPrice(top.price)} تومان',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 88,
                    height: 124,
                    child: BookCover(book: top, borderRadius: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoriesBar() {
    return SizedBox(
      height: 60,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final cat = _categories[i];
          final selected = cat == _selectedCategory;
          return ChoiceChip(
            label: Text(
              cat,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : null,
              ),
            ),
            selected: selected,
            selectedColor: const Color(0xFF6C5CE7),
            onSelected: (_) => setState(() => _selectedCategory = cat),
          );
        },
      ),
    );
  }

  Widget _bookCard(Book book, ColorScheme scheme) {
    final purchased = _purchased.contains(book.id);
    final favorite = _favoriteIds.contains(book.id);
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookDetailScreen(book: book),
            ),
          );
          _load();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: BookCover(
                book: book,
                showPurchasedBadge: purchased,
                borderRadius: 18,
                isFavorite: favorite,
                onToggleFavorite: () => _toggleFavorite(book),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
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
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.author ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: scheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          book.price == 0
                              ? 'رایگان'
                              : '${_formatPrice(book.price)} تومان',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            color: Color(0xFF6C5CE7),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Icon(Icons.star_rounded,
                          size: 14, color: Colors.amber),
                      Text(
                        ' ${book.rating}',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: scheme.onSurface.withOpacity(0.7),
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
    );
  }
}
