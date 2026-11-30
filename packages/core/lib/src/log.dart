import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, warn, error }

/// One log line, after redaction.
@immutable
class LogRecord {
  const new(this.level, this.message, this.fields, {this.error});

  final LogLevel level;
  final String message;
  final Map<String, Object> fields;

  /// The error's type only — its message may contain user data.
  final String? error;

  @override
  String toString() => [
    level.name.toUpperCase(),
    message,
    if (fields.isNotEmpty) fields.entries.map((e) => '${e.key}=${e.value}').join(' '),
    ?error,
  ].join(' · ');
}

/// Logging that cannot leak personal data.
///
/// Phone numbers, measurements, photos and addresses must never reach logs
/// (CLAUDE.md). So: free text is scrubbed of anything that looks like a
/// phone number, email, OTP or long number; structured `fields` are
/// dropped unless their key is in [allowedFields]; exceptions are logged by
/// type only.
///
/// Never pass user text (names, notes, search queries) even in messages.
abstract final class Log {
  /// Field keys that are safe to log: ids and technical facts, never
  /// people's data. Extend deliberately, in code review.
  static const allowedFields = <String>{
    'orderId',
    'shopId',
    'screen',
    'action',
    'status',
    'flavor',
    'durationMs',
    'count',
    'code',
    'attempt',
  };

  /// Release builds keep warnings and errors only.
  static LogLevel minLevel = kReleaseMode ? LogLevel.warn : LogLevel.debug;

  /// Where records go. Swapped in tests and, later, for crash reporting.
  static void Function(LogRecord record) sink = _developerSink;

  static void debug(String message, [Map<String, Object?> fields = const {}]) => _log(LogLevel.debug, message, fields);
  static void info(String message, [Map<String, Object?> fields = const {}]) => _log(LogLevel.info, message, fields);
  static void warn(String message, [Map<String, Object?> fields = const {}]) => _log(LogLevel.warn, message, fields);

  static void error(String message, {Object? error, Map<String, Object?> fields = const {}}) =>
      _log(LogLevel.error, message, fields, error: error);

  static final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+');
  // +91 98765 43210, 9876543210, 98765-43210, and any run of 6+ digits
  // (OTPs, account numbers, PINs with house numbers).
  static final _phone = RegExp(r'(\+?\d[\d\s-]{8,}\d)');
  static final _longNumber = RegExp(r'\d{6,}');

  @visibleForTesting
  static String redact(String text) =>
      text.replaceAll(_email, '[email]').replaceAll(_phone, '[number]').replaceAll(_longNumber, '[number]');

  static void _log(LogLevel level, String message, Map<String, Object?> fields, {Object? error}) {
    if (level.index < minLevel.index) return;
    final safe = <String, Object>{
      for (final MapEntry(:key, :value) in fields.entries)
        if (allowedFields.contains(key) && value != null) key: value is String ? redact(value) : value,
    };
    sink(LogRecord(level, redact(message), safe, error: error?.runtimeType.toString()));
  }

  static void _developerSink(LogRecord r) {
    developer.log(
      r.toString(),
      name: 'gys',
      level: switch (r.level) {
        LogLevel.debug => 500,
        LogLevel.info => 800,
        LogLevel.warn => 900,
        LogLevel.error => 1000,
      },
    );
  }
}
