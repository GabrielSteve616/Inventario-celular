import 'package:material_ui/material_ui.dart';

/// Tema escuro de couro e forro de maleta, com destaque âmbar.
abstract final class Maleta {
  static const background = Color(0xff12110e);
  static const panel = Color(0xff1f1d18);
  static const panelHigh = Color(0xff2a2721);
  static const border = Color(0xff3a352d);
  static const text = Color(0xffece6d8);
  static const muted = Color(0xff9b9384);
  static const amber = Color(0xffd9a441);
  static const amberInk = Color(0xff1a1408);
  static const danger = Color(0xffd0645a);
  static const ok = Color(0xff6fbf73);
  static const lining = Color(0xff222a1f);
  static const liningLine = Color(0x26a0be8c);
  static const liningDeep = Color(0xff0c0e0a);

  static ThemeData get theme {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.dark(
        primary: amber,
        onPrimary: amberInk,
        secondary: Color(0xff9fb88a),
        onSecondary: Color(0xff141a10),
        error: danger,
        surface: panel,
        onSurface: text,
        outline: border,
      ),
    );
    final round = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: .3,
        ),
        labelLarge: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: .4,
          color: text,
        ),
      ),
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panelHigh,
        labelStyle: const TextStyle(color: muted),
        hintStyle: const TextStyle(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: amber, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: panelHigh,
        selectedColor: const Color(0xff4a3a1a),
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: round,
          minimumSize: const Size(0, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: round,
          side: const BorderSide(color: border),
          minimumSize: const Size(0, 44),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: amber,
        foregroundColor: amberInk,
        shape: round,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: border),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: text,
        contentTextStyle: TextStyle(
          color: background,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(color: border),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: amber),
    );
  }
}

/// Cores da mochila Bagaggio preta: tecido, brilho, contorno claro dos
/// bolsos frontais e metal prateado dos zíperes.
class BagStyle {
  const BagStyle(this.label, this.base, this.highlight);
  final String label;
  final Color base;
  final Color highlight;

  static const piping = Color(0xffc9ccd2);
  static const silver = Color(0xffc3c8cf);
  static const silverDark = Color(0xff7d838c);

  static const black = BagStyle('Preta', Color(0xff141518), Color(0xff2e3036));

  static BagStyle of(int _) => black;
}

/// Cores da maleta de inventário: couro marrom, metal envelhecido e forro.
abstract final class CaseColors {
  static const leather = Color(0xff4a3020);
  static const leatherLight = Color(0xff73502f);
  static const leatherDark = Color(0xff26180f);
  static const metal = Color(0xffc9bfa6);
  static const metalDark = Color(0xff7c735f);
  static const lining = Color(0xff3a1416);
}

/// Fundo da aplicação: escuro com um leve brilho quente no topo.
class MaletaBackdrop extends StatelessWidget {
  const MaletaBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Maleta.background,
      gradient: RadialGradient(
        center: Alignment(-.8, -1.1),
        radius: 1.3,
        colors: [Color(0xff2a2216), Maleta.background],
      ),
    ),
    child: child,
  );
}
