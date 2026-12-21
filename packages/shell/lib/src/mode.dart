import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';

/// True in the one Dwaartak app that has both customer and shop modes
/// (docs/sections/SECTION_5_MERGE.md); false in an app with one fixed role.
final dualModeProvider = Provider<bool>((ref) => false);

/// The mode the app shows: customer or shop (`AppRole.partner`). Remembered
/// on the device. Until the person has chosen, someone who works at a shop
/// opens in shop mode, everyone else in customer mode.
final appModeProvider = NotifierProvider<AppModeController, AppRole>(AppModeController.new);

class AppModeController extends Notifier<AppRole> {
  /// Whether the person (or a link) has chosen a mode on this device.
  bool chosen = false;

  /// A mode asked for by the link that opened the app (`?mode=shop` on the
  /// web); applied once, before anything stored.
  static AppRole? linkMode;

  @override
  AppRole build() {
    final link = linkMode;
    if (link != null) {
      chosen = true;
      unawaited(ref.read(modePreferenceProvider).write(_wire(link)));
      return link;
    }
    unawaited(_load());
    return AppRole.customer;
  }

  static String _wire(AppRole r) => r == AppRole.partner ? 'shop' : 'customer';

  Future<void> _load() async {
    final stored = await ref.read(modePreferenceProvider).read();
    if (!ref.mounted || stored == null) return;
    chosen = true;
    state = stored == 'shop' ? AppRole.partner : AppRole.customer;
  }

  /// The person switches (Profile), or the first sign-in picks shop mode for
  /// someone who works at a shop.
  Future<void> set(AppRole mode) async {
    chosen = true;
    state = mode;
    await ref.read(modePreferenceProvider).write(_wire(mode));
  }

  /// First sign-in on this device: a person who works at a shop starts in
  /// shop mode. Never overrides a choice.
  void suggestFor(List<ShopMembership> shops) {
    if (chosen || shops.isEmpty) return;
    unawaited(set(AppRole.partner));
  }
}

/// The mode a web link asks for (`?mode=shop` / `?mode=customer`), or null.
AppRole? modeFromLink(Uri link) => switch (link.queryParameters['mode']) {
  'shop' => AppRole.partner,
  'customer' => AppRole.customer,
  _ => null,
};
