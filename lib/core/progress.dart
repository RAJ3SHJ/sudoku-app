import 'stars.dart';

/// Everything about a player's progress that is saved on the phone and,
/// once they sign in with Google, synced to the cloud.
class Progress {
  Progress({
    this.solved = 0,
    this.lost = 0,
    this.bestTime,
    Set<int>? libraryPlayed,
    Set<String>? playedPuzzles,
    this.starsCelebrated = 0,
  })  : libraryPlayed = libraryPlayed ?? {},
        playedPuzzles = playedPuzzles ?? {};

  /// Extreme puzzles solved.
  int solved;

  /// Games ended by a mistake.
  int lost;

  /// Fastest solve, in seconds.
  int? bestTime;

  /// Library puzzles already given to this player (by library index).
  final Set<int> libraryPlayed;

  /// Fingerprints of every disguised puzzle shown, so none ever repeats.
  final Set<String> playedPuzzles;

  /// Highest star count whose celebration has been shown.
  int starsCelebrated;

  int get stars => Stars.earned(solved);
  int get played => solved + lost;

  /// Records a win. Returns true if it set a new best time.
  bool recordWin(int seconds) {
    solved++;
    if (bestTime == null || seconds < bestTime!) {
      bestTime = seconds;
      return true;
    }
    return false;
  }

  void recordLoss() => lost++;

  /// Combines progress from another device: keeps the higher counts,
  /// the fastest time and every played puzzle.
  void mergeFrom(Progress other) {
    if (other.solved > solved) solved = other.solved;
    if (other.lost > lost) lost = other.lost;
    final theirs = other.bestTime;
    if (theirs != null && (bestTime == null || theirs < bestTime!)) bestTime = theirs;
    libraryPlayed.addAll(other.libraryPlayed);
    playedPuzzles.addAll(other.playedPuzzles);
    if (other.starsCelebrated > starsCelebrated) starsCelebrated = other.starsCelebrated;
  }

  Map<String, Object?> toJson() => {
        'solved': solved,
        'lost': lost,
        'bestTime': bestTime,
        'libraryPlayed': libraryPlayed.toList(),
        'playedPuzzles': playedPuzzles.toList(),
        'starsCelebrated': starsCelebrated,
      };

  static Progress fromJson(Map<String, dynamic> j) {
    int count(Object? v) => v is num && v >= 0 ? v.toInt() : 0;
    final best = j['bestTime'];
    return Progress(
      solved: count(j['solved']),
      lost: count(j['lost']),
      bestTime: best is num && best > 0 ? best.toInt() : null,
      libraryPlayed: {
        for (final v in (j['libraryPlayed'] as List?) ?? const [])
          if (v is num) v.toInt()
      },
      playedPuzzles: Set<String>.from((j['playedPuzzles'] as List?) ?? const []),
      starsCelebrated: count(j['starsCelebrated']).clamp(0, Stars.max),
    );
  }
}
