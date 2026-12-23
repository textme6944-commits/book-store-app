import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import '../models/book.dart';
import '../services/iap_service.dart';
import '../services/purchase_service.dart';
import '../widgets/book_cover.dart';
import 'pdf_viewer_screen.dart';

class BookDetailScreen extends StatefulWidget {
  final Book book;
  final VoidCallback? onPurchased;

  const BookDetailScreen({
    super.key,
    required this.book,
    this.onPurchased,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _purchaseService = PurchaseService();
  final _iapService = IapService();

  bool _purchased = false;
  bool _loading = false;
  bool _previewLoading = false;

  @override
  void initState() {
    super.initState();
    _checkPurchase();
  }

  Future<void> _checkPurchase() async {
    final result = await _purchaseService.isPurchased(widget.book.id);
    if (mounted) {
      setState(() => _purchased = result);
    }
  }

  Future<String> _extractPdf(String assetPath, String suffix) async {
    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List();

    final dir = await getApplicationDocumentsDirectory();
    final booksDir = Directory('${dir.path}/books');
    if (!await booksDir.exists()) {
      await booksDir.create(recursive: true);
    }

    final filePath = '${booksDir.path}/${widget.book.id}_$suffix.pdf';
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);
    return filePath;
  }

  Future<void> _openPreview() async {
    final samplePath = widget.book.sample;
    if (samplePath == null || samplePath.isEmpty) return;

    setState(() => _previewLoading = true);
    try {
      final path = await _extractPdf(samplePath, 'sample');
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

    // Free book
    if (book.price == 0) {
      await _purchaseService.markPurchased(book.id, method: 'free');
      if (!mounted) return;
      setState(() => _purchased = true);
      widget.onPurchased?.call();
      await _openFullPdf();
      return;
    }

    final demoMode = await _purchaseService.isDemoMode();
    final store = await _iapService.detectStore();

    if (demoMode || store == 'none') {
      final useDemo = await showDialog<bool>(
        context: context,
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'پرداخت آزمایشی',
              style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
            ),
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
                      ? 'اپ کافه‌بازار یا مایکت روی گوشی پیدا نشد. برای تست می‌توانید خرید آزمایشی را انجام دهید. پس از انتشار در بازار/مایکت، پرداخت واقعی انجام می‌شود.'
                      : 'حالت آزمایشی روشن است. برای تست پرداخت واقعی، از تنظیمات حالت آزمایشی را خاموش کنید.',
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
      await Future.delayed(const Duration(milliseconds: 700));
      await _purchaseService.markPurchased(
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
        const SnackBar(content: Text('خرید آزمایشی با موفقیت انجام شد ✅')),
      );
      await _openFullPdf();
      return;
    }

    // Real store purchase (Bazaar / Myket)
    setState(() => _loading = true);
    final result = await _iapService.purchase(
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

      await _purchaseService.markPurchased(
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
        SnackBar(
          content: Text(result.message.isEmpty ? 'خطا در پرداخت' : result.message),
        ),
      );
    }
  }

  Future<void> _openFullPdf() async {
    setState(() => _loading = true);
    try {
      final path = await _extractPdf(widget.book.file, 'full');
      if (!mounted) return;
      setState(() => _loading = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            filePath: path,
            title: widget.book.title,
            fileName: '${widget.book.title}.pdf',
          ),
        ),
      );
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

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: color,
            foregroundColor: Colors.white,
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
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      color: Color(0xFF7A7A90),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(Icons.category_outlined, book.category),
                      if (book.pages > 0)
                        _chip(Icons.menu_book_outlined, '${book.pages} صفحه'),
                      _chip(Icons.star_rounded, '${book.rating}'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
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
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (book.sample != null && book.sample!.isNotEmpty)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        foregroundColor: const Color(0xFF6C5CE7),
                        side: const BorderSide(color: Color(0xFF6C5CE7)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: _previewLoading ? null : _openPreview,
                      icon: _previewLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.visibility_outlined),
                      label: Text(
                        _previewLoading ? 'در حال آماده‌سازی...' : 'مطالعه پیش‌نمایش رایگان',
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
                      color: Color(0xFF2D2D3A),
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
          child: ElevatedButton(
            onPressed: _loading
                ? null
                : (_purchased ? _openFullPdf : _buyAndOpen),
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
                        ? 'مطالعه / دانلود PDF کامل'
                        : (book.price == 0
                            ? 'دریافت رایگان'
                            : 'خرید و دانلود (${_formatPrice(book.price)} تومان)'),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE6E8F2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF6C5CE7)),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: Color(0xFF444458),
            ),
          ),
        ],
      ),
    );
  }
}
