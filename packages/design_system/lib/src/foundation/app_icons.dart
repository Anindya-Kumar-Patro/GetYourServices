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
  static const IconData chevronLeft = LucideIcons300.chevronLeft;
  static const IconData bell = LucideIcons300.bell;

  // Places & contact
  static const IconData pin = LucideIcons300.mapPin;
  static const IconData locate = LucideIcons300.locateFixed;
  static const IconData reply = LucideIcons300.messageSquareText;
  static const IconData phone = LucideIcons300.phone;
  static const IconData whatsapp = LucideIcons300.messageCircle;

  // Service groups
  static const IconData stitching = LucideIcons300.scissors;
  static const IconData alteration = LucideIcons300.ruler;
  static const IconData laundry = LucideIcons300.washingMachine;
  static const IconData embroidery = LucideIcons300.sparkles;
  static const IconData fabric = LucideIcons300.layers;
  static const IconData dryClean = LucideIcons300.wind;
  static const IconData shoeCare = LucideIcons300.footprints;
  static const IconData more = LucideIcons300.layoutGrid;

  // Salons and parlours
  static const IconData hair = LucideIcons300.scissors;
  static const IconData skin = LucideIcons300.smile;
  static const IconData spa = LucideIcons300.flower2;
  static const IconData nails = LucideIcons300.hand;
  static const IconData makeup = LucideIcons300.brush;
  static const IconData grooming = LucideIcons300.sprayCan;

  /// A salon's chairs (seats per time slot).
  static const IconData seats = LucideIcons300.armchair;

  /// The icon for a service category's `icon` key (database), e.g. "laundry".
  static IconData forCategory(String key) => switch (key) {
    'tailoring' => stitching,
    'alteration' => alteration,
    'laundry' => laundry,
    'dry_clean' => dryClean,
    'shoe_care' => shoeCare,
    'embroidery' => embroidery,
    'fabric' => fabric,
    'hair' => hair,
    'skin' => skin,
    'spa' => spa,
    'nails' => nails,
    'makeup' => makeup,
    'grooming' => grooming,
    _ => garment,
  };

  // Status & trust
  static const IconData verified = LucideIcons300.badgeCheck;
  static const IconData star = LucideIcons300.star;
  static const IconData calendar = LucideIcons300.calendarCheck;
  static const IconData clock = LucideIcons300.clock;
  static const IconData check = LucideIcons300.check;
  static const IconData radioOff = LucideIcons300.circle;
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
  static const IconData logout = LucideIcons300.logOut;
  static const IconData edit = LucideIcons300.pencil;
  static const IconData delete = LucideIcons300.trash2;
  static const IconData addPhoto = LucideIcons300.imagePlus;
  static const IconData weight = LucideIcons300.weight;
  static const IconData noResults = LucideIcons300.searchX;
  static const IconData serverError = LucideIcons300.cloudOff;
  static const IconData user = LucideIcons300.user;
  static const IconData garment = LucideIcons300.shirt;

  // Gallery and display settings
  static const IconData lightMode = LucideIcons300.sun;
  static const IconData darkMode = LucideIcons300.moon;
  static const IconData textSize = LucideIcons300.type;
  static const IconData tune = LucideIcons300.slidersHorizontal;
  static const IconData sort = LucideIcons300.arrowDownUp;
  static const IconData eye = LucideIcons300.eye;
  static const IconData eyeOff = LucideIcons300.eyeOff;
  static const IconData menu = LucideIcons300.menu;
  static const IconData copy = LucideIcons300.copy;
  static const IconData staff = LucideIcons300.users;
  static const IconData idCard = LucideIcons300.idCard;
  static const IconData password = LucideIcons300.keyRound;

  // Booking
  static const IconData discount = LucideIcons300.badgePercent;
  static const IconData pickup = LucideIcons300.truck;
  static const IconData shop = LucideIcons300.store;

  // Modes (one app, customer and shop)
  static const IconData switchMode = LucideIcons300.arrowLeftRight;
  static const IconData notes = LucideIcons300.notebookPen;
  static const IconData waiting = LucideIcons300.hourglass;
  static const IconData send = LucideIcons300.send;
  static const IconData moreVertical = LucideIcons300.ellipsisVertical;
}

/// An icon that sits in a line of text and grows with the text scale
/// (capped at 1.6×), so at 200% font size it does not shrink to a speck
/// beside the words it labels.
class InlineIcon extends StatelessWidget {
  const new(this.icon, {required this.size, this.color, this.semanticLabel, super.key});

  final IconData icon;

  /// Size at 100% text.
  final double size;
  final Color? color;
  final String? semanticLabel;

  static const double maxScale = 1.6;

  /// [base] scaled the way [InlineIcon] scales.
  static double scaled(BuildContext context, double base) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: maxScale).scale(base);

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: scaled(context, size), color: color, semanticLabel: semanticLabel);
}
