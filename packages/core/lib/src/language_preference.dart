import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The language the person picked on first launch ("en", "or", "hi"), kept
/// on the device so the picker shows once.
class LanguagePreference {
  new(this._prefs);

  static const _key = 'language_code';

  final SharedPreferencesAsync _prefs;

  Future<String?> read() => _prefs.getString(_key);

  Future<void> write(String code) => _prefs.setString(_key, code);
}

final languagePreferenceProvider = Provider<LanguagePreference>((ref) => LanguagePreference(SharedPreferencesAsync()));
