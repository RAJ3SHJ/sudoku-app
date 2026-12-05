import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../core/stars.dart';
import '../theme/app_theme.dart';
import '../widgets/star_row.dart';
import 'game_screen.dart';
import 'launch.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final saved = state.savedGame;
    final progress = state.progress;
    final theme = Theme.of(context);
    final quiet = context.board.noteInk;
    final next = Stars.nextAt(progress.solved);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const AppTitle(),
              const SizedBox(height: 12),
              Text(
                'Extreme puzzles only. Logic only. No guessing.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: quiet),
              ),
              const SizedBox(height: 32),
              Center(child: StarRow(earned: progress.stars)),
              const SizedBox(height: 8),
              Text(
                Stars.title(progress.stars),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                next == null
                    ? '${progress.solved} solved · every star earned'
                    : '${progress.solved} solved · next star at $next',
                textAlign: TextAlign.center,
                style: TextStyle(color: quiet),
              ),
              if (progress.bestTime != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Best time ${formatTime(progress.bestTime!)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: quiet),
                ),
              ],
              const Spacer(),
              if (saved != null) ...[
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => GameScreen(session: saved)),
                  ),
                  child: Text('Continue puzzle ${saved.puzzleNumber}'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => launchGame(context),
                  child: const Text('New puzzle'),
                ),
              ] else
                FilledButton(
                  onPressed: () => launchGame(context),
                  child: const Text('Play'),
                ),
              const SizedBox(height: 24),
              if (state.signInAvailable) const _AccountCard(),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Incredible" in blue, larger, above "Sudoku" in ink (white in dark mode).
class AppTitle extends StatelessWidget {
  const AppTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(
            'Incredible',
            style: TextStyle(
              fontFamily: AppTheme.titleFont,
              fontWeight: FontWeight.w900,
              fontSize: 60,
              height: 1.0,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Text(
            'Sudoku',
            style: TextStyle(
              fontFamily: AppTheme.titleFont,
              fontWeight: FontWeight.w700,
              fontSize: 44,
              height: 1.1,
              color: context.board.givenInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    if (user == null) {
      return TextButton.icon(
        icon: const Icon(Icons.cloud_upload_outlined),
        label: const Text('Continue with Google to back up progress'),
        onPressed: () async {
          try {
            await state.signIn();
          } catch (e) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sign-in failed. Check your connection and try again.')),
            );
          }
        },
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          state.syncing ? Icons.cloud_sync_outlined : Icons.cloud_done_outlined,
          size: 18,
          color: context.board.noteInk,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            state.syncing
                ? 'Syncing…'
                : 'Backed up · ${user.displayName ?? user.email ?? 'Google account'}',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.board.noteInk),
          ),
        ),
      ],
    );
  }
}
