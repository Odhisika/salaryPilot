import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// SalaryPilot Design System
/// Netflix-level UI: deep blacks/sharp whites, signature green accent
class SPTheme {
  SPTheme._();

  // ── Colors ────────────────────────────────────────────────────────────────
  // These are now accessors that depend on the context theme
  static Color bg(BuildContext context) => Theme.of(context).scaffoldBackgroundColor;
  static Color divider(BuildContext context) => Theme.of(context).dividerTheme.color ?? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1C1C1E) : const Color(0xFFE5E5EA));
  static Color surface(BuildContext context) => Theme.of(context).cardTheme.color ?? (Theme.of(context).brightness == Brightness.dark ? darkSurface : lightSurface);
  static Color surfaceMid(BuildContext context) => Theme.of(context).extension<SPColors>()?.surfaceMid ?? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1C1C1C) : const Color(0xFFF2F2F7));
  static Color surfaceHigh(BuildContext context) => Theme.of(context).extension<SPColors>()?.surfaceHigh ?? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF252525) : const Color(0xFFE5E5EA));

  static const Color accent      = Color(0xFF00D46A); // Primary green
  static const Color accentDim   = Color(0xFF00A852); // Pressed state
  static const Color danger      = Color(0xFFFF453A); // Error / warning

  static Color textPrimary(BuildContext context) => Theme.of(context).textTheme.bodyLarge?.color ?? (Theme.of(context).brightness == Brightness.dark ? darkTextPrimary : lightTextPrimary);
  static Color textSecondary(BuildContext context) => Theme.of(context).textTheme.bodyMedium?.color ?? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF8A8A8E) : const Color(0xFF636366));
  static Color textTertiary(BuildContext context) => Theme.of(context).extension<SPColors>()?.textTertiary ?? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF3A3A3C) : const Color(0xFFC7C7CC));


  // ── Legacy Static Consts (Required for existing const constructors) ────────
  // Note: We'll have to remove 'const' from usages to make them truly dynamic.
  // For now, these remain as "defaults" but we should migrate to the methods above.
  static const Color darkBg          = Color(0xFF0A0A0A);
  static const Color darkSurface     = Color(0xFF141414);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);

  static const Color lightBg          = Color(0xFFF9F9F9);
  static const Color lightSurface     = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF000000);

  // ── Typography ────────────────────────────────────────────────────────────
  static TextStyle display(BuildContext context, double size, {Color? color, double? height, FontWeight? weight}) => TextStyle(
    fontSize: size,
    fontWeight: weight ?? FontWeight.w900,
    color: color ?? textPrimary(context),
    letterSpacing: -1,
    height: height ?? 1.1,
  );

  static TextStyle headline(BuildContext context, double size, {Color? color, double? height, FontWeight? weight}) => TextStyle(
    fontSize: size,
    fontWeight: weight ?? FontWeight.w800,
    color: color ?? textPrimary(context),
    letterSpacing: -0.5,
    height: height ?? 1.2,
  );

  static TextStyle body(BuildContext context, double size, {Color? color, double? height, FontWeight? weight}) => TextStyle(
    fontSize: size,
    fontWeight: weight ?? FontWeight.w400,
    color: color ?? textSecondary(context),
    height: height ?? 1.5,
  );

  static TextStyle label(BuildContext context, double size, {Color? color, double? height, FontWeight? weight}) => TextStyle(
    fontSize: size,
    fontWeight: weight ?? FontWeight.w600,
    color: color ?? textPrimary(context),
    letterSpacing: 0.2,
    height: height,
  );

  static TextStyle mono(BuildContext context, double size, {Color? color}) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w700,
    color: color ?? textPrimary(context),
    fontFamily: 'monospace',
    letterSpacing: -0.5,
  );

  static TextStyle caps(BuildContext context, double size, {Color? color}) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: color ?? textSecondary(context),
    letterSpacing: 1.2,
  );

  // ── Theme Definitions ─────────────────────────────────────────────────────

  static ThemeData lightTheme = _buildTheme(Brightness.light);
  static ThemeData darkTheme  = _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primaryColor = accent;
    final backgroundColor = isDark ? darkBg : lightBg;
    final surfaceColor = isDark ? darkSurface : lightSurface;
    final textColor = isDark ? darkTextPrimary : lightTextPrimary;
    final secondaryTextColor = isDark ? const Color(0xFF8A8A8E) : const Color(0xFF636366);
    final tertiaryTextColor = isDark ? const Color(0xFF3A3A3C) : const Color(0xFFC7C7CC);
    final dividerColor = isDark ? const Color(0xFF1F1F1F) : const Color(0xFFE5E5EA);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: backgroundColor,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primaryColor,
        onPrimary: isDark ? Colors.black : Colors.white,
        secondary: primaryColor,
        onSecondary: isDark ? Colors.black : Colors.white,
        error: danger,
        onError: Colors.white,
        background: backgroundColor,
        onBackground: textColor,
        surface: surfaceColor,
        onSurface: textColor,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          color: textColor, fontSize: 17,
          fontWeight: FontWeight.w700, letterSpacing: -0.2),
        iconTheme: IconThemeData(color: textColor),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accent);
          }
          return TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: secondaryTextColor);
        }),
        iconTheme: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const IconThemeData(color: accent, size: 22);
          }
          return IconThemeData(color: secondaryTextColor, size: 22);
        }),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: textColor),
        bodyMedium: TextStyle(color: secondaryTextColor),
      ),
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(color: dividerColor, space: 1, thickness: 1),
      extensions: [
        SPColors(
          surfaceMid: isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF2F2F7),
          surfaceHigh: isDark ? const Color(0xFF252525) : const Color(0xFFE5E5EA),
          textTertiary: tertiaryTextColor,
        ),
      ],
    );
  }
}

/// Custom color extension for SalaryPilot specific tokens
class SPColors extends ThemeExtension<SPColors> {
  final Color surfaceMid;
  final Color surfaceHigh;
  final Color textTertiary;

  SPColors({
    required this.surfaceMid,
    required this.surfaceHigh,
    required this.textTertiary,
  });

  @override
  ThemeExtension<SPColors> copyWith({
    Color? surfaceMid,
    Color? surfaceHigh,
    Color? textTertiary,
  }) {
    return SPColors(
      surfaceMid: surfaceMid ?? this.surfaceMid,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      textTertiary: textTertiary ?? this.textTertiary,
    );
  }

  @override
  ThemeExtension<SPColors> lerp(ThemeExtension<SPColors>? other, double t) {
    if (other is! SPColors) return this;
    return SPColors(
      surfaceMid: Color.lerp(surfaceMid, other.surfaceMid, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
    );
  }
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

class SPTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? prefix;
  final Widget? suffix;
  final String? errorText;
  final FocusNode? focusNode;
  final void Function(String)? onChanged;

  const SPTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.prefix,
    this.suffix,
    this.errorText,
    this.focusNode,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      focusNode: focusNode,
      onChanged: onChanged,
      style: SPTheme.label(context, 15, color: SPTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        labelStyle: SPTheme.body(context, 13, color: SPTheme.textSecondary(context)),
        hintStyle: SPTheme.body(context, 15, color: SPTheme.textTertiary(context)),
        errorStyle: const TextStyle(color: SPTheme.danger, fontSize: 12),
        prefixIcon: prefix,
        suffixIcon: suffix,
        filled: true,
        fillColor: SPTheme.surfaceMid(context),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.transparent),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SPTheme.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SPTheme.danger, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

class SPButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool outlined;
  final double height;

  const SPButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.outlined = false,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    if (outlined) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: OutlinedButton(
          onPressed: loading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: SPTheme.textSecondary(context),
            side: BorderSide(color: SPTheme.surfaceHigh(context), width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(label, style: SPTheme.label(context, 15, color: SPTheme.textSecondary(context))),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: SPTheme.accent,
          foregroundColor: Colors.black,
          disabledBackgroundColor: SPTheme.accent.withOpacity(0.4),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: loading
          ? const SizedBox(width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.black))
          : Text(label, style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black)),
      ),
    );
  }
}

class SPSectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SPSectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(text.toUpperCase(), style: SPTheme.caps(context, 11, color: SPTheme.textSecondary(context))),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class SPChip extends StatelessWidget {
  final String text;
  final Color? color;
  const SPChip(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? SPTheme.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withOpacity(0.25)),
      ),
      child: Text(text, style: TextStyle(
        fontSize: 11, fontWeight: FontWeight.w700, color: c)),
    );
  }
}
