import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import '../models/book.dart';
import '../services/favorites_service.dart';
import '../services/iap_service.dart';
import '../services/purchase_service.dart';
import '../services/reading_service.dart';
import '../widgets/book_cover.dart';
import 'pdf_viewer_screen.dart';

class BookDetailScreen extends StatefulWidget {
  final Book book;
  final VoidCallback? onPurchased;
  final bool autoResume;

  const BookDetailScreen({
    super.key,
    required this.book,
    this.onPurchased,
    this.autoResume = false,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _purchase = PurchaseService();
  final _iap = IapService();
  final _favorites = FavoritesService();
  final _reading = ReadingService();

  bool _purchased = false;
  bool _favorite = false;
  bool _loading = false;
  bool _previewLoading = false;
  ReadingProgress? _progress;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final purchased = await _purchase.isPurchased(widget.book.id);
    final favorite = await _favorites.isFavorite(widget.book.id);
    final progress = await _reading.getProgress(widget.book.id);
    if (!mounted) return;
    setState(() {
      _purchased = purchased;
      _favorite = favorite;
      _progress = progress;
    });
    if (widget.autoResume && purchased) {
      // بعد از اولین فریم، مستقیم PDF را باز کن
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openFullPdf(resume: true);
      });
    }
  }

  Future<void> _toggleFavorite() async {
    await _favorites.toggle(widget.book.id);
    final fav = await _favorites.isFavorite(widget.book.id);
    if (mounted) {
      setState(() => _favorite = fav);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(fav ? 'به علاقه‌مندی‌ها اضافه شد ❤️' : 'از علاقه‌مندی‌ها حذف شد'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Future<String> _extractPdf(String assetPath, String suffix) async {
    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List();
    final dir = await getApplicationDocumentsDirectory();
    final booksDir = Directory('${dir.path}/books');
    if (!await booksDir.exists()) await booksDir.create(recursive: true);
    final filePath = '${booksDir.path}/${widget.book.id}_$suffix.pdf';
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);
    return filePath;
  }

  Future<void> _openPreview() async {
    final sample = widget.book.sample;
    if (sample == null || sample.isEmpty) return;
    setState(() => _previewLoading = true);
    try {
      final path = await _extractPdf(sample, 'sample');
      if (!mounted) return;
      setState(() => _previewLoading = false);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            filePath: path,
            title: 'پیش‌نمایش ${widget.book.title}',
            fileName: 'پیش‌نمایش_${widget.book.title}.pdf',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _previewLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در باز کردن پیش‌نمایش: $e')),
      );
    }
  }

  Future<void> _buyAndOpen() async {
    final book = widget.book;

    if (book.price == 0) {
      await _purchase.markPurchased(book.id, method: 'free');
      if (!mounted) return;
      setState(() => _purchased = true);
      widget.onPurchased?.call();
      await _openFullPdf();
      return;
    }

    final demo = await _purchase.isDemoMode();
    final store = await _iap.detectStore();

    if (demo || store == 'none') {
      final useDemo = await showDialog<bool>(
        context: context,
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('پرداخت آزمایشی'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('کتاب: ${book.title}'),
                const SizedBox(height: 8),
                Text(
                  'مبلغ: ${_formatPrice(book.price)} تومان',
                  style: const TextStyle(
                    color: Color(0xFF6C5CE7),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  store == 'none'
                      ? 'کافه‌بازار یا مایکت روی گوشی پیدا نشد. برای تست خرید آزمایشی را انجام دهید.'
                      : 'حالت آزمایشی روشن است. برای پرداخت واقعی، از تنظیمات آن را خاموش کنید.',
                  style: const TextStyle(fontSize: 13, height: 1.6),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('انصراف'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('تایید پرداخت آزمایشی'),
              ),
            ],
          ),
        ),
      );
      if (useDemo != true) return;

      setState(() => _loading = true);
      await Future.delayed(const Duration(milliseconds: 500));
      await _purchase.markPurchased(
        book.id,
        method: 'demo',
        orderId: 'DEMO-${DateTime.now().millisecondsSinceEpoch}',
      );
      if (!mounted) return;
      setState(() {
        _purchased = true;
        _loading = false;
      });
      widget.onPurchased?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خرید آزمایشی موفق ✅')),
      );
      await _openFullPdf();
      return;
    }

    // خرید واقعی
    setState(() => _loading = true);
    final result = await _iap.purchase(
      store: store,
      productId: book.id,
      payload: book.title,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.isSuccess) {
      String orderId = '';
      String token = '';
      try {
        final parsed = jsonDecode(result.purchaseData ?? '{}');
        orderId = parsed['orderId']?.toString() ?? '';
        token = parsed['purchaseToken']?.toString() ?? '';
      } catch (_) {}
      await _purchase.markPurchased(
        book.id,
        method: store,
        orderId: orderId,
        purchaseToken: token,
      );
      if (!mounted) return;
      setState(() => _purchased = true);
      widget.onPurchased?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پرداخت با موفقیت تایید شد ✅')),
      );
      await _openFullPdf();
    } else if (!result.isCanceled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message.isEmpty ? 'خطا در پرداخت' : result.message)),
      );
    }
  }

  Future<void> _openFullPdf({bool resume = false}) async {
    setState(() => _loading = true);
    try {
      final path = await _extractPdf(widget.book.file, 'full');
      await _reading.markDownloaded(widget.book.id);
      if (!mounted) return;
      setState(() => _loading = false);

      int? initialPage;
      if (resume && _progress != null && _progress!.currentPage > 1) {
        initialPage = _progress!.currentPage - 1;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            filePath: path,
            title: widget.book.title,
            fileName: '${widget.book.title}.pdf',
            bookId: widget.book.id,
            initialPage: initialPage,
          ),
        ),
      );
      // بعد از بازگشت، پیشرفت را دوباره بخوان
      final p = await _reading.getProgress(widget.book.id);
      if (mounted) setState(() => _progress = p);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در باز کردن PDF: $e')),
      );
    }
  }

  String _formatPrice(int p) => p.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final color = Color(int.parse('FF${book.colorHex}', radix: 16));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: color,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: _favorite ? 'حذف از علاقه‌مندی' : 'افزودن به علاقه‌مندی',
                onPressed: _toggleFavorite,
                icon: Icon(
                  _favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: _favorite ? Colors.redAccent : Colors.white,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Padding(
                padding: const EdgeInsets.only(top: 50, bottom: 16),
                child: Center(
                  child: SizedBox(
                    width: 165,
                    child: AspectRatio(
                      aspectRatio: 0.7,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: BookCover(book: book),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          book.title,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (_purchased)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'خریداری شده ✅',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'نویسنده: ${book.author ?? 'نامشخص'}',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      color: scheme.onSurface.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(Icons.category_outlined, book.category, scheme),
                      if (book.pages > 0)
                        _chip(Icons.menu_book_outlined, '${book.pages} صفحه', scheme),
                      _chip(Icons.star_rounded, '${book.rating}', scheme, color: Colors.amber),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    book.price == 0
                        ? 'رایگان'
                        : '${_formatPrice(book.price)} تومان',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      color: Color(0xFF6C5CE7),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (book.sample != null && book.sample!.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: _previewLoading ? null : _openPreview,
                      icon: _previewLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.visibility_outlined),
                      label: Text(
                        _previewLoading
                            ? 'در حال آماده‌سازی...'
                            : 'مطالعه پیش‌نمایش رایگان',
                      ),
                    ),
                  const SizedBox(height: 22),
                  const Text(
                    'درباره کتاب',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    book.description ?? 'توضیحی ثبت نشده است.',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      height: 1.8,
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_purchased && _progress != null && !_progress!.isFinished)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _progress!.percentage,
                          minHeight: 6,
                          backgroundColor: scheme.onSurface.withOpacity(0.1),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF6C5CE7)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'صفحه ${_progress!.currentPage} از ${_progress!.totalPages} — ${(_progress!.percentage * 100).round()}٪ خوانده شده',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: scheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : (_purchased
                        ? () => _openFullPdf(resume: true)
                        : _buyAndOpen),
                child: _loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _purchased
                            ? (_progress != null && !_progress!.isFinished
                                ? 'ادامه مطالعه از صفحه ${_progress!.currentPage}'
                                : 'مطالعه PDF کامل')
                            : (book.price == 0
                                ? 'دریافت رایگان'
                                : 'خرید و دانلود (${_formatPrice(book.price)} تومان)'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text, ColorScheme scheme, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.onSurface.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color ?? const Color(0xFF6C5CE7)),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: scheme.onSurface.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }
}
