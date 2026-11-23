import 'package:flutter/widgets.dart';

import '../services/meal_api.dart';
import 'arabic_names.dart';

/// Marks [text] as right-to-left, so Arabic sentences read correctly (with
/// numbers and punctuation in the right place) on pages that keep the
/// left-to-right layout. Uses the Unicode right-to-left isolate marks, one
/// pair per line.
String rtl(String text) =>
    text.split('\n').map((line) => '$_rli$line$_pdi').join('\n');

// Unicode "right-to-left isolate" and "pop directional isolate" marks.
final _rli = String.fromCharCode(0x2067);
final _pdi = String.fromCharCode(0x2069);

/// All text shown in the app, in English and Arabic.
///
/// Use `S.of(context).someText`. The language follows the app's locale,
/// which the user picks on the Settings page.
class S {
  const S._(this.isArabic);

  final bool isArabic;

  static S of(BuildContext context) =>
      S._(Localizations.localeOf(context).languageCode == 'ar');

  String _t(String en, String ar) => isArabic ? rtl(ar) : en;

  // App and navigation
  String get appTitle => _t('Recipe Finder', 'باحث الوصفات');
  String get navHome => _t('Home', 'الرئيسية');
  String get navRecipes => _t('Recipes', 'الوصفات');
  String get navFavorites => _t('Favorites', 'المفضلة');
  String get navSettings => _t('Settings', 'الإعدادات');

  // Home
  String get kitchenTitle => _t("What's in your kitchen?", 'ماذا يوجد في مطبخك؟');
  String get kitchenSubtitle => _t(
      'Add the ingredients you have and we will find recipes that use them.',
      'أضف المكونات المتوفرة لديك وسنجد لك وصفات تستخدمها.');
  String get ingredientLabel => _t('Ingredient', 'المكوّن');
  String get ingredientHint =>
      _t('e.g. chicken, garlic, rice', 'مثال: دجاج، ثوم، أرز');
  String get add => _t('Add', 'إضافة');
  String get quickAdd => _t('Quick add', 'إضافة سريعة');
  String get addIngredientFirst => _t('Add an ingredient first', 'أضف مكوّناً أولاً');
  String findRecipes(int n) => _t('Find recipes ($n)', 'ابحث عن وصفات ($n)');
  String get surpriseMe => _t('Surprise me', 'فاجئني');
  String unknownIngredient(String text) => _t(
      'No ingredient called "$text". Try another name.',
      'لا يوجد مكوّن باسم "$text". جرّب اسماً آخر.');

  // Results
  String get resultsTitle => _t('Recipes', 'الوصفات');
  String usesAll(int n) => _t('Uses all $n ingredients', 'تستخدم كل المكونات ($n)');
  String usesSome(int matched, int total, List<String> names) => _t(
      'Uses $matched of $total: ${names.join(', ')}',
      'تستخدم $matched من $total: ${names.map(ingredient).join('، ')}');
  String get noRecipes =>
      _t('No recipes found. Try other ingredients.', 'لم نجد وصفات. جرّب مكونات أخرى.');
  String get noneUseAll => _t(
      'No recipe uses all of them. Turn off the filter to see partial matches.',
      'لا توجد وصفة تستخدمها كلها. ألغِ الفلتر لرؤية باقي النتائج.');
  String get tryAgain => _t('Try again', 'حاول مجدداً');

  /// A friendly message for an error from the recipe service.
  String error(Object e) => e is MealApiException && e.offline
      ? _t('Could not reach the server. Check your internet connection.',
          'تعذّر الاتصال بالخادم. تحقّق من اتصالك بالإنترنت.')
      : _t('Something went wrong. Try again later.', 'حدث خطأ ما. حاول لاحقاً.');

  // Recipe details
  String get back => _t('Back', 'رجوع');
  String get addFavorite => _t('Add to favorites', 'أضف إلى المفضلة');
  String get removeFavorite => _t('Remove from favorites', 'أزل من المفضلة');
  String get ingredients => _t('Ingredients', 'المكونات');
  String get instructions => _t('Instructions', 'طريقة التحضير');
  String get watchVideo => _t('Watch video', 'شاهد الفيديو');
  String get originalRecipe => _t('Original recipe', 'الوصفة الأصلية');
  String get linkError => _t('Could not open the link', 'تعذّر فتح الرابط');
  String get recipeNotFound => _t('Recipe not found.', 'الوصفة غير موجودة.');
  String get translationNote => rtl(
      'جميع الوصفات في هذه النسخة مترجمة إلى العربية مسبقاً، وتعمل بدون إنترنت.');
  /// Shown under a translated recipe's name.
  String get translationWarning => rtl('قد تحتوي الترجمة على أخطاء بسيطة');
  String get translating => rtl('جارٍ ترجمة الوصفة…');
  String get translationQuota => rtl(
      'انتهى حد الترجمة المجاني لهذا اليوم، لذا تظهر الوصفة بالإنجليزية. حاول غداً.');
  String get translationFailed =>
      rtl('تعذّرت ترجمة الوصفة الآن، لذا تظهر بالإنجليزية.');

  // Favorites
  String get noFavorites => _t(
      'No favorites yet.\nTap the heart on a recipe to save it here.',
      'لا توجد وصفات مفضلة بعد.\nاضغط على القلب في أي وصفة لحفظها هنا.');
  String get remove => _t('Remove', 'إزالة');

  // Recipe menu
  String get menuTitle => _t('Recipe menu', 'قائمة الوصفات');
  String get shuffle => _t('Shuffle', 'خلط');
  String get pickForMe => _t('Pick one for me', 'اختر لي وصفة');

  // Settings
  String get settingsTitle => _t('Settings', 'الإعدادات');
  String get language => _t('Language', 'اللغة');
  String get theme => _t('Theme', 'المظهر');
  String get light => _t('Light', 'فاتح');
  String get dark => _t('Dark', 'داكن');
  String get system => _t('System', 'تلقائي');

  /// Ingredient name in the current language (English if no translation).
  String ingredient(String english) =>
      isArabic ? _rtlOr(arabicIngredientName(english), english) : english;

  /// Recipe category name in the current language.
  String category(String english) =>
      isArabic ? _rtlOr(arabicCategoryNames[english], english) : english;

  String _rtlOr(String? arabic, String english) =>
      arabic == null ? english : rtl(arabic);
}
