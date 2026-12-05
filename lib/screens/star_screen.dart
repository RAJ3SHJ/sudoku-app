import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../core/stars.dart';
import '../theme/app_theme.dart';
import '../widgets/star_row.dart';
import 'launch.dart';

/// Shown once each time a player earns a new star.
class StarScreen extends StatefulWidget {
  const StarScreen({super.key, required this.stars});

  final int stars;

  @override
  State<StarScreen> createState() => _StarScreenState();
}

class _StarScreenState extends State<StarScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AppState>().markStarsCelebrated(widget.stars);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final solved = context.read<AppState>().progress.solved;
    final next = Stars.nextAt(solved);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(),
              StarRow(earned: widget.stars, size: 48),
              const SizedBox(height: 28),
              Text(
                Stars.title(widget.stars),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.titleFont,
                  fontWeight: FontWeight.w900,
                  fontSize: 40,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'You have solved $solved Extreme puzzles.\n\n'
                '${next == null ? 'Every star is yours.' : 'Next star at $next solved.'}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: context.board.noteInk),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => launchGame(context, replace: true),
                child: const Text('Next puzzle'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
