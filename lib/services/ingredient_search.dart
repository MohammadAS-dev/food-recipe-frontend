/// Picks the best autocomplete suggestions for what the user typed.
///
/// Order: exact match, then names that start with the text, then names
/// with a word that starts with it ("Cherry Tomatoes" for "toma"), then
/// names that only contain it. Shorter names come first within each group.
/// With [wordStartOnly], names that only contain the text in the middle of
/// a word ("Potatoes" for "toes") are left out.
///
/// If the text is Arabic, it is matched against [localNames] (Arabic names
/// keyed by [ingredientKey]), so "طماط" finds Tomato. The English names are
/// still what is returned.
List<String> suggestIngredients(
  List<String> all,
  String query, {
  Iterable<String> exclude = const [],
  int limit = 8,
  bool wordStartOnly = false,
  Map<String, String> localNames = const {},
}) {
  final arabic = isArabicText(query);
  final q = arabic ? normalizeArabic(query.trim()) : query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  final excluded = exclude.map(ingredientKey).toSet();

  // The text each ingredient is matched against.
  String label(String name) => arabic
      ? normalizeArabic(localNames[ingredientKey(name)] ?? '')
      : name.toLowerCase();

  int rank(String name) {
    final n = label(name);
    if (n == q) return 0;
    if (n.startsWith(q)) return 1;
    if (n.split(RegExp(r'[\s\-]+')).any((w) => w.startsWith(q))) return 2;
    return 3;
  }

  final matches = all
      .where((i) =>
          label(i).contains(q) &&
          !excluded.contains(ingredientKey(i)) &&
          (!wordStartOnly || rank(i) <= 2))
      .toList()
    ..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      final byLength = a.length.compareTo(b.length);
      return byLength != 0 ? byLength : a.compareTo(b);
    });

  // Show "Tomato" and "Tomatoes" only once (the first, shorter one).
  final seen = <String>{};
  return matches.where((m) => seen.add(ingredientKey(m))).take(limit).toList();
}

/// True if [text] contains Arabic letters.
bool isArabicText(String text) => RegExp(r'[؀-ۿ]').hasMatch(text);

/// Makes Arabic spelling variants match: أ/إ/آ → ا, ة → ه, ى → ي, and
/// removes short-vowel marks.
String normalizeArabic(String text) => text
    .replaceAll(RegExp(r'[ً-ْـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

/// A key that is the same for singular and plural names, so "Tomato" and
/// "Tomatoes" (or "Cherry" and "Cherries") count as one ingredient.
String ingredientKey(String name) => name
    .trim()
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .map(_singular)
    .join(' ');

String _singular(String w) {
  if (w.length > 4 && w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
  if (w.length > 3 && w.endsWith('oes')) return w.substring(0, w.length - 2);
  if (w.length > 3 && RegExp(r'(s|x|z|ch|sh)es$').hasMatch(w)) {
    return w.substring(0, w.length - 2);
  }
  if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss') && !w.endsWith('us')) {
    return w.substring(0, w.length - 1);
  }
  return w;
}

/// Every spelling of [name] that TheMealDB knows ("Tomato" -> Tomato,
/// Tomatoes), so a search finds recipes that use either one.
List<String> ingredientVariants(List<String> all, String name) {
  final key = ingredientKey(name);
  final found = all.where((i) => ingredientKey(i) == key).toList();
  return found.isEmpty ? [name] : found;
}
