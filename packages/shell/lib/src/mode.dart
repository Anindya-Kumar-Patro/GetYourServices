import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';

/// True in the one Dwaartak app that has both customer and shop modes
/// (docs/sections/SECTION_5_MERGE.md); false in an app with one fixed role.
final dualModeProvider = Provider<bool>((ref) => false);

/// The mode the app shows: customer or shop (`AppRole.partner`); null while
/// it's being decided for a fresh sign-in.
///
/// Rule (user, 2026-12-23): every sign-in starts where that account belongs:
/// shop mode for anyone who owns or works at a shop, customer mode for
/// everyone else. After that the person's own switch (Profile) is
/// remembered for that account on this device, so a restart keeps it, but
/// the next person to sign in on the phone starts fresh.
final appModeProvider = NotifierProvider<AppModeController, AppRole?>(AppModeController.new);

class AppModeController extends Notifier<AppRole?> {
  /// A mode asked for by the link that opened the app (`?mode=shop` on the
  /// web); used for the next decision, then forgotten.
  static AppRole? linkMode;

  String? _uid;
  String? _decidedFor;

  @override
  AppRole? build() => null;

  static String _wire(AppRole r) => r == AppRole.partner ? 'shop' : 'customer';
  static AppRole _parse(String s) => s == 'shop' ? AppRole.partner : AppRole.customer;

  /// Called whenever the signed-in account or its shops change. [shops] is
  /// null while loading; a failed load counts as no shops.
  Future<void> onSession(String? uid, List<ShopMembership>? shops, {required bool shopsFailed}) async {
    if (uid == null) {
      _uid = null;
      _decidedFor = null;
      state = null;
      return;
    }
    _uid = uid;
    if (_decidedFor == uid) return;
    final link = linkMode;
    if (link != null) {
      linkMode = null;
      _decidedFor = uid;
      await set(link);
      return;
    }
    final stored = await ref.read(modePreferenceProvider).read();
    if (!ref.mounted || _uid != uid || _decidedFor == uid) return;
    final parts = stored?.split('|');
    if (parts != null && parts.length == 2 && parts[0] == uid) {
      _decidedFor = uid;
      state = _parse(parts[1]);
      return;
    }
    if (shops == null && !shopsFailed) return; // wait for the shops
    _decidedFor = uid;
    await set((shops ?? const []).isEmpty ? AppRole.customer : AppRole.partner);
  }

  /// The person switches (Profile), or a sign-in decides.
  Future<void> set(AppRole mode) async {
    state = mode;
    final uid = _uid;
    if (uid != null) await ref.read(modePreferenceProvider).write('$uid|${_wire(mode)}');
  }
}

/// The mode a web link asks for (`?mode=shop` / `?mode=customer`), or null.
AppRole? modeFromLink(Uri link) => switch (link.queryParameters['mode']) {
  'shop' => AppRole.partner,
  'customer' => AppRole.customer,
  _ => null,
};
