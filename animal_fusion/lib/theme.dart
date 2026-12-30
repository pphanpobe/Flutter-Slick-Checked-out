import 'package:material_ui/material_ui.dart';

const dusk = Color(0xFF35264A);
const paper = Color(0xFFFFF6DF);
const sand = Color(0xFFE2C491);
const mango = Color(0xFFFFC83D);
const cherry = Color(0xFFEF4766);
const meadow = Color(0xFFD9F2C9);
const wood = Color(0xFF6F4630);
const quiet = Color(0xFF75617F);

/// A chunky pixel frame: dark outline with stepped corners, a light edge on
/// top and a shaded one below.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({super.side, this.shine = Colors.white, this.shade = sand, this.unit = 3});

  final Color shine;
  final Color shade;

  /// Size of one "pixel" of the frame.
  final double unit;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(unit);

  @override
  PixelBorder copyWith({BorderSide? side}) =>
      PixelBorder(side: side ?? this.side, shine: shine, shade: shade, unit: unit);

  @override
  PixelBorder scale(double t) => PixelBorder(side: side.scale(t), shine: shine, shade: shade, unit: unit * t);

  /// Ends under the middle of the outline, so that the filling never peeks out
  /// where the frame falls between two screen pixels.
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..addRect(Rect.fromLTRB(rect.left + unit, rect.top + unit / 2, rect.right - unit, rect.bottom - unit / 2))
    ..addRect(Rect.fromLTRB(rect.left + unit / 2, rect.top + unit, rect.right - unit / 2, rect.bottom - unit));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addRect(rect.deflate(unit));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final line = Paint()..color = dusk, u = unit, r = rect;
    canvas
      ..drawRect(Rect.fromLTWH(r.left + u, r.top + u, r.width - 2 * u, u), Paint()..color = shine)
      ..drawRect(Rect.fromLTWH(r.left + u, r.bottom - 2 * u, r.width - 2 * u, u), Paint()..color = shade)
      ..drawRect(Rect.fromLTWH(r.left + u, r.top, r.width - 2 * u, u), line)
      ..drawRect(Rect.fromLTWH(r.left + u, r.bottom - u, r.width - 2 * u, u), line)
      ..drawRect(Rect.fromLTWH(r.left, r.top + u, u, r.height - 2 * u), line)
      ..drawRect(Rect.fromLTWH(r.right - u, r.top + u, u, r.height - 2 * u), line);
  }

  @override
  bool operator ==(Object other) =>
      other is PixelBorder && other.side == side && other.shine == shine && other.shade == shade && other.unit == unit;

  @override
  int get hashCode => Object.hash(side, shine, shade, unit);
}

const goldFrame = PixelBorder(shine: Color(0xFFFFE9A0), shade: Color(0xFFE09A1E));

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
      seedColor: mango, primary: mango, onPrimary: dusk, surface: paper, onSurface: dusk, onSurfaceVariant: quiet);
  const label = TextStyle(fontFamily: 'Mali', fontSize: 17, height: 1.3, fontWeight: FontWeight.w700);
  return ThemeData(
    colorScheme: scheme,
    visualDensity: VisualDensity.standard,
    fontFamily: 'Mali',
    scaffoldBackgroundColor: paper,
    // Thai tone marks need more line height than the Material defaults.
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 25, height: 1.4, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w700),
      bodyMedium: TextStyle(fontSize: 15, height: 1.5),
      bodySmall: TextStyle(fontSize: 13, height: 1.4),
    ).apply(bodyColor: dusk, displayColor: dusk),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          backgroundColor: mango,
          foregroundColor: dusk,
          disabledBackgroundColor: sand,
          shape: goldFrame,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          textStyle: label),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
          backgroundColor: paper,
          foregroundColor: dusk,
          shape: const PixelBorder(),
          side: BorderSide.none,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          textStyle: label),
    ),
    bottomSheetTheme:
        const BottomSheetThemeData(backgroundColor: paper, showDragHandle: true, shape: RoundedRectangleBorder()),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: dusk,
      behavior: SnackBarBehavior.floating,
      shape: PixelBorder(shine: dusk, shade: dusk),
      contentTextStyle: TextStyle(fontFamily: 'Mali', fontSize: 16, height: 1.4, fontWeight: FontWeight.w700, color: Colors.white),
    ),
  );
}
