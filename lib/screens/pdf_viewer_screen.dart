import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:share_plus/share_plus.dart';
import '../services/iap_service.dart';

class PdfViewerScreen extends StatefulWidget {
  final String filePath;
  final String title;
  final String fileName;

  const PdfViewerScreen({
    super.key,
    required this.filePath,
    required this.title,
    required this.fileName,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final _iapService = IapService();
  bool _loading = true;
  String? _error;
  bool _saving = false;

  Future<void> _saveToDownloads() async {
    if (_saving) return;
    setState(() => _saving = true);

    final savedPath = await _iapService.savePdfToDownloads(
      filePath: widget.filePath,
      fileName: widget.fileName,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (savedPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خطا در ذخیره فایل در پوشه Downloads')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فایل PDF ذخیره شد: $savedPath')),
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
            tooltip: 'ذخیره در پوشه Downloads گوشی',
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
            tooltip: 'اشتراک‌گذاری / ارسال به برنامه دیگر',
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
              onRender: (pages) {
                setState(() {
                  _loading = false;
                });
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
