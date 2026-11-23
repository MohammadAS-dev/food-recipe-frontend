import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../models/meal.dart';
import '../services/favorites_store.dart';
import '../services/meal_api.dart';
import '../services/recipe_translation.dart';
import '../services/translator.dart';
import '../widgets/meal_image.dart';

/// Full recipe: photo, ingredients (with the ones you have ticked), steps.
class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({
    super.key,
    required this.api,
    required this.summary,
    this.userIngredients = const [],
    this.preloaded,
    RecipeTranslationService? translation,
  }) : _translation = translation;

  final MealApi api;
  final MealSummary summary;
  final List<String> userIngredients;
  final Meal? preloaded;
  final RecipeTranslationService? _translation;

  /// Translates the recipe when the app is in Arabic.
  RecipeTranslationService get translation =>
      _translation ?? RecipeTranslationService.instance;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  static const _photoHeight = 260.0;

  late Future<Meal?> _future;
  Future<TranslatedRecipe>? _translation;
  final _scroll = ScrollController();
  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    _future = widget.preloaded != null
        ? Future.value(widget.preloaded)
        : widget.api.lookup(widget.summary.id);
    // Show the recipe name in the top bar once the photo has scrolled away.
    _scroll.addListener(() {
      final collapsed = _scroll.offset > _photoHeight - kToolbarHeight - 24;
      if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _userHas(String ingredient) {
    final b = ingredient.toLowerCase();
    return widget.userIngredients.any((u) {
      final a = u.toLowerCase();
      return a.contains(b) || b.contains(a);
    });
  }

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.of(context).linkError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = FavoritesStore.instance;
    final s = S.of(context);
    // The only page that switches to right-to-left in Arabic.
    return Directionality(
      textDirection: s.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverAppBar(
            expandedHeight: _photoHeight,
            pinned: true,
            // A filled circle keeps the back button visible on light photos.
            leading: Center(
              child: IconButton.filledTonal(
                tooltip: s.back,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
            title: AnimatedOpacity(
              opacity: _collapsed ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Text(
                widget.summary.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            actions: [
              ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  final fav = store.contains(widget.summary.id);
                  return IconButton.filledTonal(
                    tooltip: fav ? s.removeFavorite : s.addFavorite,
                    icon: Icon(fav ? Icons.favorite : Icons.favorite_outline),
                    onPressed: () => store.toggle(widget.summary),
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: MealImage(widget.summary.thumbnail),
            ),
          ),
          SliverToBoxAdapter(
            child: FutureBuilder<Meal?>(
              future: _future,
              builder: (context, snap) {
                final title = Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
                  child: Text(widget.summary.name,
                      style: Theme.of(context).textTheme.headlineSmall),
                );
                if (snap.connectionState != ConnectionState.done) {
                  return Column(children: [
                    title,
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  ]);
                }
                final meal = snap.data;
                if (snap.hasError || meal == null) {
                  return Column(children: [
                    title,
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(snap.hasError
                          ? s.error(snap.error!)
                          : s.recipeNotFound),
                    ),
                  ]);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, _body(meal, s)],
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }

  /// In Arabic, the recipe text is translated (once, then saved).
  Future<TranslatedRecipe> _translationOf(Meal meal) =>
      _translation ??= widget.translation.toArabic(meal);

  void _retryTranslation(Meal meal) => setState(() {
        _translation = widget.translation.toArabic(meal);
      });

  Widget _body(Meal meal, S s) {
    if (!s.isArabic) return _content(meal, s, null);
    return FutureBuilder<TranslatedRecipe>(
      future: _translationOf(meal),
      builder: (context, snap) {
        final theme = Theme.of(context);
        final muted = theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
        final Widget status;
        if (snap.connectionState != ConnectionState.done) {
          status = Row(children: [
            const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 8),
            Text(s.translating, style: muted),
          ]);
        } else if (snap.hasError) {
          final e = snap.error;
          status = Row(children: [
            Icon(Icons.translate, size: 18, color: theme.colorScheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                e is TranslationException && e.quotaReached
                    ? s.translationQuota
                    : s.translationFailed,
                style: muted,
              ),
            ),
            TextButton(
                onPressed: () => _retryTranslation(meal),
                child: Text(s.tryAgain)),
          ]);
        } else {
          status = Text(s.translationWarning, style: muted);
        }
        return _content(meal, s, snap.data, status: status);
      },
    );
  }

  /// The recipe text, in Arabic when [tr] is given, otherwise in English.
  Widget _content(Meal meal, S s, TranslatedRecipe? tr, {Widget? status}) {
    final theme = Theme.of(context);
    final steps = tr?.steps ?? recipeSteps(meal);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tr != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(tr.name,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(color: theme.colorScheme.primary)),
            ),
          if (status != null)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: status),
          Wrap(spacing: 8, children: [
            if (meal.category.isNotEmpty)
              Chip(
                  avatar: const Icon(Icons.category_outlined, size: 18),
                  label: Text(s.category(meal.category))),
            if (meal.area.isNotEmpty)
              Chip(avatar: const Icon(Icons.public, size: 18), label: Text(meal.area)),
          ]),
          const SizedBox(height: 16),
          Text(s.ingredients, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (var i = 0; i < meal.ingredients.length; i++)
            _ingredientRow(meal.ingredients[i], s, theme,
                arabicName: tr?.ingredients[i], arabicMeasure: tr?.measures[i]),
          const SizedBox(height: 16),
          Text(s.instructions, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          // Arabic steps read right-to-left; English steps left-to-right.
          Directionality(
            textDirection: tr != null ? TextDirection.rtl : TextDirection.ltr,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final step in steps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(step, style: theme.textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (meal.youtubeUrl != null)
              FilledButton.icon(
                onPressed: () => _open(meal.youtubeUrl!),
                icon: const Icon(Icons.play_circle_outline),
                label: Text(s.watchVideo),
              ),
            if (meal.sourceUrl != null)
              OutlinedButton.icon(
                onPressed: () => _open(meal.sourceUrl!),
                icon: const Icon(Icons.open_in_new),
                label: Text(s.originalRecipe),
              ),
          ]),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _ingredientRow(IngredientLine line, S s, ThemeData theme,
      {String? arabicName, String? arabicMeasure}) {
    final name = arabicName ?? s.ingredient(line.name);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: _userHas(line.name)
          ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
          : const Icon(Icons.circle_outlined),
      title: Text(name),
      // In Arabic, keep the English name under the translation.
      subtitle: name != line.name ? Text(line.name) : null,
      trailing: _measure(line.measure, arabicMeasure, theme),
    );
  }

  /// The amount; when translated, the original English is shown under it.
  Widget _measure(String original, String? arabic, ThemeData theme) {
    // English amounts ("1 1/2 tsp") keep their left-to-right order.
    final english = Text(original,
        textDirection: TextDirection.ltr, style: theme.textTheme.bodySmall);
    if (arabic == null || arabic == original) return english;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(arabic, style: theme.textTheme.bodySmall),
        Text(
          original,
          textDirection: TextDirection.ltr,
          style: theme.textTheme.labelSmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
