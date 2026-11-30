import 'package:gys_l10n/src/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The three languages the apps speak, and the delegates that load them.
abstract final class GysLocales {
  static const english = Locale('en');
  static const odia = Locale('or');
  static const hindi = Locale('hi');

  /// Order shown in the language picker: Odia first (Bhubaneswar).
  static const supported = <Locale>[odia, hindi, english];

  /// Our strings plus Material/Cupertino/Widgets strings from `material_ui`
  /// (date pickers, tooltips, TalkBack hints), which cover Odia and Hindi.
  ///
  /// Use this instead of the generated `AppLocalizations.localizationsDelegates`,
  /// which points at the pre-split SDK Material delegate.
  static const delegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];
}

/// Shorthand: `context.l10n.bookVisit`.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
