import 'package:flutter/material.dart';

abstract final class MusicPlayColors {
  static const Color voidBlack = Color(0xFF07050C);
  static const Color surfaceDark = Color(0xFF130F1E);
  static const Color surfaceElevated = Color(0xFF1C152E);
  static const Color surfaceBorder = Color(0xFF2E214C);
  static const Color neonPurple = Color(0xFF8B2CF5);
  static const Color neonPurpleDeep = Color(0xFF6918C9);
  static const Color electricViolet = Color(0xFFB565FF);
  static const Color textPrimary = Color(0xFFF8F7FC);
  static const Color textMuted = Color(0xFF9E96B0);
  static const Color successPurple = Color(0xFF9B4DFF);
}

abstract final class MusicPlayTheme {
  static final ThemeData _darkInstance = _buildDark();
  static final ThemeData _lightInstance = _buildLight();

  static ThemeData dark() => _darkInstance;
  static ThemeData light() => _lightInstance;

  static ThemeData _buildDark() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: MusicPlayColors.neonPurple,
      brightness: Brightness.dark,
    );
    final colorScheme = baseScheme.copyWith(
      primary: MusicPlayColors.neonPurple,
      onPrimary: Colors.white,
      secondary: MusicPlayColors.electricViolet,
      surface: MusicPlayColors.surfaceDark,
      surfaceContainerHighest: MusicPlayColors.surfaceElevated,
      onSurface: MusicPlayColors.textPrimary,
      onSurfaceVariant: MusicPlayColors.textMuted,
      outlineVariant: MusicPlayColors.surfaceBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: MusicPlayColors.voidBlack,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: MusicPlayColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: MusicPlayColors.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: MusicPlayColors.surfaceDark,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: MusicPlayColors.electricViolet.withValues(alpha: 0.14),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: MusicPlayColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: MusicPlayColors.electricViolet.withValues(alpha: 0.24),
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: MusicPlayColors.surfaceDark,
        modalBackgroundColor: MusicPlayColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MusicPlayColors.surfaceElevated,
        hintStyle: const TextStyle(color: MusicPlayColors.textMuted),
        labelStyle: const TextStyle(color: MusicPlayColors.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: MusicPlayColors.electricViolet.withValues(alpha: 0.16),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: MusicPlayColors.electricViolet.withValues(alpha: 0.16),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: MusicPlayColors.electricViolet,
            width: 1.4,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MusicPlayColors.surfaceElevated,
        contentTextStyle: const TextStyle(color: MusicPlayColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: MusicPlayColors.neonPurple,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
    );
  }

  static ThemeData _buildLight() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: MusicPlayColors.neonPurple,
      brightness: Brightness.light,
      primary: MusicPlayColors.neonPurple,
      surface: const Color(0xFFF6F2FC),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFFAF8FF),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: MusicPlayColors.neonPurple.withValues(alpha: 0.12),
          ),
        ),
      ),
    );
  }
}

class MusicPlayBrand extends StatelessWidget {
  const MusicPlayBrand({
    this.fontSize = 24,
    this.showWaveIcon = false,
    this.centered = false,
    super.key,
  });

  final double fontSize;
  final bool showWaveIcon;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final richBrand = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Music',
            style: TextStyle(
              color: isDark ? MusicPlayColors.textPrimary : const Color(0xFF150E24),
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          TextSpan(
            text: 'Play',
            style: TextStyle(
              color: isDark
                  ? MusicPlayColors.electricViolet
                  : MusicPlayColors.neonPurple,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ],
      ),
    );

    if (!showWaveIcon) return richBrand;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: MusicPlayColors.neonPurple.withValues(alpha: 0.45),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            Icons.graphic_eq_rounded,
            size: fontSize * 1.45,
            color: MusicPlayColors.electricViolet,
          ),
        ),
        const SizedBox(height: 4),
        richBrand,
      ],
    );
  }
}

class NeonPillButton extends StatelessWidget {
  const NeonPillButton({
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.expanded = false,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool expanded;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final button = DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled
            ? const LinearGradient(
                colors: [
                  Color(0xFF9B3DFF),
                  MusicPlayColors.neonPurple,
                  MusicPlayColors.neonPurpleDeep,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: enabled ? null : MusicPlayColors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: MusicPlayColors.neonPurple.withValues(alpha: 0.42),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 18 : 26,
              vertical: compact ? 10 : 15,
            ),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, size: compact ? 18 : 20, color: Colors.white),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: enabled ? Colors.white : MusicPlayColors.textMuted,
                      fontSize: compact ? 13.5 : 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    trailingIcon,
                    size: compact ? 17 : 19,
                    color: Colors.white,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (expanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: const TextStyle(
                      color: MusicPlayColors.electricViolet,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: MusicPlayColors.electricViolet,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
