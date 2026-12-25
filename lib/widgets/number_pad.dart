import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tool row (undo, erase, notes, hint) plus the 1-9 number buttons.
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.onNumber,
    required this.onUndo,
    required this.onErase,
    required this.onToggleNotes,
    required this.onHint,
    required this.notesMode,
    required this.undosLeft,
    required this.hintsLeft,
    required this.remaining,
    this.enabled = true,
  });

  final ValueChanged<int> onNumber;
  final VoidCallback? onUndo;
  final VoidCallback onErase;
  final VoidCallback onToggleNotes;
  final VoidCallback? onHint;
  final bool notesMode;
  final int undosLeft;
  final int hintsLeft;

  /// How many of each number are still to be placed (index 1..9).
  /// A number with none left is dimmed.
  final List<int> remaining;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Tool(icon: Icons.undo, label: 'Undo', badge: '$undosLeft', onTap: enabled ? onUndo : null),
            _Tool(icon: Icons.backspace_outlined, label: 'Erase', onTap: enabled ? onErase : null),
            _Tool(
              icon: Icons.edit_outlined,
              label: notesMode ? 'Notes on' : 'Notes',
              active: notesMode,
              onTap: enabled ? onToggleNotes : null,
            ),
            _Tool(icon: Icons.lightbulb_outline, label: 'Hint', badge: '$hintsLeft', onTap: enabled ? onHint : null),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var n = 1; n <= 9; n++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: AspectRatio(
                    aspectRatio: 0.62,
                    child: _NumberKey(
                      n: n,
                      left: remaining[n],
                      notesMode: notesMode,
                      onTap: enabled && remaining[n] > 0 ? () => onNumber(n) : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A white key with a soft shadow: the number in blue, and below it how
/// many of that number are still to place.
class _NumberKey extends StatelessWidget {
  const _NumberKey({required this.n, required this.left, required this.notesMode, this.onTap});

  final int n;
  final int left;
  final bool notesMode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final blue = context.board.playerInk;
    final board = context.board;
    final done = left <= 0;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: board.paper,
        borderRadius: BorderRadius.circular(10),
        boxShadow: dark
            ? null
            : const [BoxShadow(color: Color(0x1F1B2433), blurRadius: 6, offset: Offset(0, 2))],
        border: dark ? Border.all(color: board.thinLine) : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$n',
                style: TextStyle(
                  fontFamily: AppTheme.numberFont,
                  fontSize: notesMode ? 24 : 34,
                  fontWeight: FontWeight.w400,
                  height: 1.0,
                  color: done ? board.thinLine : (notesMode ? board.noteInk : blue),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                done ? '' : '$left',
                style: TextStyle(fontSize: 12, height: 1.0, color: board.noteInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({required this.icon, required this.label, this.badge, this.active = false, this.onTap});

  final IconData icon;
  final String label;
  final String? badge;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final blue = Theme.of(context).colorScheme.primary;
    final board = context.board;
    final color = onTap == null ? board.thinLine : (active ? blue : board.givenInk);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: badge != null,
              label: Text(badge ?? ''),
              backgroundColor: blue,
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
