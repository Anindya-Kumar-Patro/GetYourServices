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

/// Which mode the Dwaartak app last opened in on this device: `customer` or
/// `shop`; null until the person has used it.
class ModePreference {
  new(this._prefs);

  static const _key = 'app_mode';

  final SharedPreferencesAsync _prefs;

  Future<String?> read() async {
    try {
      return await _prefs.getString(_key);
    } on Object {
      return null; // no storage (tests, a browser blocking it): start fresh
    }
  }

  Future<void> write(String mode) async {
    try {
      await _prefs.setString(_key, mode);
    } on Object {
      // Remembering is a convenience; the switch still works this session.
    }
  }
}

final modePreferenceProvider = Provider<ModePreference>((ref) => ModePreference(SharedPreferencesAsync()));
