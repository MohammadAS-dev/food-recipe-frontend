import '../services/bundled_translations.dart';
import '../services/ingredient_search.dart';

/// Arabic names for common ingredients, keyed by [ingredientKey], so the
/// app can show "طماطم" for Tomato/Tomatoes and accept Arabic typing.
/// TheMealDB itself is English only.
const Map<String, String> arabicIngredientNames = {
  'chicken': 'دجاج',
  'chicken breast': 'صدر دجاج',
  'chicken thigh': 'فخذ دجاج',
  'egg': 'بيض',
  'rice': 'أرز',
  'tomato': 'طماطم',
  'garlic': 'ثوم',
  'onion': 'بصل',
  'red onion': 'بصل أحمر',
  'potato': 'بطاطا',
  'beef': 'لحم بقر',
  'minced beef': 'لحم مفروم',
  'lamb': 'لحم غنم',
  'milk': 'حليب',
  'butter': 'زبدة',
  'cheese': 'جبن',
  'flour': 'طحين',
  'plain flour': 'طحين عادي',
  'sugar': 'سكر',
  'salt': 'ملح',
  'black pepper': 'فلفل أسود',
  'olive oil': 'زيت زيتون',
  'vegetable oil': 'زيت نباتي',
  'lemon': 'ليمون',
  'lemon juice': 'عصير ليمون',
  'carrot': 'جزر',
  'cucumber': 'خيار',
  'lettuce': 'خس',
  'parsley': 'بقدونس',
  'mint': 'نعناع',
  'coriander': 'كزبرة',
  'cumin': 'كمون',
  'cinnamon': 'قرفة',
  'honey': 'عسل',
  'yogurt': 'لبن زبادي',
  'chickpea': 'حمص',
  'lentil': 'عدس',
  'mushroom': 'فطر',
  'spinach': 'سبانخ',
  'aubergine': 'باذنجان',
  'courgette': 'كوسا',
  'red pepper': 'فلفل أحمر',
  'green pepper': 'فلفل أخضر',
  'bread': 'خبز',
  'pasta': 'معكرونة',
  'salmon': 'سلمون',
  'prawn': 'روبيان',
  'tuna': 'تونة',
  'apple': 'تفاح',
  'banana': 'موز',
  'orange': 'برتقال',
  'strawberry': 'فراولة',
  'chocolate': 'شوكولاتة',
  'double cream': 'كريمة',
  'water': 'ماء',
  'ginger': 'زنجبيل',
  'paprika': 'بابريكا',
  'turmeric': 'كركم',
  'vinegar': 'خل',
  'kidney bean': 'فاصولياء حمراء',
  'pea': 'بازلاء',
  'sweetcorn': 'ذرة حلوة',
  'oat': 'شوفان',
  // Ingredients used by the sample recipes.
  'tahini': 'طحينة',
  'bulgur': 'برغل',
  'radish': 'فجل',
  'pita bread': 'خبز عربي',
  'sumac': 'سماق',
  'baking soda': 'بيكربونات الصوديوم',
  'allspice': 'بهار حلو',
  'yeast': 'خميرة',
  "za'atar": 'زعتر',
  'kataifi pastry': 'عجينة الكنافة',
  'orange blossom water': 'ماء الزهر',
  'pistachio': 'فستق حلبي',
  'rose water': 'ماء الورد',
  'spaghetti': 'سباغيتي',
  'chopped tomato': 'طماطم مقطعة',
  'parmesan': 'جبن بارميزان',
  'tomato sauce': 'صلصة طماطم',
  'mozzarella': 'جبن موتزاريلا',
  'basil': 'ريحان',
  'penne': 'معكرونة بيني',
  'curry powder': 'مسحوق الكاري',
  'coconut milk': 'حليب جوز الهند',
  'burger bun': 'خبز البرغر',
  'baking powder': 'بيكنج باودر',
  'spring onion': 'بصل أخضر',
  'soy sauce': 'صلصة الصويا',
  'mayonnaise': 'مايونيز',
  'cocoa': 'كاكاو',
  'vanilla': 'فانيليا',
  'cardamom': 'هيل',
};

/// Arabic names for TheMealDB recipe categories.
const Map<String, String> arabicCategoryNames = {
  'Beef': 'لحم بقر',
  'Breakfast': 'فطور',
  'Chicken': 'دجاج',
  'Dessert': 'حلويات',
  'Goat': 'لحم ماعز',
  'Lamb': 'لحم غنم',
  'Miscellaneous': 'متنوع',
  'Pasta': 'معكرونة',
  'Pork': 'لحم خنزير',
  'Seafood': 'مأكولات بحرية',
  'Side': 'أطباق جانبية',
  'Starter': 'مقبلات',
  'Vegan': 'نباتي صرف',
  'Vegetarian': 'نباتي',
};

/// Our own Arabic name first; otherwise the one from the translations
/// shipped with the app.
String? arabicIngredientName(String english) =>
    arabicIngredientNames[ingredientKey(english)] ??
    BundledTranslations.current.ingredient(english);

Map<String, String>? _lookup;
BundledTranslations? _lookupFor;

/// Arabic names for every known ingredient, keyed by [ingredientKey], for
/// Arabic typing in the ingredient search ("بازلاء" finds Peas).
Map<String, String> get arabicIngredientLookup {
  final bundle = BundledTranslations.current;
  if (_lookup == null || !identical(_lookupFor, bundle)) {
    _lookupFor = bundle;
    _lookup = {
      for (final e in bundle.ingredients.entries) ingredientKey(e.key): e.value,
      ...arabicIngredientNames, // our own names win
    };
  }
  return _lookup!;
}
