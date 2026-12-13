import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show SharedPreferencesLocalStorage;

import 'clinic_motion.dart';

/// Global theme mode controller, toggled from Login and Profile screens.
/// Defaults to Light Mode and persists locally across OAuth redirects & restarts.
final ValueNotifier<ThemeMode> clinicThemeMode = ValueNotifier<ThemeMode>(
  ThemeMode.light,
);

final _themeStorage = SharedPreferencesLocalStorage(
  persistSessionKey: 'clinic_theme_mode',
);

Future<void> loadClinicThemeMode() async {
  try {
    await _themeStorage.initialize();
    final saved = await _themeStorage.accessToken();
    clinicThemeMode.value = saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
  } catch (_) {}
}

Future<void> setClinicThemeMode(ThemeMode mode) async {
  clinicThemeMode.value = mode;
  try {
    await _themeStorage.initialize();
    await _themeStorage.persistSession(mode == ThemeMode.dark ? 'dark' : 'light');
  } catch (_) {}
}

/// Semantic color tokens for The Registry:
/// - Light: Warm Paper (#FAF9F6) + Clinic Purple (#5B3F91) + STAR Yellow (#FFDE59)
/// - Dark (Direction A): Brand Charcoal (#22232A / #30313A) + Signature Yellow (#FFDE59)
class ClinicColors extends ThemeExtension<ClinicColors> {
  const ClinicColors({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceSoft,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.surfaceSelected,
    required this.surfaceMuted,
    required this.starSurface,
    required this.starAccent,
    required this.starInk,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.accent,
    required this.onAccent,
    required this.accentMuted,
    required this.countColor,
    required this.divider,
    required this.outline,
    required this.navBackground,
    required this.navIndicator,
    required this.navActive,
    required this.navInactive,
    required this.activeRoomBg,
    required this.activeRoomInk,
    required this.activeRoomBadgeBg,
    required this.activeRoomBadgeInk,
    required this.clockBg,
    required this.clockDigits,
    required this.skeletonBone,
    required this.loaderTrack,
    required this.loaderArc1,
    required this.loaderArc2,
    required this.loaderMedallion,
    required this.loaderMedallionBorder,
    required this.loaderHalo,
    required this.successBg,
    required this.successInk,
    required this.dangerBg,
    required this.dangerInk,
    required this.noticeBg,
    required this.noticeInk,
    required this.signOutBg,
    required this.signOutInk,
    required this.signOutBorder,
    required this.backdropWashBottom,
    required this.backdropWashMid,
    required this.backdropWashUpper,
    required this.backdropDot,
    required this.backdropGrainPrimary,
    required this.backdropGrainHighlight,
    required this.warmthTopLeft,
    required this.warmthBottomRight,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceSoft;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color surfaceSelected;
  final Color surfaceMuted;
  final Color starSurface;
  final Color starAccent;
  final Color starInk;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;
  final Color accent;
  final Color onAccent;
  final Color accentMuted;
  final Color countColor;
  final Color divider;
  final Color outline;
  final Color navBackground;
  final Color navIndicator;
  final Color navActive;
  final Color navInactive;
  final Color activeRoomBg;
  final Color activeRoomInk;
  final Color activeRoomBadgeBg;
  final Color activeRoomBadgeInk;
  final Color clockBg;
  final Color clockDigits;
  final Color skeletonBone;
  final Color loaderTrack;
  final Color loaderArc1;
  final Color loaderArc2;
  final Color loaderMedallion;
  final Color loaderMedallionBorder;
  final Color loaderHalo;
  final Color successBg;
  final Color successInk;
  final Color dangerBg;
  final Color dangerInk;
  final Color noticeBg;
  final Color noticeInk;
  final Color signOutBg;
  final Color signOutInk;
  final Color signOutBorder;
  final Color backdropWashBottom;
  final Color backdropWashMid;
  final Color backdropWashUpper;
  final Color backdropDot;
  final Color backdropGrainPrimary;
  final Color backdropGrainHighlight;
  final Color warmthTopLeft;
  final Color warmthBottomRight;

  static const light = ClinicColors(
    isDark: false,
    canvas: Color(0xFFFAF9F6),
    surface: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFF0EDF3),
    surfaceCard: Color(0xFFEEE7F5),
    surfaceElevated: Color(0xFFF3EFF7),
    surfaceSelected: Color(0xFFE3D5F3),
    surfaceMuted: Color(0xFFEFEEEB),
    starSurface: Color(0xFFF5EFD0),
    starAccent: Color(0xFFFFDE59),
    starInk: Color(0xFF242326),
    ink: Color(0xFF242326),
    inkMuted: Color(0xFF645E69),
    inkSubtle: Color(0xFF7E6D91),
    accent: Color(0xFF5B3F91),
    onAccent: Color(0xFFFFFFFF),
    accentMuted: Color(0xFF654785),
    countColor: Color(0xFFBCAAD5),
    divider: Color(0xFFE6E1EA),
    outline: Color(0xFFB7A4CF),
    navBackground: Color(0xFFF1EDF5),
    navIndicator: Color(0xFFDED1F0),
    navActive: Color(0xFF362646),
    navInactive: Color(0xFF655575),
    activeRoomBg: Color(0xFF5B3F91),
    activeRoomInk: Color(0xFFFFFFFF),
    activeRoomBadgeBg: Color(0x2EFFFFFF),
    activeRoomBadgeInk: Color(0xFFFFFFFF),
    clockBg: Color(0xFFECE5F4),
    clockDigits: Color(0xFF443064),
    skeletonBone: Color(0xFFEEE9F2),
    loaderTrack: Color(0xFFEAE2F3),
    loaderArc1: Color(0xFF5B3F91),
    loaderArc2: Color(0xFFFFDE59),
    loaderMedallion: Color(0xFFFFFFFF),
    loaderMedallionBorder: Color(0xFFEBE5F2),
    loaderHalo: Color(0xF2EEE7F5),
    successBg: Color(0xFFDAEFDF),
    successInk: Color(0xFF216344),
    dangerBg: Color(0xFFFBE5E7),
    dangerInk: Color(0xFF812D40),
    noticeBg: Color(0xFFEAE1F4),
    noticeInk: Color(0xFF513377),
    signOutBg: Color(0xB8FAF9F6),
    signOutInk: Color(0xFF513878),
    signOutBorder: Color(0xFFB7A4CF),
    backdropWashBottom: Color(0x94EBE2F6),
    backdropWashMid: Color(0x52F1EBF9),
    backdropWashUpper: Color(0x18F6F2FB),
    backdropDot: Color(0xFF5B3F91),
    backdropGrainPrimary: Color(0x0C4B443B),
    backdropGrainHighlight: Color(0x14FFFFFF),
    warmthTopLeft: Color(0x1FF4E29A),
    warmthBottomRight: Color(0x22CEC0E2),
  );

  /// Direction A: Brand Charcoal (#22232A / #30313A) + Signature Yellow (#FFDE59)
  static const dark = ClinicColors(
    isDark: true,
    canvas: Color(0xFF22232A),
    surface: Color(0xFF30313A),
    surfaceSoft: Color(0xFF2C2D36),
    surfaceCard: Color(0xFF30313A),
    surfaceElevated: Color(0xFF363843),
    surfaceSelected: Color(0xFF3E3B2E),
    surfaceMuted: Color(0xFF2B2C35),
    starSurface: Color(0xFF3E3929),
    starAccent: Color(0xFFFFDE59),
    starInk: Color(0xFF242326),
    ink: Color(0xFFF5F4F0),
    inkMuted: Color(0xFFA8A9B4),
    inkSubtle: Color(0xFF9B9DA8),
    accent: Color(0xFFFFDE59),
    onAccent: Color(0xFF242326),
    accentMuted: Color(0xFFFFDE59),
    countColor: Color(0xFFFFDE59),
    divider: Color(0xFF3C3E4A),
    outline: Color(0xFF575968),
    navBackground: Color(0xFF2A2B33),
    navIndicator: Color(0xFF3E3B2E),
    navActive: Color(0xFFFFDE59),
    navInactive: Color(0xFF9B9DA8),
    activeRoomBg: Color(0xFF30313A),
    activeRoomInk: Color(0xFFF5F4F0),
    activeRoomBadgeBg: Color(0x29FFDE59),
    activeRoomBadgeInk: Color(0xFFFFDE59),
    clockBg: Color(0xFF30313A),
    clockDigits: Color(0xFFFFDE59),
    skeletonBone: Color(0xFF383A45),
    loaderTrack: Color(0xFF3C3E4A),
    loaderArc1: Color(0xFFFFDE59),
    loaderArc2: Color(0xFFA8A9B4),
    loaderMedallion: Color(0xFF30313A),
    loaderMedallionBorder: Color(0xFF474957),
    loaderHalo: Color(0x26FFDE59),
    successBg: Color(0xFF223A2D),
    successInk: Color(0xFF7AD9A3),
    dangerBg: Color(0xFF42262C),
    dangerInk: Color(0xFFF48FA0),
    noticeBg: Color(0xFF363843),
    noticeInk: Color(0xFFFFDE59),
    signOutBg: Color(0xC030313A),
    signOutInk: Color(0xFFF5F4F0),
    signOutBorder: Color(0xFF575968),
    backdropWashBottom: Color(0x2EFFDE59),
    backdropWashMid: Color(0x2630313A),
    backdropWashUpper: Color(0x1030313A),
    backdropDot: Color(0xFFFFDE59),
    backdropGrainPrimary: Color(0x10FFFFFF),
    backdropGrainHighlight: Color(0x14000000),
    warmthTopLeft: Color(0x18FFDE59),
    warmthBottomRight: Color(0x1E454756),
  );

  static ClinicColors of(BuildContext context) {
    final ext = Theme.of(context).extension<ClinicColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  ClinicColors copyWith({bool? isDark}) => this;

  @override
  ClinicColors lerp(ThemeExtension<ClinicColors>? other, double t) {
    if (other is! ClinicColors) return this;
    return t < 0.5 ? this : other;
  }
}

ThemeData buildClinicTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final c = isDark ? ClinicColors.dark : ClinicColors.light;

  final colorScheme = isDark
      ? ColorScheme.dark(
          primary: c.accent,
          onPrimary: c.onAccent,
          secondary: c.accent,
          onSecondary: c.onAccent,
          secondaryContainer: c.surfaceSelected,
          onSecondaryContainer: c.accent,
          surface: c.canvas,
          onSurface: c.ink,
          onSurfaceVariant: c.inkMuted,
          surfaceContainerHighest: c.surfaceElevated,
          outline: c.outline,
          outlineVariant: c.divider,
          error: c.dangerInk,
          onError: const Color(0xFF242326),
        )
      : ColorScheme.fromSeed(
          seedColor: const Color(0xFF53179C),
          primary: const Color(0xFF5B3F91),
          onPrimary: Colors.white,
          secondaryContainer: const Color(0xFFEEE7F5),
          onSecondaryContainer: const Color(0xFF513878),
          surface: const Color(0xFFF8F8F8),
        );

  final baseText = isDark
      ? ThemeData.dark(useMaterial3: true).textTheme
      : ThemeData.light(useMaterial3: true).textTheme;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'DM Sans',
    colorScheme: colorScheme,
    scaffoldBackgroundColor: isDark ? c.canvas : const Color(0xFFF8F8F8),
    dividerColor: c.divider,
    extensions: [c],
    textTheme: baseText.copyWith(
      displayLarge: baseText.displayLarge?.copyWith(fontFamily: 'Nunito'),
      displayMedium: baseText.displayMedium?.copyWith(fontFamily: 'Nunito'),
      displaySmall: baseText.displaySmall?.copyWith(fontFamily: 'Nunito'),
      headlineLarge: baseText.headlineLarge?.copyWith(fontFamily: 'Nunito'),
      headlineMedium: baseText.headlineMedium?.copyWith(fontFamily: 'Nunito'),
      headlineSmall: baseText.headlineSmall?.copyWith(fontFamily: 'Nunito'),
      titleLarge: baseText.titleLarge?.copyWith(fontFamily: 'Nunito'),
    ).apply(bodyColor: c.ink, displayColor: c.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: c.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: c.ink),
      titleTextStyle: TextStyle(
        fontFamily: 'Nunito',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: c.ink,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.canvas,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: c.outline,
      dragHandleSize: const Size(40, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.canvas,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surfaceCard,
      selectedColor: c.surfaceSelected,
      checkmarkColor: c.accent,
      labelStyle: TextStyle(color: c.ink, fontFamily: 'DM Sans'),
      side: BorderSide.none,
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: c.accent,
      collapsedIconColor: c.inkMuted,
      textColor: c.ink,
      collapsedTextColor: c.ink,
      shape: const Border(),
      collapsedShape: const Border(),
    ),
    dividerTheme: DividerThemeData(color: c.divider),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const ClinicPageTransitionsBuilder(),
      },
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: const OutlineInputBorder(),
      hintStyle: TextStyle(color: c.inkMuted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        disabledBackgroundColor: isDark
            ? const Color(0xFF393B46)
            : const Color(0xFFE3DDE9),
        disabledForegroundColor: isDark ? const Color(0xFF777987) : null,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: isDark ? c.ink : const Color(0xFF513878),
        side: BorderSide(color: c.outline),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: isDark ? c.accent : const Color(0xFF594091),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// Renders the CCE Skills Clinic brand mark adapted to light vs. dark surfaces:
/// - Light: yellow + charcoal SVG
/// - Dark: yellow + crisp white PNG mark so it stays bright on #22232A / #30313A
class ClinicBrandMark extends StatelessWidget {
  const ClinicBrandMark({super.key, this.size = 32});
  final double size;

  @override
  Widget build(BuildContext context) {
    if (ClinicColors.of(context).isDark) {
      return Image.asset(
        'assets/skills-clinic-mark.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
    }
    return SvgPicture.asset(
      'assets/mentee_home/brand.svg',
      width: size,
      height: size,
    );
  }
}

/// Compact Light / Dark pill toggle — tapping anywhere alternates Light ↔ Dark.
class ClinicThemeToggle extends StatelessWidget {
  const ClinicThemeToggle({super.key});

  void _toggle() {
    setClinicThemeMode(
      clinicThemeMode.value == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: clinicThemeMode,
      builder: (context, mode, _) {
        final dark = mode == ThemeMode.dark;
        final label = dark ? 'Switch to light mode' : 'Switch to dark mode';
        return Semantics(
          button: true,
          toggled: dark,
          label: dark ? 'Dark mode enabled' : 'Light mode enabled',
          hint: label,
          child: Tooltip(
            message: label,
            child: Material(
              color: c.surfaceCard,
              shape: StadiumBorder(side: BorderSide(color: c.divider)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _toggle,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _segment(
                        context,
                        active: !dark,
                        icon: Icons.light_mode_rounded,
                      ),
                      const SizedBox(width: 2),
                      _segment(
                        context,
                        active: dark,
                        icon: Icons.dark_mode_rounded,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _segment(
    BuildContext context, {
    required bool active,
    required IconData icon,
  }) {
    final c = ClinicColors.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: reduced ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active
            ? (c.isDark ? c.accent : c.surface)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Icon(
        icon,
        size: 16,
        color: active ? (c.isDark ? c.onAccent : c.accent) : c.inkMuted,
      ),
    );
  }
}
