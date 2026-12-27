import 'package:flutter/material.dart';

abstract final class MusicPlayColors {
  static const Color canvasWhite = Color(0xFFFAF9FE);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color lavenderTint = Color(0xFFF0EBFE);
  static const Color lavenderSoft = Color(0xFFF6F3FF);
  static const Color lavenderBorder = Color(0xFFE5DCFB);
  static const Color royalViolet = Color(0xFF7A2CF6);
  static const Color royalVioletDeep = Color(0xFF5D15D6);
  static const Color orchidGlow = Color(0xFFA25BFF);
  static const Color inkDeep = Color(0xFF17112B);
  static const Color inkMuted = Color(0xFF655C7C);
  static const Color deepCoverBg = Color(0xFF231044);
}

abstract final class MusicPlayTheme {
  static final ThemeData _whiteInstance = _buildWhite();

  /// Tema único Branco & Violeta do MusicPlay (sem tema escuro).
  static ThemeData white() => _whiteInstance;

  static List<BoxShadow> softCardShadow({double opacity = 0.08}) => [
    BoxShadow(
      color: MusicPlayColors.royalViolet.withValues(alpha: opacity),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static ThemeData _buildWhite() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: MusicPlayColors.royalViolet,
      brightness: Brightness.light,
    );
    final colorScheme = baseScheme.copyWith(
      primary: MusicPlayColors.royalViolet,
      onPrimary: Colors.white,
      secondary: MusicPlayColors.orchidGlow,
      surface: MusicPlayColors.surfaceWhite,
      surfaceContainerHighest: MusicPlayColors.lavenderTint,
      onSurface: MusicPlayColors.inkDeep,
      onSurfaceVariant: MusicPlayColors.inkMuted,
      outlineVariant: MusicPlayColors.lavenderBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: MusicPlayColors.canvasWhite,
      iconTheme: const IconThemeData(color: MusicPlayColors.inkDeep),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: MusicPlayColors.inkDeep,
        iconTheme: IconThemeData(color: MusicPlayColors.inkDeep),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: MusicPlayColors.inkDeep,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: MusicPlayColors.surfaceWhite,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MusicPlayColors.lavenderBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: MusicPlayColors.surfaceWhite,
        titleTextStyle: const TextStyle(
          color: MusicPlayColors.inkDeep,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: const TextStyle(
          color: MusicPlayColors.inkMuted,
          fontSize: 14.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: MusicPlayColors.lavenderBorder),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: MusicPlayColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: MusicPlayColors.lavenderBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: MusicPlayColors.surfaceWhite,
        modalBackgroundColor: MusicPlayColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MusicPlayColors.lavenderTint,
        hintStyle: const TextStyle(color: MusicPlayColors.inkMuted),
        labelStyle: const TextStyle(color: MusicPlayColors.inkMuted),
        prefixIconColor: MusicPlayColors.inkDeep,
        suffixIconColor: MusicPlayColors.inkMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(22),
          borderSide: const BorderSide(
            color: MusicPlayColors.royalViolet,
            width: 1.5,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MusicPlayColors.inkDeep,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: MusicPlayColors.royalViolet,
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
}

/// Fundo branco com ondas lavanda suaves e marca-d'água atmosférica
/// da arte `Retrato Anime Neon de Música Roxa`.
class MusicPlayAppBackground extends StatelessWidget {
  const MusicPlayAppBackground({
    required this.child,
    this.imageOpacity = 0.08,
    super.key,
  });

  final Widget child;
  final double imageOpacity;

  @override
  Widget build(BuildContext context) => Material(
    color: MusicPlayColors.canvasWhite,
    child: Stack(
      fit: StackFit.expand,
      children: [
        // Onda lavanda superior suave
        Positioned(
          top: -90,
          right: -70,
          child: Container(
            width: 280,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  MusicPlayColors.orchidGlow.withValues(alpha: 0.20),
                  MusicPlayColors.canvasWhite.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        // Onda lavanda inferior suave (igual ao rodapé das telas Downloads/Perfil)
        Positioned(
          bottom: -80,
          right: -50,
          left: 60,
          child: Container(
            height: 230,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(200),
              gradient: LinearGradient(
                colors: [
                  MusicPlayColors.orchidGlow.withValues(alpha: 0.10),
                  MusicPlayColors.royalViolet.withValues(alpha: 0.18),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
        // Retrato Anime Neon de Música Roxa integrado suavemente ao fundo branco
        IgnorePointer(
          child: Opacity(
            opacity: imageOpacity,
            child: Image.asset(
              'assets/images/anime_light_bg.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, error, stackTrace) =>
                  const SizedBox.shrink(),
            ),
          ),
        ),
        Material(type: MaterialType.transparency, child: child),
      ],
    ),
  );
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
    final richBrand = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Music',
            style: TextStyle(
              color: MusicPlayColors.inkDeep,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          TextSpan(
            text: 'Play',
            style: TextStyle(
              color: MusicPlayColors.royalViolet,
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
            color: MusicPlayColors.lavenderTint,
            boxShadow: [
              BoxShadow(
                color: MusicPlayColors.royalViolet.withValues(alpha: 0.24),
                blurRadius: 22,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Icon(
            Icons.graphic_eq_rounded,
            size: fontSize * 1.35,
            color: MusicPlayColors.royalViolet,
          ),
        ),
        const SizedBox(height: 6),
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
                  Color(0xFF9142FF),
                  MusicPlayColors.royalViolet,
                  MusicPlayColors.royalVioletDeep,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: enabled ? null : MusicPlayColors.lavenderTint,
        borderRadius: BorderRadius.circular(999),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: MusicPlayColors.royalViolet.withValues(alpha: 0.34),
                  blurRadius: 18,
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
                  Icon(
                    leadingIcon,
                    size: compact ? 18 : 20,
                    color: enabled ? Colors.white : MusicPlayColors.inkMuted,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: enabled ? Colors.white : MusicPlayColors.inkMuted,
                      fontSize: compact ? 13.5 : 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    trailingIcon,
                    size: compact ? 17 : 19,
                    color: enabled ? Colors.white : MusicPlayColors.inkMuted,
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
            style: const TextStyle(
              color: MusicPlayColors.inkDeep,
              fontSize: 18,
              fontWeight: FontWeight.w800,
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
                      color: MusicPlayColors.royalViolet,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: MusicPlayColors.royalViolet,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
