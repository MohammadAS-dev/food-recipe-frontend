import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/meal.dart';
import '../services/meal_api.dart';
import '../widgets/meal_image.dart';
import '../widgets/meal_title.dart';
import 'meal_detail_screen.dart';

/// A menu of recipes by category, to pick one without searching by
/// ingredients. The order only changes when the user taps Shuffle;
/// "Pick one for me" opens a random one.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.api, Random? random})
      : _random = random;

  final MealApi api;
  final Random? _random;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final Random _random = widget._random ?? Random();
  List<String> _categories = const [];
  String? _category;
  List<MealSummary> _meals = const [];

  /// Each category's recipes, in the order last shown.
  final _byCategory = <String, List<MealSummary>>{};
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cats = await widget.api.listCategories();
      if (!mounted) return;
      setState(() {
        _categories = cats;
        _category = cats.contains('Chicken') ? 'Chicken' : cats.firstOrNull;
      });
      await _loadMeals();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadMeals() async {
    final category = _category;
    if (category == null) {
      setState(() => _loading = false);
      return;
    }
    // Coming back to a category shows it in the same order as before.
    final saved = _byCategory[category];
    if (saved != null) {
      setState(() {
        _meals = saved;
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final meals = await widget.api.filterByCategory(category);
      if (!mounted || category != _category) return;
      setState(() {
        _meals = _byCategory[category] = meals;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  /// Only the Shuffle button changes the order (and it stays that way).
  void _shuffle() => setState(() {
        _meals = List.of(_meals)..shuffle(_random);
        if (_category != null) _byCategory[_category!] = _meals;
      });

  void _open(MealSummary meal) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MealDetailScreen(api: widget.api, summary: meal),
        ),
      );

  void _pickOne() {
    if (_meals.isNotEmpty) _open(_meals[_random.nextInt(_meals.length)]);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.menuTitle),
        actions: [
          IconButton(
            tooltip: s.shuffle,
            icon: const Icon(Icons.shuffle),
            onPressed: _meals.length > 1 ? _shuffle : null,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_categories.isNotEmpty)
            SizedBox(
              height: 56,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final c = _categories[i];
                  return ChoiceChip(
                    label: Text(s.category(c)),
                    selected: c == _category,
                    onSelected: (_) {
                      if (c == _category) return;
                      setState(() => _category = c);
                      _loadMeals();
                    },
                  );
                },
              ),
            ),
          Expanded(child: _body(s)),
        ],
      ),
      floatingActionButton: _meals.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _pickOne,
              icon: const Icon(Icons.casino_outlined),
              label: Text(s.pickForMe),
            ),
    );
  }

  Widget _body(S s) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 48),
              const SizedBox(height: 12),
              Text(s.error(_error!), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _categories.isEmpty ? _loadCategories : _loadMeals,
                child: Text(s.tryAgain),
              ),
            ],
          ),
        ),
      );
    }
    return GridView.builder(
      // Leave room at the bottom for the "Pick one for me" button.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      itemCount: _meals.length,
      itemBuilder: (context, i) => _MealCard(
        meal: _meals[i],
        onTap: () => _open(_meals[i]),
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal, required this.onTap});

  final MealSummary meal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: MealImage(meal.thumbnail)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: MealTitle(meal,
                  style: Theme.of(context).textTheme.titleSmall),
            ),
          ],
        ),
      ),
    );
  }
}
