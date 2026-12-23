import 'package:flutter/material.dart';
import '../services/iap_service.dart';
import '../services/purchase_service.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const SettingsScreen({super.key, this.onDataChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _purchaseService = PurchaseService();
  final _iapService = IapService();

  String _store = 'none';
  bool _demoMode = true;
  bool _loading = true;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final store = await _iapService.detectStore();
    final demo = await _purchaseService.isDemoMode();
    if (!mounted) return;
    setState(() {
      _store = store;
      _demoMode = demo;
      _loading = false;
    });
  }

  String get _storeLabel {
    if (_store == 'bazaar') return 'کافه‌بازار ✅';
    if (_store == 'myket') return 'مایکت ✅';
    return 'پیدا نشد (بازار یا مایکت نصب نیست)';
  }

  Future<void> _restore() async {
    if (_store == 'none') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برای بازیابی، ابتدا اپ را از بازار یا مایکت نصب کنید')),
      );
      return;
    }
    setState(() => _restoring = true);
    final ids = await _iapService.restorePurchases(_store);
    for (final id in ids) {
      await _purchaseService.markPurchased(id, method: _store);
    }
    if (!mounted) return;
    setState(() => _restoring = false);
    widget.onDataChanged?.call();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ids.isEmpty
              ? 'خرید جدیدی در فروشگاه پیدا نشد'
              : '${ids.length} خرید بازیابی شد ✅',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.storefront_rounded, color: Color(0xFF6C5CE7)),
                          SizedBox(width: 8),
                          Text(
                            'وضعیت فروشگاه پرداخت',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _storeLabel,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          color: Color(0xFF444458),
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _restoring ? null : _restore,
                        icon: _restoring
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.restore_rounded),
                        label: const Text(
                          'بازیابی خریدهای قبلی از فروشگاه',
                          style: TextStyle(fontFamily: 'Vazirmatn'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: SwitchListTile(
                    activeColor: const Color(0xFF6C5CE7),
                    title: const Text(
                      'حالت آزمایشی خرید',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'برای تست روی گوشی بدون پرداخت واقعی',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                    ),
                    value: _demoMode,
                    onChanged: (v) async {
                      await _purchaseService.setDemoMode(v);
                      setState(() => _demoMode = v);
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'مدیریت کتاب‌ها',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'برای افزودن یا تغییر کتاب‌ها، فایل assets/books.json و فایل‌های PDF در پوشه assets/books/ را در گیت‌هاب ویرایش یا آپلود کنید. سپس Actions به‌صورت خودکار APK جدید می‌سازد.',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          height: 1.7,
                          color: Color(0xFF444458),
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 46),
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          await _purchaseService.clearDemoPurchases();
                          widget.onDataChanged?.call();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('خریدهای آزمایشی پاک شدند')),
                          );
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text(
                          'پاک کردن خریدهای آزمایشی',
                          style: TextStyle(fontFamily: 'Vazirmatn'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Center(
                  child: Text(
                    'فروشگاه کتاب — نسخه 1.0.0 (5)',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF7A7A90),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
