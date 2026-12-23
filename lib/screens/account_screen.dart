import 'package:flutter/material.dart';
import '../services/account_service.dart';
import '../services/favorites_service.dart';
import '../services/purchase_service.dart';
import '../services/reading_service.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _account = AccountService();
  final _reading = ReadingService();
  final _purchase = PurchaseService();
  final _favorites = FavoritesService();

  UserProfile? _profile;
  ReadingStats? _stats;
  int _purchasedCount = 0;
  int _favoritesCount = 0;
  bool _loading = true;

  static const _emojis = ['📚', '📖', '🎓', '🌟', '💫', '❤️', '👨‍🎓', '👩‍🎓', '🧑‍🎓', '⭐', '🦉', '🌙'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final profile = await _account.getProfile();
    final stats = await _reading.getStats();
    final purchased = await _purchase.getPurchasedIds();
    final favorites = await _favorites.getIds();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _stats = stats;
      _purchasedCount = purchased.length;
      _favoritesCount = favorites.length;
      _loading = false;
    });
  }

  Future<void> _editProfile() async {
    final nameCtrl = TextEditingController(text: _profile?.name ?? '');
    final emailCtrl = TextEditingController(text: _profile?.email ?? '');
    String selectedEmoji = _profile?.avatarEmoji ?? '📚';

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ویرایش پروفایل',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'آواتار',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _emojis.map((e) {
                    final selected = e == selectedEmoji;
                    return GestureDetector(
                      onTap: () => setModalState(() => selectedEmoji = e),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFF6C5CE7).withOpacity(0.15)
                              : Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF6C5CE7)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(e, style: const TextStyle(fontSize: 24)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'نام نمایشی',
                    hintText: 'مثلاً: علی',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ایمیل (اختیاری)',
                    hintText: 'example@mail.com',
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('ذخیره'),
                ),
              ],
            ),
          );
        });
      },
    );

    if (result == true) {
      if (nameCtrl.text.trim().isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('نام نمی‌تواند خالی باشد')),
        );
        return;
      }
      await _account.saveProfile(UserProfile(
        name: nameCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        avatarEmoji: selectedEmoji,
        joinedAt: _profile?.joinedAt,
      ));
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پروفایل ذخیره شد ✅')),
      );
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خروج از حساب'),
        content: const Text(
          'با خروج، نام و ایمیل شما حذف می‌شوند ولی کتاب‌های خریداری‌شده و علاقه‌مندی‌ها باقی می‌مانند.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _account.deleteProfile();
      await _load();
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
      'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'
    ];
    // simple gregorian display
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('حساب کاربری')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_profile == null)
                    _buildEmptyProfile()
                  else
                    _buildProfileCard(scheme),
                  const SizedBox(height: 20),
                  const Text(
                    'آمار مطالعه',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          icon: Icons.local_library_rounded,
                          color: const Color(0xFF6C5CE7),
                          value: '$_purchasedCount',
                          label: 'خریداری‌شده',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statCard(
                          icon: Icons.favorite_rounded,
                          color: const Color(0xFFE17055),
                          value: '$_favoritesCount',
                          label: 'علاقه‌مندی',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          icon: Icons.menu_book_rounded,
                          color: const Color(0xFF00B894),
                          value: '${_stats?.booksStarted ?? 0}',
                          label: 'شروع‌شده',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statCard(
                          icon: Icons.check_circle_rounded,
                          color: const Color(0xFF0984E3),
                          value: '${_stats?.booksCompleted ?? 0}',
                          label: 'تمام‌شده',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.lock_outline_rounded,
                                color: scheme.onSurface.withOpacity(0.7), size: 20),
                            const SizedBox(width: 8),
                            const Text(
                              'درباره حساب',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'حساب شما به‌صورت محلی روی همین گوشی ذخیره می‌شود. کتاب‌های خریداری‌شده و علاقه‌مندی‌ها در همان دستگاه باقی می‌مانند.',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            height: 1.7,
                            color: scheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_profile != null)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(color: Colors.redAccent),
                      ),
                      onPressed: _signOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('خروج از حساب'),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyProfile() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
              ),
            ),
            child: const Icon(Icons.person_rounded, size: 46, color: Colors.white),
          ),
          const SizedBox(height: 14),
          const Text(
            'هنوز پروفایل نساخته‌اید',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'با ساخت پروفایل، آمار مطالعه و کتابخانه‌تان شخصی‌سازی می‌شود.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: Colors.grey,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('ساخت پروفایل'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(ColorScheme scheme) {
    final p = _profile!;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
              ),
            ),
            alignment: Alignment.center,
            child: Text(p.avatarEmoji, style: const TextStyle(fontSize: 34)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (p.email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    p.email,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      color: scheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'عضویت از ${_formatDate(p.joinedAt)}',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    color: scheme.onSurface.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'ویرایش پروفایل',
            onPressed: _editProfile,
            icon: const Icon(Icons.edit_rounded, color: Color(0xFF6C5CE7)),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}
