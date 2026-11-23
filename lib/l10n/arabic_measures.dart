/// Translates recipe amounts like "1 1/2 tsp" into natural Arabic
/// ("ملعقة ونصف وسط", "ثلاث ملاعق وسط") without the online translator.
///
/// Numbers are written as Arabic words: one/two use the unit's own forms
/// (ملعقة، ملعقتان), 3–10 are words that agree with the unit (ثلاث ملاعق،
/// ثلاثة أكواب), halves and quarters are words (نصف، ربع). Numbers above 10
/// use Arabic digits (١٢ ملعقة، ٤٠٠ غرام).
library;

class _Unit {
  const _Unit(this.one, this.two, this.many,
      {this.feminine = false, this.adj = '', this.adjTwo, this.adjMany});

  final String one; // ملعقة
  final String two; // ملعقتان
  final String many; // ملاعق
  final bool feminine; // ملعقة is feminine, كوب is masculine
  final String adj; // وسط / كبيرة
  final String? adjTwo; // كبيرتان
  final String? adjMany;

  String _a(String? a) => (a ?? adj).isEmpty ? '' : ' ${a ?? adj}';
  String get adjOne => _a(adj);
  String get adj2 => _a(adjTwo);
  String get adjN => _a(adjMany);
}

const _teaspoon =
    _Unit('ملعقة', 'ملعقتان', 'ملاعق', feminine: true, adj: 'وسط');
const _tablespoon = _Unit('ملعقة', 'ملعقتان', 'ملاعق',
    feminine: true, adj: 'كبيرة', adjTwo: 'كبيرتان', adjMany: 'كبيرة');
const _cup = _Unit('كوب', 'كوبان', 'أكواب');
const _clove = _Unit('فص', 'فصان', 'فصوص');
const _pinch = _Unit('رشة', 'رشتان', 'رشات', feminine: true);
const _slice = _Unit('شريحة', 'شريحتان', 'شرائح', feminine: true);
const _can = _Unit('علبة', 'علبتان', 'علب', feminine: true);
const _handful = _Unit('حفنة', 'حفنتان', 'حفنات', feminine: true);
const _litre = _Unit('لتر', 'لتران', 'لترات');

/// Units written after the number as they are ("ثلاثة كيلوغرام").
const _plainUnits = {
  'g': 'غرام', 'gr': 'غرام', 'gram': 'غرام', 'grams': 'غرام',
  'kg': 'كيلوغرام', 'kilogram': 'كيلوغرام', 'kilograms': 'كيلوغرام',
  'ml': 'مل', 'millilitre': 'مل', 'milliliter': 'مل', 'millilitres': 'مل',
  'milliliters': 'مل',
  'oz': 'أونصة', 'ounce': 'أونصة', 'ounces': 'أونصة',
  'lb': 'رطل', 'lbs': 'رطل', 'pound': 'رطل', 'pounds': 'رطل',
};

const _units = {
  'tsp': _teaspoon, 'tsps': _teaspoon, 'teaspoon': _teaspoon,
  'teaspoons': _teaspoon, 't': _teaspoon,
  'tbsp': _tablespoon, 'tbsps': _tablespoon, 'tbs': _tablespoon,
  'tblsp': _tablespoon, 'tbls': _tablespoon, 'tablespoon': _tablespoon,
  'tablespoons': _tablespoon,
  'cup': _cup, 'cups': _cup, 'c': _cup,
  'clove': _clove, 'cloves': _clove,
  'pinch': _pinch, 'pinches': _pinch,
  'slice': _slice, 'slices': _slice,
  'can': _can, 'cans': _can, 'tin': _can, 'tins': _can,
  'handful': _handful, 'handfuls': _handful,
  'l': _litre, 'litre': _litre, 'liter': _litre, 'litres': _litre,
  'liters': _litre,
};

const _unicodeFractions = {
  '½': '1/2', '¼': '1/4', '¾': '3/4', '⅓': '1/3', '⅔': '2/3', '⅛': '1/8',
};

const _fractionWords = {
  '1/2': 'نصف', '1/4': 'ربع', '3/4': 'ثلاثة أرباع', '1/3': 'ثلث',
  '2/3': 'ثلثا', '1/8': 'ثُمن',
};

/// Counting words for 1–10. [_masc] is used alone and with masculine
/// nouns (ثلاثة أكواب); [_fem] with feminine nouns (ثلاث ملاعق).
const _masc = [
  '', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'ثمانية',
  'تسعة', 'عشرة',
];
const _fem = [
  '', 'واحدة', 'اثنتان', 'ثلاث', 'أربع', 'خمس', 'ست', 'سبع', 'ثماني', 'تسع',
  'عشر',
];

/// The number word for counting [n] (1–10) items of a noun. In Arabic,
/// 3–10 take the opposite gender: ثلاث ملاعق، ثلاثة أكواب.
String _countWord(int n, {required bool feminineNoun}) =>
    feminineNoun ? _fem[n] : _masc[n];

/// Arabic digits for numbers above 10: 400 -> ٤٠٠.
String _arabicDigits(String s) => s.replaceAllMapped(
    RegExp(r'\d'), (m) => String.fromCharCode(0x0660 + int.parse(m[0]!)));

/// The result of reading an amount: the Arabic for the number and unit,
/// and any words after them ("chopped") that still need translating.
class ArabicMeasure {
  const ArabicMeasure(this.arabic, this.rest);
  final String arabic;
  final String rest;
}

final _pattern = RegExp(
  r'^\s*'
  r'(\d+\s+\d+/\d+|\d+/\d+|\d+(?:\.\d+)?(?:\s*-\s*\d+(?:\.\d+)?)?)?'
  r'\s*([a-zA-Z]+)\.?'
  r'(?:\s+(.*))?\s*$',
);

/// Reads amounts like "1 1/2 tsp", "2 tbs chopped", "200g", "Pinch",
/// "1 1/2". Returns null when there is no known unit (the online
/// translator then handles it). "To taste" becomes "حسب الرغبة".
ArabicMeasure? translateMeasure(String measure) {
  var m = measure.trim();
  if (m.isEmpty) return null;
  if (RegExp(r'^to taste$', caseSensitive: false).hasMatch(m)) {
    return const ArabicMeasure('حسب الرغبة', '');
  }
  _unicodeFractions.forEach((k, v) {
    // "1½" -> "1 1/2", "½" -> "1/2"
    m = m.replaceAllMapped(RegExp('(\\d)?$k'),
        (x) => x.group(1) == null ? v : '${x.group(1)} $v');
  });

  // A number with no unit: "1 1/2" -> "واحد و نصف", "2" -> "اثنان".
  final onlyNumber = m.replaceAll(RegExp(r'\s+'), ' ');
  final parsed = _parse(onlyNumber);
  if (parsed != null) return ArabicMeasure(_numberAlone(parsed), '');

  final match = _pattern.firstMatch(m);
  if (match == null) return null;
  final qty = match.group(1)?.trim();
  final unitWord = match.group(2)!.toLowerCase();
  final rest = (match.group(3) ?? '').trim();

  final plain = _plainUnits[unitWord];
  if (plain != null) {
    if (qty == null) return null;
    return ArabicMeasure(_withPlainUnit(qty, plain), rest);
  }
  final unit = _units[unitWord];
  if (unit == null) return null;
  // A lone "t" or "c" without a number is probably a word, not a unit.
  if (qty == null && unitWord.length == 1) return null;
  return ArabicMeasure(_withUnit(qty, unit), rest);
}

/// (whole number, fraction) for "1 1/2", "1/2", "2", "1.5".
(int, String?)? _parse(String qty) {
  final mixed = RegExp(r'^(\d+)\s+(\d+/\d+)$').firstMatch(qty);
  if (mixed != null) return (int.parse(mixed.group(1)!), mixed.group(2));
  if (RegExp(r'^\d+/\d+$').hasMatch(qty)) return (0, qty);
  if (RegExp(r'^\d+$').hasMatch(qty)) return (int.parse(qty), null);
  final dec = RegExp(r'^(\d+)\.5$').firstMatch(qty);
  if (dec != null) return (int.parse(dec.group(1)!), '1/2');
  return null;
}

String _wholeAlone(int n) => n >= 1 && n <= 10 ? _masc[n] : _arabicDigits('$n');

/// A number with no unit, as the user asked: "واحد و نصف".
String _numberAlone((int, String?) p) {
  final (whole, frac) = p;
  final fracWord = frac == null ? null : _fractionWords[frac];
  if (frac != null && fracWord == null) {
    return _arabicDigits(whole == 0 ? frac : '$whole $frac');
  }
  if (whole == 0) return fracWord!;
  if (fracWord == null) return _wholeAlone(whole);
  return '${_wholeAlone(whole)} و $fracWord';
}

/// "من ست إلى ثماني" for a range like "6-8"; null if [qty] is not a range.
String? _range(String qty, {required bool feminineNoun}) {
  final r = RegExp(r'^(\d+)\s*-\s*(\d+)$').firstMatch(qty);
  if (r == null) return null;
  String word(int n) => n >= 1 && n <= 10
      ? (n == 2
          ? (feminineNoun ? 'اثنتين' : 'اثنين')
          : _countWord(n, feminineNoun: feminineNoun))
      : _arabicDigits('$n');
  return 'من ${word(int.parse(r[1]!))} إلى ${word(int.parse(r[2]!))}';
}

String _withPlainUnit(String qty, String unit) {
  final range = _range(qty, feminineNoun: false);
  if (range != null) return '$range $unit';
  final p = _parse(qty);
  if (p == null) return '${_arabicDigits(qty)} $unit';
  final (whole, frac) = p;
  final fracWord = frac == null ? null : _fractionWords[frac];
  if (whole == 0 && fracWord != null) return '$fracWord $unit';
  if (whole == 1 && frac == null) return '$unit واحد';
  if (whole == 1 && fracWord != null) return '$unit و$fracWord';
  final number = whole <= 10 ? _masc[whole] : _arabicDigits('$whole');
  return fracWord == null ? '$number $unit' : '$number و$fracWord $unit';
}

String _withUnit(String? qty, _Unit u) {
  if (qty == null) return '${u.one}${u.adjOne}';
  final p = _parse(qty);
  if (p == null) {
    // Ranges: "من ست إلى ثماني شرائح", "من واحدة إلى اثنتين ملعقة كبيرة".
    final range = _range(qty, feminineNoun: u.feminine);
    final upper = int.tryParse(qty.split('-').last.trim());
    if (range != null && upper != null && upper >= 3 && upper <= 10) {
      return '$range ${u.many}${u.adjN}';
    }
    return '${range ?? _arabicDigits(qty)} ${u.one}${u.adjOne}';
  }
  final (whole, frac) = p;

  if (whole == 0 && frac != null) {
    final word = _fractionWords[frac];
    return '${word ?? _arabicDigits(frac)} ${u.one}${u.adjOne}';
  }

  // "ونصف" / "وربع" / "وثلاثة أرباع" after the counted unit.
  final extra = switch (frac) {
    null => '',
    '1/2' => ' ونصف',
    '1/4' => ' وربع',
    '3/4' => ' وثلاثة أرباع',
    '1/3' => ' وثلث',
    _ => ' و${_arabicDigits(frac)}',
  };

  if (whole == 1) return '${u.one}$extra${u.adjOne}';
  if (whole == 2) return '${u.two}$extra${u.adj2}';
  if (whole <= 10) {
    final word = _countWord(whole, feminineNoun: u.feminine);
    return '$word ${u.many}$extra${u.adjN}';
  }
  return '${_arabicDigits('$whole')} ${u.one}$extra${u.adjOne}';
}
