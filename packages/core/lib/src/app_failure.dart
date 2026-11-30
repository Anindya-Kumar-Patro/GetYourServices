import 'dart:async' show TimeoutException;
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart' show immutable;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException, PostgrestException;

/// Every failure the UI can show. The UI maps each kind to a localized
/// message (it never shows [debugMessage], which may hold server text).
@immutable
sealed class AppFailure {
  const new({this.debugMessage});

  /// Best-effort mapping of anything thrown by IO, Supabase or our code.
  factory from(Object error) => switch (error) {
    AppFailure() => error,
    SocketException() || TimeoutException() => const NetworkFailure(),
    AuthException(:final statusCode) =>
      statusCode == '401' || statusCode == '403'
          ? const UnauthorizedFailure()
          : const UnauthorizedFailure(debugMessage: 'auth error'),
    PostgrestException(:final code) => switch (code) {
      // Postgres / PostgREST error codes.
      '42501' || 'PGRST301' => const ForbiddenFailure(),
      'PGRST116' => const NotFoundFailure(),
      '23505' => ConflictFailure(debugMessage: 'unique violation ($code)'),
      '23503' || '23514' || '22P02' => ValidationFailure(debugMessage: 'constraint ($code)'),
      _ => ServerFailure(debugMessage: 'postgrest $code'),
    },
    _ => const UnknownFailure(),
  };

  /// For logs only, already safe (no PII): never shown to users.
  final String? debugMessage;

  String get _name => switch (this) {
    NetworkFailure() => 'NetworkFailure',
    UnauthorizedFailure() => 'UnauthorizedFailure',
    ForbiddenFailure() => 'ForbiddenFailure',
    NotFoundFailure() => 'NotFoundFailure',
    ConflictFailure() => 'ConflictFailure',
    ValidationFailure() => 'ValidationFailure',
    ServerFailure() => 'ServerFailure',
    UnknownFailure() => 'UnknownFailure',
  };

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => '$_name${debugMessage == null ? '' : '($debugMessage)'}';
}

/// No connection, or the request timed out. Usually retryable.
final class NetworkFailure extends AppFailure {
  const new({super.debugMessage});
}

/// Not signed in, or the session expired: send to sign-in.
final class UnauthorizedFailure extends AppFailure {
  const new({super.debugMessage});
}

/// Signed in but not allowed (row-level security said no).
final class ForbiddenFailure extends AppFailure {
  const new({super.debugMessage});
}

final class NotFoundFailure extends AppFailure {
  const new({super.debugMessage});
}

/// Someone else changed it first, or it already exists.
final class ConflictFailure extends AppFailure {
  const new({super.debugMessage});
}

/// Input the server rejected. [field] names the form field when known.
final class ValidationFailure extends AppFailure {
  const new({this.field, super.debugMessage});

  final String? field;
}

final class ServerFailure extends AppFailure {
  const new({super.debugMessage});
}

final class UnknownFailure extends AppFailure {
  const new({super.debugMessage});
}
