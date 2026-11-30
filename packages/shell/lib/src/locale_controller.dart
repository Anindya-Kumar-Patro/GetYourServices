import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// The app's language: the saved choice once made, else null (the picker
/// shows). Changing it rebuilds every string without a restart.
class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() => null;

  /// Set from the saved preference at start-up, without saving again.
  void restore(String? code) {
    if (code != null && GysLocales.supported.any((l) => l.languageCode == code)) state = Locale(code);
  }

  Future<void> choose(String code) async {
    state = Locale(code);
    await ref.read(languagePreferenceProvider).write(code);
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale?>(LocaleController.new);

/// The device language if we speak it, else English. Preselected in the
/// picker; never assumed to be the person's choice.
Locale deviceLocale(BuildContext context) {
  final device = View.of(context).platformDispatcher.locale.languageCode;
  return GysLocales.supported.firstWhere((l) => l.languageCode == device, orElse: () => GysLocales.english);
}
