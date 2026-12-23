import 'package:flutter/material.dart';
import '../models/book.dart';
import '../services/book_service.dart';
import '../services/purchase_service.dart';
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
  final _purchaseService = PurchaseService();

  List<Book> _allBooks = [];
  Set<String> _purchased = {};
  String _selectedCategory = 'همه';
  String _searchQuery = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final books = await _service.fetchBooks();
      final purchased = await _purchaseService.getPurchasedIds();
      if (!mounted) return;
      setState(() {
        _allBooks = books;
        _purchased = purchased;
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
      final matchCategory = _selectedCategory == 'همه' || b.category == _selectedCategory;
      final q = _searchQuery.trim();
      final matchQuery = q.isEmpty ||
          b.title.contains(q) ||
          (b.author ?? '').contains(q) ||
          (b.description ?? '').contains(q);
      return matchCategory && matchQuery;
    }).toList();
  }

  String _formatPrice(int p) => p.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 80),
                        const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
                        const SizedBox(height: 16),
                        Text(
                          'خطا در بارگذاری کتاب‌ها:\n$_error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'Vazirmatn'),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadData,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    )
                  : CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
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
                                              color: Color(0xFF7A7A90),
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
                                  decoration: const InputDecoration(
                                    hintText: 'جستجوی کتاب، نویسنده یا موضوع...',
                                    prefixIcon: Icon(Icons.search_rounded, color: Color(0xFF7A7A90)),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  height: 38,
                                  child: ListView.separated(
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
                                            color: selected ? Colors.white : const Color(0xFF444458),
                                          ),
                                        ),
                                        selected: selected,
                                        selectedColor: const Color(0xFF6C5CE7),
                                        backgroundColor: Colors.white,
                                        side: const BorderSide(color: Color(0xFFE6E8F2)),
                                        onSelected: (_) {
                                          setState(() => _selectedCategory = cat);
                                        },
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                        if (_filteredBooks.isEmpty)
                          const SliverFillRemaining(
                            child: Center(
                              child: Text(
                                'کتابی با این مشخصات پیدا نشد',
                                style: TextStyle(fontFamily: 'Vazirmatn'),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            sliver: SliverGrid(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 0.56,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, i) {
                                  final book = _filteredBooks[i];
                                  return _BookCard(
                                    book: book,
                                    purchased: _purchased.contains(book.id),
                                    priceText: book.price == 0
                                        ? 'رایگان'
                                        : '${_formatPrice(book.price)} تومان',
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => BookDetailScreen(book: book),
                                        ),
                                      );
                                      _loadData();
                                    },
                                  );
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
}

class _BookCard extends StatelessWidget {
  final Book book;
  final bool purchased;
  final String priceText;
  final VoidCallback onTap;

  const _BookCard({
    required this.book,
    required this.purchased,
    required this.priceText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: BookCover(
                book: book,
                showPurchasedBadge: purchased,
                borderRadius: 18,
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
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(0xFF7A7A90),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        priceText,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          color: Color(0xFF6C5CE7),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                      Text(
                        ' ${book.rating}',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: Color(0xFF7A7A90),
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
