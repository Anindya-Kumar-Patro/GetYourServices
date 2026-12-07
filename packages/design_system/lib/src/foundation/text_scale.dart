import 'package:material_ui/material_ui.dart';

/// True when the system font size is 150 % or more. Side-by-side layouts
/// switch to stacked ones here, so text wraps between words instead of
/// breaking mid-word or ellipsizing (audit 2026-12-08: shop cards, price
/// rows and shortcuts at 200 %).
bool isLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(16) >= 24;
