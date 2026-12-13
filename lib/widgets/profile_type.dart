import 'package:flutter/material.dart';

import 'clinic_theme.dart';

abstract final class ProfileType {
  static const title = TextStyle(
    fontFamily: 'Nunito',
    fontSize: 32,
    height: 1.15,
    fontWeight: FontWeight.w800,
  );
  static const section = TextStyle(
    fontFamily: 'Nunito',
    fontSize: 22,
    height: 1.15,
    fontWeight: FontWeight.w800,
    color: Color(0xff30243c),
  );
  static const label = TextStyle(
    fontFamily: 'DM Sans',
    fontSize: 14,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: Color(0xff59525e),
  );

  static TextStyle sectionOf(BuildContext context) {
    final c = ClinicColors.of(context);
    return section.copyWith(color: c.isDark ? c.ink : const Color(0xff30243c));
  }

  static TextStyle labelOf(BuildContext context) {
    final c = ClinicColors.of(context);
    return label.copyWith(
      color: c.isDark ? c.inkMuted : const Color(0xff59525e),
    );
  }
}
