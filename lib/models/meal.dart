/// A short version of a meal, as returned by the search/filter endpoints.
class MealSummary {
  final String id;
  final String name;
  final String thumbnail;

  const MealSummary({
    required this.id,
    required this.name,
    required this.thumbnail,
  });

  factory MealSummary.fromJson(Map<String, dynamic> json) => MealSummary(
        id: json['idMeal'] as String,
        name: json['strMeal'] as String,
        thumbnail: (json['strMealThumb'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'idMeal': id,
        'strMeal': name,
        'strMealThumb': thumbnail,
      };
}

/// One line of a recipe's ingredient list, e.g. "Garlic — 2 cloves".
class IngredientLine {
  final String name;
  final String measure;

  const IngredientLine({required this.name, required this.measure});
}

/// The full recipe, as returned by the lookup endpoint.
class Meal {
  final MealSummary summary;
  final String category;
  final String area;
  final String instructions;
  final String? youtubeUrl;
  final String? sourceUrl;
  final List<IngredientLine> ingredients;

  const Meal({
    required this.summary,
    required this.category,
    required this.area,
    required this.instructions,
    required this.ingredients,
    this.youtubeUrl,
    this.sourceUrl,
  });

  String get id => summary.id;
  String get name => summary.name;

  factory Meal.fromJson(Map<String, dynamic> json) {
    // TheMealDB stores ingredients as strIngredient1..20 / strMeasure1..20.
    final lines = <IngredientLine>[];
    for (var i = 1; i <= 20; i++) {
      final name = _text(json['strIngredient$i']);
      if (name == null) continue;
      lines.add(IngredientLine(
        name: name,
        measure: _text(json['strMeasure$i']) ?? '',
      ));
    }

    return Meal(
      summary: MealSummary.fromJson(json),
      category: _text(json['strCategory']) ?? '',
      area: _text(json['strArea']) ?? '',
      instructions: _text(json['strInstructions']) ?? '',
      youtubeUrl: _text(json['strYoutube']),
      sourceUrl: _text(json['strSource']),
      ingredients: lines,
    );
  }

  static String? _text(Object? value) {
    final s = (value as String?)?.trim();
    return (s == null || s.isEmpty) ? null : s;
  }
}

/// A search result plus which of the user's ingredients it uses.
class RankedMeal {
  final MealSummary meal;
  final List<String> matched;

  const RankedMeal({required this.meal, required this.matched});
}
