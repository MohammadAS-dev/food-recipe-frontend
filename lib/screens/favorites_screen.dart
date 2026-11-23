import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/favorites_store.dart';
import '../services/meal_api.dart';
import '../widgets/meal_image.dart';
import '../widgets/meal_title.dart';
import 'meal_detail_screen.dart';

/// Recipes the user saved with the heart button.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, required this.api});

  final MealApi api;

  @override
  Widget build(BuildContext context) {
    final store = FavoritesStore.instance;
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.navFavorites)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items = store.items;
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(s.noFavorites, textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final meal = items[i];
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: MealImage(meal.thumbnail, width: 56, height: 56),
                ),
                title: MealTitle(meal),
                trailing: IconButton(
                  tooltip: s.remove,
                  icon: const Icon(Icons.favorite),
                  onPressed: () => store.toggle(meal),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MealDetailScreen(api: api, summary: meal),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
