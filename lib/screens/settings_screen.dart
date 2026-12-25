import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _Header('Theme'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                for (final t in AppThemeChoice.values) ...[
                  if (t != AppThemeChoice.values.first) const SizedBox(width: 12),
                  Expanded(
                    child: _ThemeCard(
                      choice: t,
                      selected: state.theme == t,
                      onTap: () => state.setTheme(t),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (state.signInAvailable) ...[
            const _Header('Account'),
            if (user == null)
              ListTile(
                leading: const Icon(Icons.login),
                title: const Text('Continue with Google'),
                subtitle: const Text('Back up progress and keep it on a new phone'),
                onTap: () => state.signIn().catchError((_) {}),
              )
            else ...[
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(user.displayName ?? 'Google account'),
                subtitle: Text(user.email ?? ''),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                subtitle: const Text('Progress stays on this phone'),
                onTap: state.signOut,
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                title: Text('Delete account',
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
                subtitle: const Text('Removes your account, cloud backup and progress'),
                onTap: () => _confirmDelete(context, state),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AppState state) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your account, your cloud backup and all '
          'progress on this phone. It cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await state.deleteAccount();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Account deleted')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete the account. Try again online.')),
        );
      }
    }
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

/// A small sample of the board in one theme: a given number, the cream or
/// ash highlight, and the selected cell.
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.choice, required this.selected, required this.onTap});

  final AppThemeChoice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = AppTheme.of(choice).extension<BoardColors>()!;
    final accent = Theme.of(context).colorScheme.primary;

    // 3 x 3 sample: (fill, number, isGiven)
    final cells = <(Color, String, bool)>[
      (b.givenFill, '6', true),
      (b.paper, '', false),
      (b.paper, '4', false),
      (b.peer, '', false),
      (b.selected, '', false),
      (b.peerGiven, '7', true),
      (b.paper, '', false),
      (b.givenFill, '2', true),
      (b.paper, '', false),
    ];

    return Semantics(
      button: true,
      selected: selected,
      label: '${choice.label} theme',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accent : Theme.of(context).dividerColor,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: b.outerLine, width: b.outerWidth / 2 + 1),
                  ),
                  child: GridView.count(
                    crossAxisCount: 3,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final (fill, n, given) in cells)
                        Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: fill,
                            border: Border.all(color: b.thinLine, width: 0.5),
                          ),
                          child: Text(
                            n,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: b.givenWeight,
                              color: given ? b.givenInk : b.playerInk,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_circle, size: 16, color: accent),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    choice.label,
                    style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w400),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
