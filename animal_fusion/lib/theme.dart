import 'package:material_ui/material_ui.dart';

const leaf = Color(0xFF1F6B4F);
const leafDark = Color(0xFF14432F);
const sprout = Color(0xFFDDEBD5);
const paper = Color(0xFFF4F8EF);
const mango = Color(0xFFFFB52E);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: leaf, primary: leaf, surface: paper, onSurface: leafDark);
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Mali',
    scaffoldBackgroundColor: paper,
    // Thai tone marks need more line height than the Material defaults.
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 26, height: 1.4, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w700),
      bodyMedium: TextStyle(fontSize: 15, height: 1.5),
      bodySmall: TextStyle(fontSize: 13, height: 1.4),
    ).apply(bodyColor: leafDark, displayColor: leafDark),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        textStyle: const TextStyle(fontFamily: 'Mali', fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: sprout),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: paper, showDragHandle: true),
  );
}
