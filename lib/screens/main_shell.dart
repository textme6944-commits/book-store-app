import 'package:flutter/material.dart';
import 'account_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'reading_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _refreshKey = 0;

  void _refreshAll() => setState(() => _refreshKey++);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(key: ValueKey('home_$_refreshKey')),
      ReadingScreen(
        key: ValueKey('read_$_refreshKey'),
        onGoToStore: () => setState(() => _index = 0),
        onGoToLibrary: () => setState(() => _index = 2),
      ),
      LibraryScreen(
        key: ValueKey('lib_$_refreshKey'),
        onGoToStore: () => setState(() => _index = 0),
      ),
      AccountScreen(key: ValueKey('acc_$_refreshKey')),
      SettingsScreen(
        key: ValueKey('set_$_refreshKey'),
        onDataChanged: _refreshAll,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          _refreshAll();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'فروشگاه',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'مطالعه',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark_rounded),
            label: 'کتابخانه',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'حساب من',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'تنظیمات',
          ),
        ],
      ),
    );
  }
}
