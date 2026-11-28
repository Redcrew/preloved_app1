import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ---------- Brand ----------
const kBrand = Color(0xFF1B9C85); // fresh green-teal
const kBrandDark = Color(0xFF0D5C52);
const kAccent = Color(0xFFFF7A59); // warm coral

const kHeroGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF22B09A), kBrandDark],
);

/// Colors that change between light and dark mode.
extension AppPalette on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get ink => isDark ? const Color(0xFFE9F2EF) : const Color(0xFF10201C);
  Color get muted => isDark ? const Color(0xFF93A8A1) : const Color(0xFF5F746E);
  Color get card => isDark ? const Color(0xFF16211E) : Colors.white;
  Color get field => isDark ? const Color(0xFF1E2C28) : const Color(0xFFEDF2F0);
  Color get line => isDark ? const Color(0xFF263732) : const Color(0xFFE1E9E6);
  Color get tint => isDark ? const Color(0xFF133A33) : const Color(0xFFDDF3EE);
  Color get brand => isDark ? const Color(0xFF3FC2A8) : kBrand;
}

/// A soft background made from any color (works in light and dark).
Color tone(BuildContext c, Color base) => base.withValues(alpha: c.isDark ? 0.2 : 0.14);

/// Gives every text style the Plus Jakarta Sans font.
/// (Done style by style so it works with any google_fonts version.)
TextTheme _withFont(TextTheme t) {
  TextStyle? f(TextStyle? s) =>
      s == null ? null : GoogleFonts.plusJakartaSans(textStyle: s);
  return t.copyWith(
    displayLarge: f(t.displayLarge),
    displayMedium: f(t.displayMedium),
    displaySmall: f(t.displaySmall),
    headlineLarge: f(t.headlineLarge),
    headlineMedium: f(t.headlineMedium),
    headlineSmall: f(t.headlineSmall),
    titleLarge: f(t.titleLarge),
    titleMedium: f(t.titleMedium),
    titleSmall: f(t.titleSmall),
    bodyLarge: f(t.bodyLarge),
    bodyMedium: f(t.bodyMedium),
    bodySmall: f(t.bodySmall),
    labelLarge: f(t.labelLarge),
    labelMedium: f(t.labelMedium),
    labelSmall: f(t.labelSmall),
  );
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: kBrand, brightness: b);
  final scheme = base.copyWith(
    primary: dark ? const Color(0xFF3FC2A8) : kBrand,
    onPrimary: dark ? const Color(0xFF06231D) : Colors.white,
    secondary: kAccent,
  );
  final ink = dark ? const Color(0xFFE9F2EF) : const Color(0xFF10201C);
  final textTheme = _withFont(ThemeData(brightness: b).textTheme)
      .apply(bodyColor: ink, displayColor: ink);

  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF0C1311) : const Color(0xFFF3F7F5),
    textTheme: textTheme,
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      for (final p in TargetPlatform.values) p: const ZoomPageTransitionsBuilder(),
    }),
  );
}

BoxDecoration cardDecoration(BuildContext context, {double radius = 20}) {
  return BoxDecoration(
    color: context.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: context.line),
    boxShadow: context.isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
  );
}

InputDecoration inputDeco(
  BuildContext context,
  String label, {
  IconData? icon,
  String? hint,
  Widget? suffix,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon),
    suffixIcon: suffix,
    filled: true,
    fillColor: context.field,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: context.brand, width: 1.6),
    ),
  );
}

// ---------- Categories ----------
class Cat {
  final String name;
  final IconData icon;
  final Color color;
  const Cat(this.name, this.icon, this.color);

  Color bg(BuildContext c) => color.withValues(alpha: c.isDark ? 0.22 : 0.13);
}

const categories = [
  Cat('Furniture', Icons.chair_alt_outlined, Color(0xFFC0804F)),
  Cat('Appliances', Icons.kitchen_outlined, Color(0xFF3B82D6)),
  Cat('Clothing', Icons.checkroom_outlined, Color(0xFFD6568A)),
  Cat('Books', Icons.menu_book_outlined, Color(0xFF7C6AE0)),
  Cat('School supplies', Icons.backpack_outlined, Color(0xFFE09A1A)),
  Cat('Decor', Icons.local_florist_outlined, Color(0xFF2FA46A)),
  Cat('Others', Icons.category_outlined, Color(0xFF6F8A99)),
];

Cat catFor(String name) =>
    categories.firstWhere((c) => c.name == name, orElse: () => categories.last);
