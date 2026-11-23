import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/app_settings.dart';
import '../services/meal_api.dart';
import 'browse_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

/// The app's main frame: four pages switched with the bottom bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.api, required this.settings});

  final MealApi api;
  final AppSettings settings;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  // Pages are built the first time they are opened, then kept.
  final _opened = <int>{0};
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Reopening the app starts on the Home page.
    _lifecycle = AppLifecycleListener(onHide: () {
      if (mounted) setState(() => _index = 0);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _select(int i) => setState(() {
        _index = i;
        _opened.add(i);
      });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final pages = [
      HomeScreen(api: widget.api),
      BrowseScreen(api: widget.api),
      FavoritesScreen(api: widget.api),
      SettingsScreen(settings: widget.settings),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < pages.length; i++)
            _opened.contains(i) ? pages[i] : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: s.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: s.navRecipes,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline),
            selectedIcon: const Icon(Icons.favorite),
            label: s.navFavorites,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: s.navSettings,
          ),
        ],
      ),
    );
  }
}
