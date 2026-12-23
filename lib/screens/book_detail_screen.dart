import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import '../models/book.dart';
import '../services/purchase_service.dart';
import 'pdf_viewer_screen.dart';

class BookDetailScreen extends StatefulWidget {
  final Book book;

  const BookDetailScreen({super.key, required this.book});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _purchaseService = PurchaseService();
  bool _purchased = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkPurchase();
  }

  Future<void> _checkPurchase() async {
    final result = await _purchaseService.isPurchased(widget.book.id);
    if (mounted) {
      setState(() {
        _purchased = result;
      });
    }
  }

  Future<void> _startPurchase() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('پرداخت درون‌برنامه‌ای'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('کتاب: ${widget.book.title}'),
              const SizedBox(height: 8),
              Text(
                'مبلغ: ${_formatPrice(widget.book.price)} تومان',
                style: const TextStyle(
                  color: Color(0xFF6C5CE7),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'در این مرحله آزمایشی، با زدن دکمه «تایید پرداخت» فایل PDF کتاب برای شما باز و دانلود می‌شود. در قدم بعد، این دکمه به درگاه رسمی کافه‌بازار و مایکت وصل خواهد شد.',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C5CE7),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تایید پرداخت'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _loading = true;
    });

    await Future.delayed(const Duration(milliseconds: 800));
    await _purchaseService.markPurchased(widget.book.id);

    if (!mounted) return;
    setState(() {
      _purchased = true;
      _loading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('پرداخت با موفقیت تایید شد ✅')),
    );

    await _downloadAndOpen();
  }

  Future<void> _downloadAndOpen() async {
    setState(() {
      _loading = true;
    });

    try {
      final data = await rootBundle.load(widget.book.file);
      final bytes = data.buffer.asUint8List();

      final dir = await getApplicationDocumentsDirectory();
      final booksDir = Directory('${dir.path}/books');
      if (!await booksDir.exists()) {
        await booksDir.create(recursive: true);
      }

      final filePath = '${booksDir.path}/${widget.book.id}.pdf';
      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      setState(() {
        _loading = false;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(
            filePath: filePath,
            title: widget.book.title,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در دانلود PDF: $e')),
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
            expandedHeight: 260,
            pinned: true,
            backgroundColor: color,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                book.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color, color.withOpacity(0.6)],
                  ),
                ),
                child: const Center(
                  child: Icon(Icons.menu_book, size: 96, color: Colors.white),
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
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (book.author != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'نویسنده: ${book.author}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    book.price == 0
                        ? 'رایگان'
                        : '${_formatPrice(book.price)} تومان',
                    style: const TextStyle(
                      color: Color(0xFF6C5CE7),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'درباره کتاب',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    book.description ?? 'توضیحی ثبت نشده است.',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.8,
                      color: Colors.black87,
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
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C5CE7),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _loading
                ? null
                : (_purchased ? _downloadAndOpen : _startPurchase),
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
                        ? 'مطالعه / دانلود PDF'
                        : (book.price == 0
                            ? 'دریافت رایگان'
                            : 'خرید و دانلود (${_formatPrice(book.price)} تومان)'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
