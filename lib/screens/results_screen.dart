import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/meal.dart';
import '../services/meal_api.dart';
import '../widgets/meal_image.dart';
import '../widgets/meal_title.dart';
import 'meal_detail_screen.dart';

/// Recipes that use the chosen ingredients, best matches first.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({
    super.key,
    required this.api,
    required this.ingredients,
    this.variants = const {},
  });

  final MealApi api;
  final List<String> ingredients;

  /// Other spellings to search for each ingredient (Tomato -> Tomatoes).
  final Map<String, List<String>> variants;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late Future<List<RankedMeal>> _future;
  bool _onlyAll = false;

  @override
  void initState() {
    super.initState();
    _future = widget.api.findByIngredients(widget.ingredients, variants: widget.variants);
  }

  void _retry() => setState(() {
        _future = widget.api.findByIngredients(widget.ingredients, variants: widget.variants);
      });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.resultsTitle)),
      body: FutureBuilder<List<RankedMeal>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _Message(
              icon: Icons.wifi_off,
              text: s.error(snap.error!),
              action: FilledButton(onPressed: _retry, child: Text(s.tryAgain)),
            );
          }

          final total = widget.ingredients.length;
          final all = snap.data!;
          final shown =
              _onlyAll ? all.where((r) => r.matched.length == total).toList() : all;

          return Column(
            children: [
              if (total > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      FilterChip(
                        label: Text(s.usesAll(total)),
                        selected: _onlyAll,
                        onSelected: (v) => setState(() => _onlyAll = v),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: shown.isEmpty
                    ? _Message(
                        icon: Icons.search_off,
                        text: all.isEmpty
                            ? s.noRecipes
                            : s.noneUseAll,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: shown.length,
                        itemBuilder: (context, i) => _ResultCard(
                          result: shown[i],
                          total: total,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MealDetailScreen(
                                api: widget.api,
                                summary: shown[i].meal,
                                userIngredients: widget.ingredients,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.total, required this.onTap});

  final RankedMeal result;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final full = result.matched.length == total;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            MealImage(result.meal.thumbnail, width: 96, height: 96),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MealTitle(result.meal, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      s.usesSome(result.matched.length, total, result.matched),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: full
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Icon(rtl ? Icons.chevron_left : Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
