/// Test helpers. Import only from tests.
library;

import 'package:flutter/services.dart' show FontLoader, rootBundle;

const _fonts = <String, String>{
  'packages/gys_design_system/Fraunces': 'packages/gys_design_system/assets/fonts/Fraunces.ttf',
  'packages/gys_design_system/PlusJakartaSans': 'packages/gys_design_system/assets/fonts/PlusJakartaSans.ttf',
  'packages/gys_design_system/NotoSansOriya': 'packages/gys_design_system/assets/fonts/NotoSansOriya.ttf',
  'packages/gys_design_system/NotoSansDevanagari': 'packages/gys_design_system/assets/fonts/NotoSansDevanagari.ttf',
  'packages/lucide_icons_flutter/Lucide300': 'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf',
  'packages/lucide_icons_flutter/Lucide400': 'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w400.ttf',
};

/// Loads the real bundled fonts so golden tests render actual glyphs
/// (flutter_test otherwise draws every glyph as a box).
Future<void> loadAppFonts() async {
  for (final MapEntry(key: family, value: asset) in _fonts.entries) {
    final loader = FontLoader(family)..addFont(rootBundle.load(asset));
    await loader.load();
  }
}
