import 'package:flutter/material.dart';

import '../core/stars.dart';
import '../theme/app_theme.dart';

/// A row of stars: earned ones filled in blue, the rest outlined.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.earned, this.size = 28});

  final int earned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final blue = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: '$earned of ${Stars.max} stars',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < Stars.max; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(
                  i < earned ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: size,
                  color: i < earned ? blue : context.board.thinLine,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
