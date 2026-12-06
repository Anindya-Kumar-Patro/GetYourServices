import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

void main() {
  group('indianMobileToE164', () {
    test('accepts 10 digits starting 6-9, with spaces, +91, 91 or 0', () {
      expect(indianMobileToE164('9876543210'), '+919876543210');
      expect(indianMobileToE164('98765 43210'), '+919876543210');
      expect(indianMobileToE164('+91 98765-43210'), '+919876543210');
      expect(indianMobileToE164('919876543210'), '+919876543210');
      expect(indianMobileToE164('09876543210'), '+919876543210');
    });

    test('refuses everything else', () {
      expect(indianMobileToE164('5876543210'), isNull);
      expect(indianMobileToE164('987654321'), isNull);
      expect(indianMobileToE164('98765432101'), isNull);
      expect(indianMobileToE164(''), isNull);
    });
  });

  test('maskPhone shows only the first and last two digits', () {
    expect(maskPhone('+919876543210'), '98xxxxxx10');
  });

  group('auth errors map to failures the UI can explain', () {
    test('wrong or expired code', () {
      expect(
        AppFailure.from(const AuthException('Token has expired or is invalid', statusCode: '403', code: 'otp_expired')),
        isA<ValidationFailure>().having((f) => f.field, 'field', 'code'),
      );
    });
    test('too many requests', () {
      expect(AppFailure.from(const AuthException('rate limit', statusCode: '429')), isA<RateLimitedFailure>());
      expect(
        AppFailure.from(
          const AuthException('Phone number already registered', statusCode: '422', code: 'phone_exists'),
        ),
        isA<PhoneInUseFailure>(),
      );
    });
    test('the WhatsApp hook is down', () {
      expect(
        AppFailure.from(const AuthException('Service currently unavailable due to hook', statusCode: '500')),
        isA<ServerFailure>().having((f) => f.debugMessage, 'debugMessage', 'auth hook'),
      );
    });
  });
}
