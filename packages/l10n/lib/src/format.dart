import 'package:gys_l10n/src/generated/app_localizations.dart';

/// Indian formatting for money, dates and times, in the user's language.
///
/// Rules (CLAUDE.md): money is integer paise; instants are UTC and shown
/// in IST; digits stay Latin in every language (they are what customers
/// type and what shops print on bills).
class GysFormat {
  const new(this.l10n);

  final AppLocalizations l10n;

  String get _lang => l10n.localeName;

  // ---- Money -------------------------------------------------------------

  /// Indian digit grouping: 1234567 → "12,34,567".
  static String indianGrouping(int n) {
    final negative = n < 0;
    final digits = n.abs().toString();
    if (digits.length <= 3) return negative ? '-$digits' : digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final pairs = <String>[];
    while (rest.length > 2) {
      pairs.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) pairs.insert(0, rest);
    final grouped = '${pairs.join(',')},$last3';
    return negative ? '-$grouped' : grouped;
  }

  /// ₹ from paise. Whole rupees unless the amount has paise or
  /// [alwaysShowPaise]: 45000 → "₹450", 4550 → "₹45.50",
  /// 12345600 → "₹1,23,456". Negative amounts read "−₹450".
  static String rupees(int paise, {bool alwaysShowPaise = false}) {
    final negative = paise < 0;
    final abs = paise.abs();
    final whole = indianGrouping(abs ~/ 100);
    final p = abs % 100;
    final body = p == 0 && !alwaysShowPaise ? whole : '$whole.${p.toString().padLeft(2, '0')}';
    return '${negative ? '−' : ''}₹$body';
  }

  /// "from ₹450" / "₹450ରୁ" / "₹450 से".
  String fromPrice(int paise) => l10n.fromPrice(rupees(paise));

  /// "₹80/kg".
  String perKg(int paise) => l10n.perKg(rupees(paise));

  /// "350 m", "2.4 km", "12 km" (one decimal under 10 km).
  String distance(int metres) {
    if (metres < 1000) return l10n.distanceM(((metres / 50).round() * 50).clamp(50, 950).toString());
    final km = metres / 1000;
    return l10n.distanceKm(km < 10 ? km.toStringAsFixed(1) : km.round().toString());
  }

  // ---- Dates and times (IST) -----------------------------------------------

  /// India has one zone and no daylight saving: IST is always UTC+05:30.
  static const istOffset = Duration(hours: 5, minutes: 30);

  /// The IST wall-clock reading of [instant], as a UTC-flagged DateTime so
  /// the device's own time zone never leaks in.
  static DateTime toIst(DateTime instant) => instant.toUtc().add(istOffset);

  /// "Today", "Tomorrow", "Fri, 12 Dec", or "Fri, 12 Dec 2027" outside the
  /// current year. Days are compared in IST.
  String day(DateTime instant, {DateTime? now}) {
    final d = toIst(instant);
    final n = toIst(now ?? DateTime.now());
    final dDay = DateTime.utc(d.year, d.month, d.day);
    final nDay = DateTime.utc(n.year, n.month, n.day);
    final diff = dDay.difference(nDay).inDays;
    if (diff == 0) return l10n.today;
    if (diff == 1) return l10n.tomorrow;
    final names = _names[_lang] ?? _names['en']!;
    final weekday = names.weekdays[d.weekday - 1];
    final month = names.months[d.month - 1];
    final year = d.year == n.year ? '' : ' ${d.year}';
    return '$weekday, ${d.day} $month$year';
  }

  /// "Ready today", "Ready tomorrow", else "Ready by Fri, 12 Dec".
  String readyBy(DateTime instant, {DateTime? now}) {
    final d = day(instant, now: now);
    if (d == l10n.today) return l10n.readyToday;
    if (d == l10n.tomorrow) return l10n.readyTomorrow;
    return l10n.readyBy(d);
  }

  /// 12-hour clock in IST. English: "6:05 PM". Odia/Hindi put the part of
  /// the day first, as people say it: "ସନ୍ଧ୍ୟା 6:05", "शाम 6:05".
  String time(DateTime instant) {
    final t = toIst(instant);
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final hm = '$h12:${t.minute.toString().padLeft(2, '0')}';
    final names = _names[_lang];
    if (names == null || names.dayParts == null) return '$hm ${t.hour < 12 ? 'AM' : 'PM'}';
    final parts = names.dayParts!;
    final part = switch (t.hour) {
      >= 4 && < 12 => parts[0], // morning
      >= 12 && < 16 => parts[1], // afternoon
      >= 16 && < 20 => parts[2], // evening
      _ => parts[3], // night
    };
    return '$part $hm';
  }

  /// A wall-clock reading, [minuteOfDay] minutes after midnight IST:
  /// 630 → "10:30 AM" / "ସକାଳ 10:30".
  String clock(int minuteOfDay) => time(DateTime.utc(2000).add(Duration(minutes: minuteOfDay)).subtract(istOffset));

  /// A calendar date (no time of day), like [day]: "Today", "Fri, 12 Dec".
  String date(DateTime date, {DateTime? now}) => day(_noonIst(date), now: now);

  /// A calendar date, like [readyBy]: "Ready by Fri, 12 Dec".
  String readyByDate(DateTime date, {DateTime? now}) => readyBy(_noonIst(date), now: now);

  /// Short weekday name, ISO numbering (1 = Monday): "Mon", "ସୋମ".
  String weekday(int isoWeekday) => (_names[_lang] ?? _names['en']!).weekdays[isoWeekday - 1];

  /// Full weekday name: "Monday", "ସୋମବାର".
  String weekdayLong(int isoWeekday) => (_names[_lang] ?? _names['en']!).weekdaysLong[isoWeekday - 1];

  static DateTime _noonIst(DateTime date) => DateTime.utc(date.year, date.month, date.day, 12).subtract(istOffset);

  /// A month: "Dec 2026" (a calendar date anywhere in it).
  String monthYear(DateTime date) => '${(_names[_lang] ?? _names['en']!).months[date.month - 1]} ${date.year}';

  /// "Mon, 1 Dec · 6:05 PM".
  String dayTime(DateTime instant, {DateTime? now}) => '${day(instant, now: now)} · ${time(instant)}';
}

class _Names {
  const new(this.weekdays, this.months, this.weekdaysLong, [this.dayParts]);

  final List<String> weekdays;
  final List<String> weekdaysLong;
  final List<String> months;

  /// Morning, afternoon, evening, night.
  final List<String>? dayParts;
}

// TODO(l10n-review): Odia and Hindi names are machine drafts.
const _names = <String, _Names>{
  'en': _Names(
    ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
    ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  ),
  'or': _Names(
    ['ସୋମ', 'ମଙ୍ଗଳ', 'ବୁଧ', 'ଗୁରୁ', 'ଶୁକ୍ର', 'ଶନି', 'ରବି'],
    ['ଜାନୁ.', 'ଫେବ୍ରୁ.', 'ମାର୍ଚ୍ଚ', 'ଅପ୍ରେଲ', 'ମଇ', 'ଜୁନ', 'ଜୁଲାଇ', 'ଅଗ.', 'ସେପ୍ଟେ.', 'ଅକ୍ଟୋ.', 'ନଭେ.', 'ଡିସେ.'],
    ['ସୋମବାର', 'ମଙ୍ଗଳବାର', 'ବୁଧବାର', 'ଗୁରୁବାର', 'ଶୁକ୍ରବାର', 'ଶନିବାର', 'ରବିବାର'],
    ['ସକାଳ', 'ଦିନ', 'ସନ୍ଧ୍ୟା', 'ରାତି'],
  ),
  'hi': _Names(
    ['सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि', 'रवि'],
    ['जन.', 'फ़र.', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुलाई', 'अग.', 'सित.', 'अक्टू.', 'नवं.', 'दिस.'],
    ['सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार'],
    ['सुबह', 'दोपहर', 'शाम', 'रात'],
  ),
};

/// Each language a shop can speak, in its own script (the same everywhere,
/// so not translated). Keys match `partners.languages`.
const languageEndonyms = {
  'or': 'ଓଡ଼ିଆ',
  'hi': 'हिन्दी',
  'en': 'English',
  'bn': 'বাংলা',
  'te': 'తెలుగు',
  'ta': 'தமிழ்',
  'kn': 'ಕನ್ನಡ',
  'ml': 'മലയാളം',
  'mr': 'मराठी',
  'gu': 'ગુજરાતી',
  'pa': 'ਪੰਜਾਬੀ',
  'ur': 'اردو',
  'as': 'অসমীয়া',
};
