import 'package:flutter/material.dart';

import '../l10n/arabic_names.dart';
import '../l10n/strings.dart';
import '../services/ingredient_search.dart';
import '../services/meal_api.dart';
import 'meal_detail_screen.dart';
import 'results_screen.dart';

/// Where the user types the ingredients they have.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api});

  final MealApi api;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _quickPicks = [
    'Chicken', 'Egg', 'Rice', 'Tomato', 'Garlic', 'Onion', 'Potatoes', 'Beef',
  ];

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final List<String> _selected = [];
  List<String> _allIngredients = const [];
  bool _loadingRandom = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _loadIngredients();
    // When the app is closed or sent to the background, start fresh next
    // time it opens. Favorites are saved separately and are not affected.
    _lifecycle = AppLifecycleListener(onHide: _resetSearch);
  }

  void _resetSearch() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _controller.clear();
    _focusNode.unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _selected.clear());
  }

  bool _isSelected(String name) {
    final key = ingredientKey(name);
    return _selected.any((s) => ingredientKey(s) == key);
  }

  Future<void> _loadIngredients() async {
    try {
      final list = await widget.api.listIngredients();
      if (mounted) setState(() => _allIngredients = list);
    } catch (_) {
      // Autocomplete is a nice extra; typing still works without it.
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;

    // Without the ingredient list (e.g. offline) accept the text as typed.
    // Otherwise use the best real ingredient: "toma" becomes "Tomatoes".
    final String name;
    if (_allIngredients.isEmpty) {
      name = text;
    } else {
      final best = suggestIngredients(_allIngredients, text,
          limit: 1, wordStartOnly: true, localNames: arabicIngredientLookup);
      if (best.isEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(S.of(context).unknownIngredient(text)),
          ));
        return;
      }
      name = best.first;
    }

    // "Tomato" and "Tomatoes" are the same ingredient: keep only one chip.
    setState(() {
      if (!_isSelected(name)) _selected.add(name);
    });
    _controller.clear();
  }

  void _findRecipes() {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          api: widget.api,
          ingredients: List.of(_selected),
          // Search every spelling, e.g. both "Tomato" and "Tomatoes".
          variants: {
            for (final s in _selected)
              s: _allIngredients.isEmpty
                  ? [s]
                  : ingredientVariants(_allIngredients, s),
          },
        ),
      ),
    );
  }

  Future<void> _surpriseMe() async {
    setState(() => _loadingRandom = true);
    try {
      final meal = await widget.api.random();
      if (!mounted || meal == null) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MealDetailScreen(
            api: widget.api,
            summary: meal.summary,
            preloaded: meal,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.of(context).error(e))));
      }
    } finally {
      if (mounted) setState(() => _loadingRandom = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final unusedPicks = _quickPicks.where((p) => !_isSelected(p)).toList();

    return Scaffold(
      appBar: AppBar(title: Text(s.appTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.kitchenTitle, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            s.kitchenSubtitle,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _ingredientField(s),
          const SizedBox(height: 12),
          if (_selected.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final i in _selected)
                  InputChip(
                    label: Text(s.ingredient(i)),
                    onDeleted: () => setState(() => _selected.remove(i)),
                  ),
              ],
            ),
          if (unusedPicks.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(s.quickAdd, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in unusedPicks)
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: Text(s.ingredient(p)),
                    onPressed: () => _add(p),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _selected.isEmpty ? null : _findRecipes,
            icon: const Icon(Icons.search),
            label: Text(_selected.isEmpty
                ? s.addIngredientFirst
                : s.findRecipes(_selected.length)),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _loadingRandom ? null : _surpriseMe,
            icon: _loadingRandom
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.casino_outlined),
            label: Text(s.surpriseMe),
          ),
        ],
      ),
    );
  }

  Widget _ingredientField(S s) {
    return RawAutocomplete<String>(
      textEditingController: _controller,
      focusNode: _focusNode,
      optionsBuilder: (value) => suggestIngredients(
          _allIngredients, value.text,
          exclude: _selected, localNames: arabicIngredientLookup),
      onSelected: _add,
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) =>
          TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: s.ingredientLabel,
          hintText: s.ingredientHint,
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(
            tooltip: s.add,
            icon: const Icon(Icons.add_circle),
            onPressed: () => _add(controller.text),
          ),
        ),
        onSubmitted: (v) {
          _add(v);
          focusNode.requestFocus();
        },
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: AlignmentDirectional.topStart,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: 240,
              maxWidth: MediaQuery.sizeOf(context).width - 32,
            ),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in options)
                  ListTile(
                    title: Text(s.ingredient(o)),
                    // In Arabic, also show the English name the recipes use.
                    subtitle: s.ingredient(o) != o ? Text(o) : null,
                    onTap: () => onSelected(o),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
