import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:share_plus/share_plus.dart';
import '../services/iap_service.dart';
import '../services/reading_service.dart';

class PdfViewerScreen extends StatefulWidget {
  final String filePath;
  final String title;
  final String fileName;
  final String? bookId;
  final int? initialPage;

  const PdfViewerScreen({
    super.key,
    required this.filePath,
    required this.title,
    required this.fileName,
    this.bookId,
    this.initialPage,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final _iap = IapService();
  final _reading = ReadingService();

  PDFViewController? _pdfController;
  bool _loading = true;
  String? _error;
  bool _saving = false;

  Future<void> _saveToDownloads() async {
    if (_saving) return;
    setState(() => _saving = true);
    final savedPath = await _iap.savePdfToDownloads(
      filePath: widget.filePath,
      fileName: widget.fileName,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (savedPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خطا در ذخیره فایل در Downloads')),
      );
    } else {
      if (widget.bookId != null) {
        await _reading.markDownloaded(widget.bookId!);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ذخیره شد: $savedPath')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C5CE7),
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'ذخیره در Downloads',
            onPressed: _saving ? null : _saveToDownloads,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download_rounded),
          ),
          IconButton(
            tooltip: 'اشتراک‌گذاری',
            onPressed: () async {
              await Share.shareXFiles(
                [XFile(widget.filePath)],
                text: widget.title,
              );
            },
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'خطا در باز کردن PDF:\n$_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Vazirmatn'),
                ),
              ),
            )
          else
            PDFView(
              filePath: widget.filePath,
              enableSwipe: true,
              swipeHorizontal: false,
              autoSpacing: true,
              pageFling: true,
              onViewCreated: (controller) {
                _pdfController = controller;
                if (widget.initialPage != null && widget.initialPage! > 0) {
                  controller.setPage(widget.initialPage!);
                }
              },
              onRender: (pages) {
                setState(() => _loading = false);
              },
              onPageChanged: (page, total) {
                if (widget.bookId != null &&
                    page != null &&
                    total != null &&
                    total > 0) {
                  _reading.saveProgress(widget.bookId!, page + 1, total);
                }
              },
              onError: (error) {
                setState(() {
                  _error = error.toString();
                  _loading = false;
                });
              },
            ),
          if (_loading && _error == null)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
