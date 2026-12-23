import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/account_service.dart';
import '../services/favorites_service.dart';
import '../services/iap_service.dart';
import '../services/purchase_service.dart';
import '../services/reading_service.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onDataChanged;
  const SettingsScreen({super.key, this.onDataChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = SettingsService();
  final _purchase = PurchaseService();
  final _iap = IapService();
  final _account = AccountService();
  final _favorites = FavoritesService();
  final _reading = ReadingService();

  String _store = 'none';
  bool _demoMode = true;
  bool _darkMode = false;
  bool _notifications = true;
  bool _autoDownload = false;
  UserProfile? _profile;
  bool _loading = true;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final store = await _iap.detectStore();
    final demo = await _purchase.isDemoMode();
    final dark = await _settings.isNotificationsEnabled();
    final notif = await _settings.isNotificationsEnabled();
    final auto = await _settings.isAutoDownloadEnabled();
    final profile = await _account.getProfile();
    final darkModeCurrent = SettingsService.darkModeNotifier.value;
    if (!mounted) return;
    setState(() {
      _store = store;
      _demoMode = demo;
      _darkMode = darkModeCurrent;
      _notifications = notif;
      _autoDownload = auto;
      _profile = profile;
      _loading = false;
    });
    // ignore unused
    assert(dark == notif || true);
  }

  String get _storeLabel {
    if (_store == 'bazaar') return 'کافه‌بازار ✅';
    if (_store == 'myket') return 'مایکت ✅';
    return 'پیدا نشد (بازار یا مایکت نصب نیست)';
  }

  Future<void> _restore() async {
    if (_store == 'none') {
      _snack('برای بازیابی، ابتدا اپ را از بازار یا مایکت نصب کنید');
      return;
    }
    setState(() => _restoring = true);
    final ids = await _iap.restorePurchases(_store);
    for (final id in ids) {
      await _purchase.markPurchased(id, method: _store);
    }
    if (!mounted) return;
    setState(() => _restoring = false);
    widget.onDataChanged?.call();
    _snack(ids.isEmpty ? 'خرید جدیدی پیدا نشد' : '${ids.length} خرید بازیابی شد ✅');
  }

  Future<void> _shareApp() async {
    try {
      await Share.share(
        'اپلیکیشن فروشگاه کتاب — فروشگاه کتاب‌های فارسی\nبه زودی در کافه‌بازار و مایکت',
        subject: 'فروشگاه کتاب',
      );
    } catch (e) {
      _snack('اشتراک‌گذاری ممکن نشد');
    }
  }

  Future<void> _showAbout() async {
    await showDialog<void>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('درباره اپ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Row(
                children: [
                  Icon(Icons.menu_book_rounded, color: Color(0xFF6C5CE7), size: 32),
                  SizedBox(width: 10),
                  Text(
                    'فروشگاه کتاب',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              Text(
                'نسخه ۱.۰.۰\n\nاپلیکیشن فروش کتاب‌های فارسی با پرداخت درون‌برنامه‌ای کافه‌بازار و مایکت، کتابخانه شخصی، حالت شب، و پشتیبانی کامل از فونت فارسی.',
                style: TextStyle(fontFamily: 'Vazirmatn', height: 1.7),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('بستن'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearDemoPurchases() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('پاک کردن خریدهای آزمایشی'),
          content: const Text(
            'همه خریدهای آزمایشی حذف می‌شوند. کتاب‌های خریداری‌شده واقعی از بازار یا مایکت دست‌نخورده می‌مانند.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('پاک کن'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _purchase.clearDemoPurchases();
      widget.onDataChanged?.call();
      _snack('خریدهای آزمایشی پاک شدند');
    }
  }

  Future<void> _clearAllData() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('پاک کردن همه داده‌ها'),
          content: const Text(
            'علاقه‌مندی‌ها، پیشرفت مطالعه، تاریخچه جستجو و پروفایل پاک می‌شوند. کتاب‌های خریداری‌شده از فروشگاه باقی می‌مانند (می‌توانید دوباره بازیابی کنید).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('پاک کن'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _favorites.clear();
      await _reading.clearDownloads();
      await _settings.clearSearchHistory();
      await _purchase.clearDemoPurchases();
      await _account.deleteProfile();
      widget.onDataChanged?.call();
      await _load();
      _snack('داده‌ها پاک شدند');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_profile != null) _accountCard(scheme),
                _sectionTitle('نمایش'),
                _card([
                  _switchTile(
                    icon: Icons.dark_mode_rounded,
                    title: 'حالت شب',
                    subtitle: 'پس‌زمینه تیره برای مطالعه در شب',
                    value: _darkMode,
                    onChanged: (v) async {
                      await _settings.setDarkMode(v);
                      if (mounted) setState(() => _darkMode = v);
                    },
                  ),
                ]),
                _sectionTitle('اعلان‌ها و دانلود'),
                _card([
                  _switchTile(
                    icon: Icons.notifications_active_rounded,
                    title: 'اعلان‌ها',
                    subtitle: 'اطلاع از کتاب‌های جدید و تخفیف‌ها',
                    value: _notifications,
                    onChanged: (v) async {
                      await _settings.setNotificationsEnabled(v);
                      setState(() => _notifications = v);
                    },
                  ),
                  const Divider(height: 1),
                  _switchTile(
                    icon: Icons.download_rounded,
                    title: 'دانلود خودکار',
                    subtitle: 'بعد از خرید، فایل PDF بلافاصله ذخیره شود',
                    value: _autoDownload,
                    onChanged: (v) async {
                      await _settings.setAutoDownloadEnabled(v);
                      setState(() => _autoDownload = v);
                    },
                  ),
                ]),
                _sectionTitle('پرداخت'),
                _card([
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.storefront_rounded,
                                color: Color(0xFF6C5CE7)),
                            const SizedBox(width: 8),
                            const Text(
                              'فروشگاه پرداخت',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _storeLabel,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            color: scheme.onSurface.withOpacity(0.8),
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _restoring ? null : _restore,
                          icon: _restoring
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.restore_rounded, size: 18),
                          label: const Text(
                            'بازیابی خریدهای قبلی',
                            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 44),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  _switchTile(
                    icon: Icons.science_rounded,
                    title: 'حالت آزمایشی خرید',
                    subtitle: 'برای تست روی گوشی بدون پرداخت واقعی',
                    value: _demoMode,
                    onChanged: (v) async {
                      await _purchase.setDemoMode(v);
                      setState(() => _demoMode = v);
                    },
                  ),
                ]),
                _sectionTitle('بیشتر'),
                _card([
                  _actionTile(
                    icon: Icons.share_rounded,
                    title: 'اشتراک‌گذاری اپ',
                    subtitle: 'به دوستانتان معرفی کنید',
                    onTap: _shareApp,
                  ),
                  const Divider(height: 1),
                  _actionTile(
                    icon: Icons.info_outline_rounded,
                    title: 'درباره اپ',
                    subtitle: 'نسخه، توضیحات و اطلاعات',
                    onTap: _showAbout,
                  ),
                  const Divider(height: 1),
                  _actionTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'حریم خصوصی',
                    subtitle: 'همه داده‌ها فقط روی گوشی شما ذخیره می‌شود',
                    onTap: () => _snack(
                      'این اپ اطلاعاتی به سرور ارسال نمی‌کند. تمام داده‌ها روی گوشی شما ذخیره می‌شود.',
                    ),
                  ),
                ]),
                _sectionTitle('مدیریت داده‌ها'),
                _card([
                  _actionTile(
                    icon: Icons.cleaning_services_rounded,
                    title: 'پاک کردن خریدهای آزمایشی',
                    subtitle: 'حذف تست‌های خرید',
                    color: Colors.orange,
                    onTap: _clearDemoPurchases,
                  ),
                  const Divider(height: 1),
                  _actionTile(
                    icon: Icons.delete_outline_rounded,
                    title: 'پاک کردن همه داده‌ها',
                    subtitle: 'علاقه‌مندی، پیشرفت مطالعه و پروفایل',
                    color: Colors.redAccent,
                    onTap: _clearAllData,
                  ),
                ]),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'فروشگاه کتاب — نسخه ۱.۰.۰',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: scheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }

  Widget _accountCard(ColorScheme scheme) {
    final p = _profile!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
                ),
              ),
              alignment: Alignment.center,
              child: Text(p.avatarEmoji, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  if (p.email.isNotEmpty)
                    Text(
                      p.email,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        color: scheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required void Function(bool) onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: const Color(0xFF6C5CE7)),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
      ),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? const Color(0xFF6C5CE7)),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: color,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
      ),
      trailing: const Icon(Icons.chevron_left_rounded),
      onTap: onTap,
    );
  }
}
