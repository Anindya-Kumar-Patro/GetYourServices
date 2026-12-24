import 'package:gys_l10n/gys_l10n.dart';

/// "45 min", "1 hour", "1 h 45 min": how long a salon service takes.
String durationText(AppLocalizations l, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l.minutesShort(m);
  return m == 0 ? l.hoursShort(h) : l.hoursMinutesShort(h, m);
}

/// Women / Men / Unisex for a salon service's `audience`.
String audienceText(AppLocalizations l, String code) => switch (code) {
  'women' => l.serveWomen,
  'men' => l.serveMen,
  _ => l.audienceUnisex,
};

/// Hair salon / Beauty parlour; null = a tailor or laundry.
String shopKindText(AppLocalizations l, String? kind) => switch (kind) {
  'hair_salon' => l.shopKindHairSalon,
  'beauty_parlour' => l.shopKindBeautyParlour,
  _ => l.shopKindTailor,
};
