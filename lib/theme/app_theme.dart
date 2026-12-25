import 'package:flutter/material.dart';

/// The three looks a player can pick in Settings → Theme.
enum AppThemeChoice {
  white('White'),
  amber('Amber'),
  black('Black');

  const AppThemeChoice(this.label);

  final String label;

  static AppThemeChoice fromName(String? name) =>
      AppThemeChoice.values.firstWhere((t) => t.name == name, orElse: () => AppThemeChoice.white);
}

/// Colours and line weights for the board, one set per theme.
@immutable
class BoardColors extends ThemeExtension<BoardColors> {
  const BoardColors({
    required this.paper,
    required this.givenFill,
    required this.thinLine,
    required this.thickLine,
    required this.outerLine,
    required this.thickWidth,
    required this.outerWidth,
    required this.givenInk,
    required this.givenWeight,
    required this.playerInk,
    required this.noteInk,
    required this.selected,
    required this.selectedInk,
    required this.peer,
    required this.peerGiven,
    required this.sameNumber,
    required this.error,
  });

  /// Empty cells.
  final Color paper;

  /// Cells holding a given number (the same as [paper] when not shaded).
  final Color givenFill;
  final Color thinLine;
  final Color thickLine;
  final Color outerLine;
  final double thickWidth;
  final double outerWidth;
  final Color givenInk;
  final FontWeight givenWeight;
  final Color playerInk;
  final Color noteInk;
  final Color selected;

  /// Number colour on the selected cell.
  final Color selectedInk;

  /// Row, column and box of the selected cell.
  final Color peer;

  /// A given cell inside the selected cell's row, column or box.
  final Color peerGiven;
  final Color sameNumber;
  final Color error;

  /// White: white board on a light ash page, blue selection.
  static const white = BoardColors(
    paper: Color(0xFFFFFFFF),
    givenFill: Color(0xFFFFFFFF),
    thinLine: Color(0xFFD5D9E0),
    thickLine: Color(0xFF4A4F59),
    outerLine: Color(0xFF4A4F59),
    thickWidth: 2,
    outerWidth: 2,
    givenInk: Color(0xFF2B2F36),
    givenWeight: FontWeight.w400,
    playerInk: Color(0xFF2E62D9),
    noteInk: Color(0xFF8A919C),
    selected: Color(0xFF8CB3FA),
    selectedInk: Color(0xFF1B2A4A),
    peer: Color(0xFFE9ECF1),
    peerGiven: Color(0xFFE9ECF1),
    sameNumber: Color(0xFFADC9FB),
    error: Color(0xFFD93025),
  );

  /// Amber: grey given cells with bold numbers, cream highlight, orange
  /// selected cell, heavy black frame.
  static const amber = BoardColors(
    paper: Color(0xFFFFFFFF),
    givenFill: Color(0xFFE0E0E0),
    thinLine: Color(0xFFADADAD),
    thickLine: Color(0xFF9A9A9A),
    outerLine: Color(0xFF151515),
    thickWidth: 3,
    outerWidth: 4,
    givenInk: Color(0xFF151515),
    givenWeight: FontWeight.w700,
    playerInk: Color(0xFFB85C00),
    noteInk: Color(0xFF8A7A60),
    selected: Color(0xFFFF9800),
    selectedInk: Color(0xFF151515),
    peer: Color(0xFFF9E8C3),
    peerGiven: Color(0xFFD3C8B4),
    sameNumber: Color(0xFFFFC46B),
    error: Color(0xFFD32F2F),
  );

  /// Black: near-black board for low light.
  static const black = BoardColors(
    paper: Color(0xFF141414),
    givenFill: Color(0xFF141414),
    thinLine: Color(0xFF2E2E2E),
    thickLine: Color(0xFF8A8A8A),
    outerLine: Color(0xFF8A8A8A),
    thickWidth: 2,
    outerWidth: 2,
    givenInk: Color(0xFFEDEDED),
    givenWeight: FontWeight.w400,
    playerInk: Color(0xFF82AFFF),
    noteInk: Color(0xFF8C8C8C),
    selected: Color(0xFF2C4F8F),
    selectedInk: Color(0xFFFFFFFF),
    peer: Color(0xFF222222),
    peerGiven: Color(0xFF222222),
    sameNumber: Color(0xFF25406F),
    error: Color(0xFFFF6B6B),
  );

  @override
  BoardColors copyWith() => this;

  @override
  BoardColors lerp(ThemeExtension<BoardColors>? other, double t) {
    if (other is! BoardColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    double num(double a, double b) => a + (b - a) * t;
    return BoardColors(
      paper: mix(paper, other.paper),
      givenFill: mix(givenFill, other.givenFill),
      thinLine: mix(thinLine, other.thinLine),
      thickLine: mix(thickLine, other.thickLine),
      outerLine: mix(outerLine, other.outerLine),
      thickWidth: num(thickWidth, other.thickWidth),
      outerWidth: num(outerWidth, other.outerWidth),
      givenInk: mix(givenInk, other.givenInk),
      givenWeight: t < 0.5 ? givenWeight : other.givenWeight,
      playerInk: mix(playerInk, other.playerInk),
      noteInk: mix(noteInk, other.noteInk),
      selected: mix(selected, other.selected),
      selectedInk: mix(selectedInk, other.selectedInk),
      peer: mix(peer, other.peer),
      peerGiven: mix(peerGiven, other.peerGiven),
      sameNumber: mix(sameNumber, other.sameNumber),
      error: mix(error, other.error),
    );
  }
}

class AppTheme {
  /// Roboto, a clean thin sans, for the board, number pad and all UI text.
  static const numberFont = 'AppSans';
  static const uiFont = 'AppSans';

  /// Playfair Display, used for the "Incredible Sudoku" title.
  static const titleFont = 'AppTitle';

  static ThemeData of(AppThemeChoice choice) => switch (choice) {
        AppThemeChoice.white => _build(
            brightness: Brightness.light,
            accent: const Color(0xFF1E5BB8),
            background: const Color(0xFFF4F5F8),
            surface: const Color(0xFFFFFFFF),
            board: BoardColors.white,
          ),
        AppThemeChoice.amber => _build(
            brightness: Brightness.light,
            accent: const Color(0xFFD97A00),
            background: const Color(0xFFF7F5F0),
            surface: const Color(0xFFFFFFFF),
            board: BoardColors.amber,
          ),
        AppThemeChoice.black => _build(
            brightness: Brightness.dark,
            accent: const Color(0xFF82AFFF),
            background: const Color(0xFF000000),
            surface: const Color(0xFF141414),
            board: BoardColors.black,
          ),
      };

  static ThemeData _build({
    required Brightness brightness,
    required Color accent,
    required Color background,
    required Color surface,
    required BoardColors board,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ).copyWith(primary: accent, surface: surface);

    return ThemeData(
      useMaterial3: true,
      fontFamily: uiFont,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: board.givenInk,
        elevation: 0,
        centerTitle: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: accent),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      extensions: [board],
    );
  }
}

extension BoardColorsX on BuildContext {
  BoardColors get board => Theme.of(this).extension<BoardColors>()!;
}

String formatTime(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  final h = m ~/ 60;
  if (h > 0) return '$h:${(m % 60).toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
