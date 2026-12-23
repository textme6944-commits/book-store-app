import 'package:flutter/material.dart';
import '../services/settings_service.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  final _pages = const [
    _SlideData(
      icon: Icons.auto_stories_rounded,
      title: 'به فروشگاه کتاب خوش آمدید',
      description:
          'مجموعه‌ای منتخب از کتاب‌های پرفروش و محبوب، همیشه در دستان شما. مطالعه را از همین امروز شروع کنید.',
      color: Color(0xFF6C5CE7),
    ),
    _SlideData(
      icon: Icons.verified_rounded,
      title: 'پرداخت امن درون‌برنامه‌ای',
      description:
          'با کافه‌بازار و مایکت پرداخت کنید. کتاب پس از تایید پرداخت بلافاصله برای مطالعه و ذخیره در گوشی آماده است.',
      color: Color(0xFF00B894),
    ),
    _SlideData(
      icon: Icons.bookmark_rounded,
      title: 'کتابخانه شخصی شما',
      description:
          'کتاب‌های خریداری‌شده، علاقه‌مندی‌ها و پیشرفت مطالعه‌تان در یک‌جا. حالت شب و فونت فارسی برای مطالعه راحت‌تر.',
      color: Color(0xFFE17055),
    ),
  ];

  Future<void> _finish() async {
    await SettingsService().setOnboardingDone();
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton(
                  onPressed: _finish,
                  child: const Text(
                    'رد شدن',
                    style: TextStyle(fontFamily: 'Vazirmatn'),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _Slide(data: _pages[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? const Color(0xFF6C5CE7)
                          : const Color(0xFF6C5CE7).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: ElevatedButton(
                onPressed: () {
                  if (_page == _pages.length - 1) {
                    _finish();
                  } else {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
                child: Text(_page == _pages.length - 1 ? 'شروع کنیم' : 'بعدی'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  const _SlideData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });
}

class _Slide extends StatelessWidget {
  final _SlideData data;
  const _Slide({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [data.color, data.color.withOpacity(0.6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: data.color.withOpacity(0.3),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(data.icon, size: 90, color: Colors.white),
          ),
          const SizedBox(height: 40),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              height: 1.8,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
