class TranslationException implements Exception {
  TranslationException(this.message, {this.quotaReached = false});

  final String message;

  /// True when the free daily limit of a translation service is used up.
  final bool quotaReached;

  @override
  String toString() => message;
}

/// Translates text. This front-end-only version ships all recipes already
/// translated (lib/data/dummy_recipes.dart), so no online service is used.
/// An online translator can be added later by implementing this class.
abstract class Translator {
  /// Returns one translation per text, in the same order.
  Future<List<String>> translate(List<String> texts,
      {String from = 'en', String to = 'ar'});
}

/// The default here: no internet, so anything not already translated stays
/// in English (the screens show a short message).
class OfflineTranslator implements Translator {
  const OfflineTranslator();

  @override
  Future<List<String>> translate(List<String> texts,
          {String from = 'en', String to = 'ar'}) async =>
      throw TranslationException('This version has no online translation.');
}
