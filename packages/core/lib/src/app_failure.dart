import 'dart:async' show TimeoutException;
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart' show immutable;
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException, PostgrestException;

/// Every failure the UI can show. The UI maps each kind to a localized
/// message (it never shows [debugMessage], which may hold server text).
@immutable
sealed class AppFailure {
  const new({this.debugMessage});

  /// Best-effort mapping of anything thrown by IO, Supabase or our code.
  factory from(Object error) => switch (error) {
    AppFailure() => error,
    // Mobile throws SocketException; the browser (web app) throws the http
    // client's ClientException when there is no network.
    SocketException() || TimeoutException() || ClientException() => const NetworkFailure(),
    AuthException(:final statusCode, :final code) => switch ((statusCode, code)) {
      // Wrong or expired one-time code.
      (_, 'otp_expired' || 'invalid_credentials') || ('403', _) => const ValidationFailure(field: 'code'),
      ('429', _) || (_, 'over_sms_send_rate_limit' || 'over_request_rate_limit') => const RateLimitedFailure(),
      // Confirming a mobile that already belongs to another account.
      (_, 'phone_exists') => const PhoneInUseFailure(),
      // The WhatsApp sender (Send SMS hook) is down or not set up.
      (_, 'hook_timeout' || 'hook_payload_invalid_content_type' || 'unexpected_failure') ||
      ('500', _) ||
      ('503', _) => const ServerFailure(debugMessage: 'auth hook'),
      ('401', _) => const UnauthorizedFailure(),
      _ => const ServerFailure(debugMessage: 'auth error'),
    },
    PostgrestException(:final code, :final message) => switch (code) {
      // Our own refusals (raise ... using errcode 'P0001') on a booking.
      'P0001' when BookingRefused.parse(message) != null => BookingRefused(BookingRefused.parse(message)!),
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
    RateLimitedFailure() => 'RateLimitedFailure',
    PhoneInUseFailure() => 'PhoneInUseFailure',
    DeletionBlockedFailure() => 'DeletionBlockedFailure',
    ServerFailure() => 'ServerFailure',
    FileRefused() => 'FileRefused',
    BookingRefused() => 'BookingRefused',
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

/// Why an account cannot be deleted right now.
enum DeletionBlock { openOrders, ownsShop, other }

/// The server refused to schedule account deletion, and why.
final class DeletionBlockedFailure extends AppFailure {
  const new(this.block, {super.debugMessage});

  final DeletionBlock block;
}

/// The mobile number already belongs to another Dwaartak account.
final class PhoneInUseFailure extends AppFailure {
  const new({super.debugMessage});
}

/// Too many attempts (codes sent or tried). Wait, then retry.
final class RateLimitedFailure extends AppFailure {
  const new({super.debugMessage});
}

/// Why a file was refused before upload.
enum FileProblem { tooBig, wrongType }

/// A file refused before any upload: too big, or not a photo / PDF.
final class FileRefused extends AppFailure {
  const new(this.problem) : super(debugMessage: 'file refused');

  final FileProblem problem;
}

/// Why the server refused a booking request.
enum BookingProblem {
  shopUnavailable,
  serviceUnavailable,
  readyDateMoved,
  timePassed,
  fullyBooked,
  noPickup,
  noExpress,
}

/// The server refused a booking for a reason the customer can act on.
final class BookingRefused extends AppFailure {
  const new(this.problem) : super(debugMessage: 'booking refused');

  final BookingProblem problem;

  /// Maps the fixed English messages of `create_order_request`; null for
  /// anything else (shown as a general error).
  static BookingProblem? parse(String message) => switch (message) {
    'this shop is not available' || 'this shop is not taking requests right now' => BookingProblem.shopUnavailable,
    'a service is not available' || 'one request is for one kind of service' => BookingProblem.serviceUnavailable,
    'the visit time has passed' => BookingProblem.timePassed,
    'this shop does not pick up' => BookingProblem.noPickup,
    'this shop does not offer express' || 'express is not available for every item' => BookingProblem.noExpress,
    _ when message.startsWith('the earliest ready date is') => BookingProblem.readyDateMoved,
    _ when message.startsWith('this shop is fully booked') => BookingProblem.fullyBooked,
    _ => null,
  };

  @override
  bool operator ==(Object other) => other is BookingRefused && other.problem == problem;

  @override
  int get hashCode => problem.hashCode;
}

final class ServerFailure extends AppFailure {
  const new({super.debugMessage});
}

final class UnknownFailure extends AppFailure {
  const new({super.debugMessage});
}
