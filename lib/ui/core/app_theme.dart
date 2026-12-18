import 'package:flutter/material.dart';
import '../../data/services/local_storage_service.dart';

enum AppColorPreset {
  emerald(
    'Emerald Green',
    'সবুজ এমারেল্ড',
    Color(0xFF00695C),
    Color(0xFF003D35),
  ),
  indigo(
    'Royal Indigo',
    'রয়্যাল ইন্ডিগো',
    Color(0xFF3949AB),
    Color(0xFF1A237E),
  ),
  ocean('Ocean Blue', 'সমুদ্র নীল', Color(0xFF0067A8), Color(0xFF073B59)),
  amber(
    'Classic Gold',
    'সোনালি অ্যাম্বার',
    Color(0xFFB7791F),
    Color(0xFF744210),
  ),
  crimson('Ruby Rose', 'রুবি লাল', Color(0xFFB71C1C), Color(0xFF6E0E0E));

  const AppColorPreset(this.labelEn, this.labelBn, this.primary, this.deep);

  final String labelEn;
  final String labelBn;
  final Color primary;
  final Color deep;

  String label(bool isBn) => isBn ? labelBn : labelEn;
}

class ThemeController extends ChangeNotifier {
  ThemeController({this._storage}) {
    final modeStr = _storage?.getString(_modeKey);
    _themeMode = switch (modeStr) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };

    final colorStr = _storage?.getString(_colorKey);
    _colorPreset = AppColorPreset.values.firstWhere(
      (c) => c.name == colorStr,
      orElse: () => AppColorPreset.emerald,
    );
  }

  static const String _modeKey = 'app_theme_mode';
  static const String _colorKey = 'app_color_preset';

  final LocalStorageService? _storage;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  AppColorPreset _colorPreset = AppColorPreset.emerald;
  AppColorPreset get colorPreset => _colorPreset;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _storage?.setString(_modeKey, mode.name);
  }

  Future<void> setColorPreset(AppColorPreset preset) async {
    if (_colorPreset == preset) return;
    _colorPreset = preset;
    notifyListeners();
    await _storage?.setString(_colorKey, preset.name);
  }
}

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
}

class AppRadius {
  const AppRadius._();

  static const double sm = 10.0;
  static const double md = 14.0;
  static const double lg = 18.0;
  static const double xl = 22.0;
  static const double pill = 999.0;
}

class AppTypography {
  const AppTypography._();

  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextStyle amount(
    BuildContext context, {
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    return base.copyWith(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? context.tokens.textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.primary,
    required this.deep,
    required this.secondaryAccent,
    required this.softTint,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.purple,
    required this.purpleSoft,
  });

  final Color primary;
  final Color deep;
  final Color secondaryAccent;
  final Color softTint;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;
  final Color purple;
  final Color purpleSoft;

  factory AppColorTokens.fromPreset(
    AppColorPreset preset, {
    required bool isDark,
  }) {
    final secondary = switch (preset) {
      AppColorPreset.ocean => const Color(0xFF0284C7),
      AppColorPreset.emerald => const Color(0xFF0F8C7C),
      AppColorPreset.indigo => const Color(0xFF5C6BC0),
      AppColorPreset.amber => const Color(0xFFD97706),
      AppColorPreset.crimson => const Color(0xFFD93838),
    };

    if (isDark) {
      return AppColorTokens(
        primary:
            Color.lerp(preset.primary, Colors.white, 0.22) ?? preset.primary,
        deep: preset.deep,
        secondaryAccent: Color.lerp(secondary, Colors.white, 0.24) ?? secondary,
        softTint: preset.primary.withValues(alpha: 0.20),
        background: const Color(0xFF0D1418),
        surface: const Color(0xFF151F24),
        surfaceMuted: const Color(0xFF1C2930),
        border: const Color(0xFF283841),
        textPrimary: const Color(0xFFF0F5F8),
        textSecondary: const Color(0xFFA2B3BE),
        success: const Color(0xFF22C58B),
        successSoft: const Color(0xFF07865C).withValues(alpha: 0.22),
        warning: const Color(0xFFF59E0B),
        warningSoft: const Color(0xFFB76E00).withValues(alpha: 0.22),
        error: const Color(0xFFF87171),
        errorSoft: const Color(0xFFC93434).withValues(alpha: 0.22),
        purple: const Color(0xFFA78BFA),
        purpleSoft: const Color(0xFF7654CE).withValues(alpha: 0.22),
      );
    }

    final isOcean = preset == AppColorPreset.ocean;
    return AppColorTokens(
      primary: preset.primary,
      deep: preset.deep,
      secondaryAccent: secondary,
      softTint: isOcean
          ? const Color(0xFFE8F4FF)
          : Color.lerp(preset.primary, Colors.white, 0.89) ??
                const Color(0xFFE8F4FF),
      background: isOcean ? const Color(0xFFF5F7FA) : const Color(0xFFF5F8F7),
      surface: const Color(0xFFFFFFFF),
      surfaceMuted: isOcean ? const Color(0xFFF0F4F8) : const Color(0xFFF3F7F6),
      border: isOcean ? const Color(0xFFE3E9EF) : const Color(0xFFE3ECE9),
      textPrimary: isOcean ? const Color(0xFF142B3A) : const Color(0xFF142B26),
      textSecondary: isOcean
          ? const Color(0xFF536575)
          : const Color(0xFF586B65),
      success: const Color(0xFF07865C),
      successSoft: const Color(0xFFE6F6F0),
      warning: const Color(0xFFB76E00),
      warningSoft: const Color(0xFFFFF4E5),
      error: const Color(0xFFC93434),
      errorSoft: const Color(0xFFFDECEC),
      purple: const Color(0xFF7654CE),
      purpleSoft: const Color(0xFFF1ECFC),
    );
  }

  @override
  AppColorTokens copyWith({
    Color? primary,
    Color? deep,
    Color? secondaryAccent,
    Color? softTint,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorSoft,
    Color? purple,
    Color? purpleSoft,
  }) {
    return AppColorTokens(
      primary: primary ?? this.primary,
      deep: deep ?? this.deep,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      softTint: softTint ?? this.softTint,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      purple: purple ?? this.purple,
      purpleSoft: purpleSoft ?? this.purpleSoft,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      deep: Color.lerp(deep, other.deep, t) ?? deep,
      secondaryAccent:
          Color.lerp(secondaryAccent, other.secondaryAccent, t) ??
          secondaryAccent,
      softTint: Color.lerp(softTint, other.softTint, t) ?? softTint,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceMuted:
          Color.lerp(surfaceMuted, other.surfaceMuted, t) ?? surfaceMuted,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      success: Color.lerp(success, other.success, t) ?? success,
      successSoft: Color.lerp(successSoft, other.successSoft, t) ?? successSoft,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t) ?? warningSoft,
      error: Color.lerp(error, other.error, t) ?? error,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t) ?? errorSoft,
      purple: Color.lerp(purple, other.purple, t) ?? purple,
      purpleSoft: Color.lerp(purpleSoft, other.purpleSoft, t) ?? purpleSoft,
    );
  }
}

extension AppThemeContextX on BuildContext {
  AppColorTokens get tokens {
    final ext = Theme.of(this).extension<AppColorTokens>();
    if (ext != null) return ext;
    final isDark = Theme.of(this).brightness == Brightness.dark;
    return AppColorTokens.fromPreset(AppColorPreset.emerald, isDark: isDark);
  }
}

class AppTheme {
  static const Color primaryEmerald = Color(0xFF00695C);
  static const Color primaryDeep = Color(0xFF003D35);
  static const Color darkGreen = Color(0xFF004D40);
  static const Color mintAccent = Color(0xFFDDF5ED);
  static const Color primarySoft = Color(0xFFDDF5ED);
  static const Color accentGold = Color(0xFFF59E0B);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color successGreen = Color(0xFF10B981);
  static const Color surfaceBg = Color(0xFFF5F8F7);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color inkDark = Color(0xFF142B26);
  static const Color mutedSlate = Color(0xFF586B65);
  static const Color borderSubtle = Color(0xFFE3ECE9);
  static const Color dangerRed = Color(0xFFD64545);
  static const Color infoBlue = Color(0xFF1D6CE0);
  static const Color lavenderAccent = Color(0xFF6D4AFF);

  // Spacing & radius scale
  static const double screenPadding = 16.0;
  static const double sectionGap = 22.0;
  static const double cardGap = 12.0;
  static const double cardRadius = 20.0;
  static const double heroRadius = 24.0;
  static const double iconBoxRadius = 14.0;

  static const List<String> fontFallbacks = <String>[
    'Plus Jakarta Sans',
    'Inter',
    'Hind Siliguri',
    'Noto Sans Bengali',
    'Roboto',
  ];

  static BoxDecoration cardDecoration(
    BuildContext context, {
    double radius = cardRadius,
    Color? borderColor,
    Color? backgroundColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.tokens;
    return BoxDecoration(
      color: backgroundColor ?? tokens.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? tokens.border),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: tokens.deep.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  static ThemeData light([AppColorPreset preset = AppColorPreset.emerald]) {
    final tokens = AppColorTokens.fromPreset(preset, isDark: false);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: preset.primary,
      primary: preset.primary,
      secondary: tokens.secondaryAccent,
      surface: tokens.background,
      error: tokens.error,
      brightness: Brightness.light,
    );

    final baseTextTheme = ThemeData.light().textTheme.apply(
      fontFamily: 'Plus Jakarta Sans',
      fontFamilyFallback: fontFallbacks,
      bodyColor: tokens.textPrimary,
      displayColor: tokens.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Plus Jakarta Sans',
      fontFamilyFallback: fontFallbacks,
      textTheme: baseTextTheme,
      colorScheme: colorScheme,
      extensions: [tokens],
      scaffoldBackgroundColor: tokens.background,
      dividerColor: tokens.border,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontFamilyFallback: fontFallbacks,
          color: tokens.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.deep,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: preset.primary.withValues(alpha: 0.14),
        elevation: 8,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? preset.deep : mutedSlate,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: preset.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: preset.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: preset.primary,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          side: BorderSide(color: preset.primary.withValues(alpha: 0.35)),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: preset.primary,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  static ThemeData dark([AppColorPreset preset = AppColorPreset.emerald]) {
    final tokens = AppColorTokens.fromPreset(preset, isDark: true);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: preset.primary,
      secondary: tokens.secondaryAccent,
      error: tokens.error,
      brightness: Brightness.dark,
    );

    final darkTextTheme = ThemeData.dark().textTheme.apply(
      fontFamily: 'Plus Jakarta Sans',
      fontFamilyFallback: fontFallbacks,
      bodyColor: tokens.textPrimary,
      displayColor: tokens.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Plus Jakarta Sans',
      fontFamilyFallback: fontFallbacks,
      textTheme: darkTextTheme,
      colorScheme: colorScheme,
      extensions: [tokens],
      scaffoldBackgroundColor: tokens.background,
      dividerColor: tokens.border,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontFamilyFallback: fontFallbacks,
          color: tokens.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: preset.primary.withValues(alpha: 0.28),
        elevation: 8,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: preset.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          side: BorderSide(color: tokens.border),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }
}
