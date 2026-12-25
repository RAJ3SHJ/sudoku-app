import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'core/game_session.dart';
import 'core/local_store.dart';
import 'core/progress.dart';
import 'core/puzzle_library.dart';
import 'core/stars.dart';
import 'core/sudoku_generator.dart' show GeneratedPuzzle;
import 'services/auth_service.dart';
import 'services/cloud_sync.dart';
import 'theme/app_theme.dart';

/// What happened when a game was won.
class WinOutcome {
  WinOutcome({
    required this.seconds,
    required this.newBest,
    required this.solved,
    required this.newStars,
  });

  final int seconds;
  final bool newBest;

  /// Total puzzles solved, including this one.
  final int solved;

  /// The star count just reached, or null if no new star was earned.
  final int? newStars;
}

/// App-wide state: progress, settings, the saved game and the signed-in user.
class AppState extends ChangeNotifier {
  AppState({required this.store, required this.auth, CloudSync? cloud, Random? random})
      : _cloud = auth.available ? (cloud ?? CloudSync()) : null,
        _rng = random ?? Random() {
    progress = store.loadProgress();
    theme = store.loadTheme();
    savedGame = store.loadSavedGame();
    _authSub = auth.userChanges().listen(_onUserChanged);
  }

  final LocalStore store;
  final AuthService auth;
  final CloudSync? _cloud;
  final Random _rng;
  StreamSubscription<User?>? _authSub;
  PuzzleLibrary? _library;

  late Progress progress;
  late AppThemeChoice theme;
  GameSession? savedGame;
  User? user;
  bool syncing = false;

  bool get signInAvailable => auth.available;

  // ---------- Games ----------

  /// Gives the player a new Extreme puzzle from the built-in library, in a
  /// fresh disguise they have never seen.
  Future<GameSession> startGame() async {
    final library = _library ??= await PuzzleLibrary.load();
    final base = library.pick(progress.solved, progress.libraryPlayed, _rng);

    var shown = PuzzleLibrary.disguised(base, _rng);
    for (var k = 0; k < 10; k++) {
      if (!progress.playedPuzzles.contains(GeneratedPuzzle.fingerprintOf(shown.puzzle))) break;
      shown = PuzzleLibrary.disguised(base, _rng);
    }

    progress.libraryPlayed.add(base.index);
    if (progress.libraryPlayed.length >= library.length) progress.libraryPlayed.clear();
    progress.playedPuzzles.add(GeneratedPuzzle.fingerprintOf(shown.puzzle));
    await store.saveProgress(progress);

    final session = GameSession(
      puzzleNumber: progress.played + 1,
      puzzle: shown.puzzle,
      solution: shown.solution,
    );
    await saveGame(session);
    return session;
  }

  /// Auto-save, called after every move and when the app goes to background.
  Future<void> saveGame(GameSession s) async {
    savedGame = s;
    await store.saveGame(s);
    notifyListeners();
  }

  Future<void> gameLost() async {
    progress.recordLoss();
    savedGame = null;
    await store.clearSavedGame();
    await store.saveProgress(progress);
    notifyListeners();
    unawaited(_pushToCloud());
  }

  Future<WinOutcome> gameWon(GameSession s) async {
    final starsBefore = progress.stars;
    final newBest = progress.recordWin(s.elapsedSeconds);
    savedGame = null;
    await store.clearSavedGame();
    await store.saveProgress(progress);
    notifyListeners();
    unawaited(_pushToCloud());

    final starsNow = progress.stars;
    return WinOutcome(
      seconds: s.elapsedSeconds,
      newBest: newBest,
      solved: progress.solved,
      newStars: starsNow > starsBefore && starsNow > progress.starsCelebrated ? starsNow : null,
    );
  }

  Future<void> markStarsCelebrated(int stars) async {
    progress.starsCelebrated = stars.clamp(0, Stars.max);
    await store.saveProgress(progress);
    unawaited(_pushToCloud());
  }

  // ---------- Settings ----------

  Future<void> setTheme(AppThemeChoice t) async {
    theme = t;
    await store.saveTheme(t);
    notifyListeners();
  }

  // ---------- Google sign-in and cloud backup ----------

  Future<void> signIn() async {
    await auth.signInWithGoogle();
    // _onUserChanged runs the first sync.
  }

  Future<void> signOut() async {
    await auth.signOut();
  }

  /// Deletes the cloud backup, the Google-linked account and the progress
  /// saved on this phone.
  Future<void> deleteAccount() async {
    final uid = user?.uid;
    if (uid != null) await _cloud?.delete(uid);
    await auth.deleteAccount();
    await store.clearAll();
    progress = Progress();
    savedGame = null;
    notifyListeners();
  }

  Future<void> _onUserChanged(User? u) async {
    user = u;
    notifyListeners();
    if (u != null) await _syncDown(u.uid);
  }

  /// Merges cloud progress with this phone's, then saves the result in both
  /// places. Keeps the higher counts and the fastest time from either.
  Future<void> _syncDown(String uid) async {
    final cloud = _cloud;
    if (cloud == null) return;
    syncing = true;
    notifyListeners();
    try {
      final remote = await cloud.fetch(uid);
      if (remote != null) progress.mergeFrom(remote);
      await store.saveProgress(progress);
      await cloud.push(uid, progress);
    } catch (e) {
      debugPrint('Cloud sync failed, will retry later: $e');
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> _pushToCloud() async {
    final uid = user?.uid;
    final cloud = _cloud;
    if (uid == null || cloud == null) return;
    try {
      await cloud.push(uid, progress);
    } catch (e) {
      debugPrint('Cloud push failed: $e');
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
