import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// The one icon set (Lucide, outline). Every icon in the apps comes from
/// here, so the stroke weight is chosen in one place. See DECISIONS.md.
abstract final class AppIcons {
  // Navigation
  static const IconData home = LucideIcons300.house;
  static const IconData search = LucideIcons300.search;
  static const IconData orders = LucideIcons300.receiptText;
  static const IconData profile = LucideIcons300.circleUser;
  static const IconData back = LucideIcons300.arrowLeft;
  static const IconData close = LucideIcons300.x;
  static const IconData chevronDown = LucideIcons300.chevronDown;
  static const IconData chevronRight = LucideIcons300.chevronRight;
  static const IconData bell = LucideIcons300.bell;

  // Places & contact
  static const IconData pin = LucideIcons300.mapPin;
  static const IconData phone = LucideIcons300.phone;
  static const IconData whatsapp = LucideIcons300.messageCircle;

  // Service groups
  static const IconData stitching = LucideIcons300.scissors;
  static const IconData alteration = LucideIcons300.ruler;
  static const IconData laundry = LucideIcons300.washingMachine;
  static const IconData embroidery = LucideIcons300.sparkles;
  static const IconData fabric = LucideIcons300.layers;

  // Status & trust
  static const IconData verified = LucideIcons300.badgeCheck;
  static const IconData star = LucideIcons300.star;
  static const IconData calendar = LucideIcons300.calendarCheck;
  static const IconData clock = LucideIcons300.clock;
  static const IconData check = LucideIcons300.check;
  static const IconData checkCircle = LucideIcons300.circleCheck;
  static const IconData alert = LucideIcons300.triangleAlert;
  static const IconData error = LucideIcons300.circleAlert;
  static const IconData info = LucideIcons300.info;
  static const IconData offline = LucideIcons300.wifiOff;
  static const IconData dateRevised = LucideIcons300.calendarClock;

  // Actions
  static const IconData plus = LucideIcons300.plus;
  static const IconData minus = LucideIcons300.minus;
  static const IconData camera = LucideIcons300.camera;
  static const IconData image = LucideIcons300.image;
  static const IconData heart = LucideIcons300.heart;
  static const IconData language = LucideIcons300.languages;
  static const IconData retry = LucideIcons300.rotateCw;
  static const IconData settings = LucideIcons300.settings;
}
