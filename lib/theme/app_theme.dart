import 'package:flutter/material.dart';

/// Colours used on the board, kept separate so light and dark mode each get
/// a matching set. White and light ash with blue accents.
@immutable
class BoardColors extends ThemeExtension<BoardColors> {
  const BoardColors({
    required this.paper,
    required this.thinLine,
    required this.thickLine,
    required this.givenInk,
    required this.playerInk,
    required this.noteInk,
    required this.selected,
    required this.peer,
    required this.sameNumber,
    required this.error,
  });

  final Color paper;
  final Color thinLine;
  final Color thickLine;
  final Color givenInk;
  final Color playerInk;
  final Color noteInk;
  final Color selected;
  final Color peer;
  final Color sameNumber;
  final Color error;

  // White board on a light ash page, blue for the player's numbers and
  // the selection, soft ash for the selected cell's row, column and box.
  static const light = BoardColors(
    paper: Color(0xFFFFFFFF),
    thinLine: Color(0xFFD5D9E0),
    thickLine: Color(0xFF4A4F59),
    givenInk: Color(0xFF2B2F36),
    playerInk: Color(0xFF2E62D9),
    noteInk: Color(0xFF8A919C),
    selected: Color(0xFF8CB3FA),
    peer: Color(0xFFE9ECF1),
    sameNumber: Color(0xFFADC9FB),
    error: Color(0xFFD93025),
  );

  static const dark = BoardColors(
    paper: Color(0xFF1B1E24),
    thinLine: Color(0xFF2E333C),
    thickLine: Color(0xFF9098A6),
    givenInk: Color(0xFFE6E8EC),
    playerInk: Color(0xFF8AB4FF),
    noteInk: Color(0xFF8C94A1),
    selected: Color(0xFF2C4F8F),
    peer: Color(0xFF242830),
    sameNumber: Color(0xFF27457C),
    error: Color(0xFFFF6B6B),
  );

  @override
  BoardColors copyWith() => this;

  @override
  BoardColors lerp(ThemeExtension<BoardColors>? other, double t) {
    if (other is! BoardColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return BoardColors(
      paper: mix(paper, other.paper),
      thinLine: mix(thinLine, other.thinLine),
      thickLine: mix(thickLine, other.thickLine),
      givenInk: mix(givenInk, other.givenInk),
      playerInk: mix(playerInk, other.playerInk),
      noteInk: mix(noteInk, other.noteInk),
      selected: mix(selected, other.selected),
      peer: mix(peer, other.peer),
      sameNumber: mix(sameNumber, other.sameNumber),
      error: mix(error, other.error),
    );
  }
}

class AppTheme {
  static const _blue = Color(0xFF1E5BB8);
  static const _blueDark = Color(0xFF7AB0FF);

  /// Roboto, a clean thin sans, for the board, number pad and all UI text.
  static const numberFont = 'AppSans';
  static const uiFont = 'AppSans';

  /// Playfair Display, used for the "Incredible Sudoku" title.
  static const titleFont = 'AppTitle';

  static ThemeData light() => _build(
        brightness: Brightness.light,
        accent: _blue,
        background: const Color(0xFFF4F5F8),
        surface: const Color(0xFFFFFFFF),
        board: BoardColors.light,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        accent: _blueDark,
        background: const Color(0xFF121418),
        surface: const Color(0xFF1B1E24),
        board: BoardColors.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color accent,
    required Color background,
    required Color surface,
    required BoardColors board,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _blue,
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
