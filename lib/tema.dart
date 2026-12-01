import 'package:material_ui/material_ui.dart';

/// Colores de ObraControl (los mismos de la página web).
class Colores {
  static const amarillo = Color(0xFFFFD21F);
  static const antracita = Color(0xFF202220);
  static const antracita2 = Color(0xFF292D2A);
  static const cemento = Color(0xFFF0F1ED);
  static const cementoClaro = Color(0xFFF6F7F3);
  static const linea = Color(0xFFD6D9D2);
  static const suave = Color(0xFF5F645E);
  static const verde = Color(0xFF2E7D45);
  static const rojo = Color(0xFFB3261E);
  static const azul = Color(0xFF2F5D8A);
  static const naranja = Color(0xFFB76E00);
}

ThemeData temaObraControl() {
  final base = ColorScheme.fromSeed(
    seedColor: Colores.amarillo,
    primary: Colores.antracita,
    onPrimary: Colors.white,
    secondary: Colores.amarillo,
    onSecondary: Colores.antracita,
    surface: Colors.white,
    error: Colores.rojo,
  );

  return ThemeData(
    colorScheme: base,
    scaffoldBackgroundColor: Colores.cemento,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colores.antracita,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Colores.linea),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Colores.amarillo,
        foregroundColor: Colores.antracita,
        minimumSize: const Size.fromHeight(48),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colores.antracita,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: Colores.linea),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colores.linea)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colores.linea)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colores.antracita, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Colores.amarillo,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: Colors.white,
      unselectedLabelColor: Color(0xFFBFC1BC),
      indicatorColor: Colores.amarillo,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
