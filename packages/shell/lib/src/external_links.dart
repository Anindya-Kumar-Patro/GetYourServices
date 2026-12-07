import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a link in another app (dialer, WhatsApp, Google Maps). False when
/// nothing on the phone can open it. Overridden in tests.
typedef ExternalLauncher = Future<bool> Function(Uri uri);

final externalLauncherProvider = Provider<ExternalLauncher>(
  (ref) => (uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  },
);

/// Dial links never place the call: the dialer opens with the number.
Uri telUri(String e164) => Uri(scheme: 'tel', path: e164);

/// wa.me takes the number without "+".
Uri whatsappUri(String e164) => Uri.https('wa.me', '/${e164.replaceFirst('+', '')}');

/// Google Maps search URL (opens the Maps app when installed; no SDK).
Uri mapsUri(double lat, double lng) => Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$lat,$lng'});
