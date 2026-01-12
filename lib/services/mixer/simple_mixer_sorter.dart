import '../../models/mixer_tournament_models.dart';
import 'mixer_sorting_strategy.dart';

/// SIMPLE Mixer Tournament Sorter
///
/// NO POINTS SYSTEM. Just simple data structures:
/// 1. sitOutQueue: List tracking sit-out order (who should sit next)
/// 2. ITERATIVELY pick best match, rotate queue, repeat
///
/// Works for: tournament start, random set added, play now, next up, etc.
class SimpleMixerSorter implements MixerSortingStrategy {
  @override
  SortingResult sortSchedule({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
    List<String>? persistedSitOutQueue,
  }) {
    // ========================================
    // STEP 1: Separate matches by status
    // ========================================
    final doneMatches = <PadelMatch>[];
    final currentMatches = <PadelMatch>[];
    final upcomingMatches = <PadelMatch>[];

    for (final match in allSets) {
      if (match.status == 'done') {
        doneMatches.add(match);
      } else if (match.status == 'current') {
        currentMatches.add(match);
      } else {
        upcomingMatches.add(match);
      }
    }

    // Sort done matches by finish time (ascending), then by original index
    doneMatches.sort((a, b) {
      if (a.finishedAt != null && b.finishedAt != null) {
        return a.finishedAt!.compareTo(b.finishedAt!);
      } else if (a.finishedAt != null) {
        return 1; // Completed with timestamp goes last (most recent)
      } else if (b.finishedAt != null) {
        return -1;
      }
      return a.originalIndex.compareTo(b.originalIndex);
    });

    // ========================================
    // STEP 2: Build sit-out queue from done + current matches
    // ========================================
    var sitOutQueue = List<String>.from(persistedSitOutQueue ?? allPlayers);

    // Validate queue has all players
    if (sitOutQueue.length != allPlayers.length ||
        !Set.from(sitOutQueue).containsAll(allPlayers)) {
      sitOutQueue = List<String>.from(allPlayers);
    }

    // Rotate queue based on who sat in done matches
    // For 6-player and 7-player, rotate ALL sitters (not just first one)
    for (final match in doneMatches) {
      final allSitters =
          match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      for (final sitter in allSitters) {
        if (sitOutQueue.contains(sitter)) {
          sitOutQueue.remove(sitter);
          sitOutQueue.add(sitter);
        }
      }
    }

    // Also rotate for current match sitters
    for (final match in currentMatches) {
      final allSitters =
          match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      for (final sitter in allSitters) {
        if (sitOutQueue.contains(sitter)) {
          sitOutQueue.remove(sitter);
          sitOutQueue.add(sitter);
        }
      }
    }

    // ========================================
    // STEP 2.5: Build play counts for 6-player format
    // ========================================
    final playCounts = <String, int>{};
    for (final player in allPlayers) {
      playCounts[player] = 0;
    }

    // Count from done matches
    for (final match in doneMatches) {
      for (final player in [...match.team1, ...match.team2]) {
        playCounts[player] = (playCounts[player] ?? 0) + 1;
      }
    }

    // Count from current match (if any)
    for (final match in currentMatches) {
      for (final player in [...match.team1, ...match.team2]) {
        playCounts[player] = (playCounts[player] ?? 0) + 1;
      }
    }

    // ========================================
    // STEP 3: ITERATIVELY sort upcoming matches
    // ========================================
    // Pick one match at a time, then rotate queue, then pick next
    // This ensures proper rotation: 1,2,3,4,5,1,2,3,4,5...

    final sortedUpcoming = <PadelMatch>[];
    final remaining = List<PadelMatch>.from(upcomingMatches);
    final virtualQueue = List<String>.from(sitOutQueue);

    // Track last played teams to avoid consecutive repeats
    Set<String> lastTeams = {};

    // Initialize from last done or current match
    if (currentMatches.isNotEmpty) {
      lastTeams = _getTeams(currentMatches.last).toSet();
    } else if (doneMatches.isNotEmpty) {
      lastTeams = _getTeams(doneMatches.last).toSet();
    }

    while (remaining.isNotEmpty) {
      // STEP 3.1: Determine who should sit next
      Set<String>? targetSitters;
      int numSitters = 0;

      if (allPlayers.length == 6) {
        numSitters = 2; // 6-player: 2 sit, 4 play
      } else if (allPlayers.length == 7) {
        numSitters = 3; // 7-player: 3 sit, 4 play
      }

      if (numSitters > 0) {
        // FOR 6-PLAYER & 7-PLAYER: Use sit-out count tracking
        // Track how many times each player has sat in the CURRENT sorting iteration
        final sitOutCounts = <String, int>{};
        for (final player in allPlayers) {
          sitOutCounts[player] = 0;
        }

        // Count sit-outs from already-sorted upcoming matches
        for (final match in sortedUpcoming) {
          final sitters =
              match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
          for (final sitter in sitters) {
            sitOutCounts[sitter] = (sitOutCounts[sitter] ?? 0) + 1;
          }
        }

        // Calculate a composite score for each player
        // Lower score = should sit sooner
        final playerScores = <String, double>{};
        final playerLastPlayed = <String, DateTime>{};

        // Find last played time for each player from DONE matches
        // (Current match players are playing NOW, so they shouldn't sit yet unless rotating from current)
        for (final match in doneMatches) {
           if (match.finishedAt != null) {
             for (final p in [...match.team1, ...match.team2]) {
               // Keep the LATEST finish time for the player
               if (playerLastPlayed[p] == null || match.finishedAt!.isAfter(playerLastPlayed[p]!)) {
                 playerLastPlayed[p] = match.finishedAt!;
               }
             }
           }
        }
        
        for (final player in allPlayers) {
          final sitCount = sitOutCounts[player] ?? 0;
          final playCount = playCounts[player] ?? 0;
          final queuePos = virtualQueue.indexOf(player);
          
          // Time factor: longer since last played = lower score = sit sooner
          // We use inverted timestamp (earlier time = smaller value = sit sooner?) 
          // Wait, "should set out" means they just played? 
          // "last match to be finished should be at the end" -> meaning new ones at bottom.
          // "who should set out" -> usually people who just played or have played most.
          // The USER said: "make sure to use the last finished time when you are sorting who should set out"
          // This implies: recent finish -> sit out? OR early finish -> play next?
          // Standard logic: You play, you finish, you go to back of queue (sit out).
          // So MORE RECENT finish time = HIGHER chance to sit out.
          
          double timeScore = 0;
          if (playerLastPlayed[player] != null) {
             // Milliseconds since epoch - larger means more recent.
             // We want More Recent -> Lower Score (Sit Sooner).
             // But existing score logic is: Lower Score -> Sit First.
             // Existing: sitCount * 10000 (High sit count -> High Score -> Sit Last/Play Next)
             // So Recent Finish -> Low Score -> Sit First.
             // So we subtract time?
             // No, High Timestamp = Recent.
             // We want High Timestamp -> Low Score.
             // So: -Timestamp.
             timeScore = playerLastPlayed[player]!.millisecondsSinceEpoch.toDouble() * 0.0000001; 
             // Scale down to avoid overflowing or dominating sitCount improperly?
             // Actually, queue position usually handles rotation.
             // Let's add it as a secondary factor after sitCount but before random queue.
          }

          // Score formula:
          // 1. Sit Count (High = Played Less/Sat More = Don't Sit) -> Positive
          // 2. Play Count (High = Played More = Sit) -> Negative
          // 3. Time (Recent = Sit) -> Negative
          
          playerScores[player] =
              (sitCount * 10000.0) - (playCount * 100.0) - timeScore + (queuePos * 0.1);
        }

        // Sort players by score (lowest score sits first)
        final sortedByScore =
            allPlayers.toList()..sort((a, b) {
              return playerScores[a]!.compareTo(playerScores[b]!);
            });

        targetSitters = sortedByScore.take(numSitters).toSet();
      }

      // STEP 3.2: Get candidate matches
      List<PadelMatch> candidateMatches;

      if (targetSitters != null && targetSitters.isNotEmpty) {
        // 6-player or 7-player: find matches where these N players sit
        final target = targetSitters;
        final expectedSitters = numSitters;

        candidateMatches =
            remaining.where((match) {
              final sittingOut =
                  match.sittingOut?.split(',').map((s) => s.trim()).toSet() ??
                  <String>{};
              return sittingOut.length == expectedSitters &&
                  target.difference(sittingOut).isEmpty;
            }).toList();

        // If no exact match, find matches with MAXIMUM overlap with target sitters
        if (candidateMatches.isEmpty) {
          int maxOverlap = 0;

          // First pass: find the maximum overlap count
          for (final match in remaining) {
            final sittingOut =
                match.sittingOut?.split(',').map((s) => s.trim()).toSet() ??
                <String>{};
            final overlap = target.intersection(sittingOut).length;
            if (overlap > maxOverlap) {
              maxOverlap = overlap;
            }
          }

          // Second pass: get all matches with maximum overlap
          if (maxOverlap > 0) {
            candidateMatches =
                remaining.where((match) {
                  final sittingOut =
                      match.sittingOut
                          ?.split(',')
                          .map((s) => s.trim())
                          .toSet() ??
                      <String>{};
                  return target.intersection(sittingOut).length == maxOverlap;
                }).toList();
          }
        }
      } else {
        // 5-player or fallback: use queue order
        String? nextSitter;
        int highestPriority = 0;

        // Check if any match has priority
        for (final match in remaining) {
          if (match.queuePriority > highestPriority) {
            highestPriority = match.queuePriority;
          }
        }

        // If there's a clear priority winner, use that sitter
        if (highestPriority > 0) {
          final highPriorityMatches =
              remaining
                  .where((m) => m.queuePriority == highestPriority)
                  .toList();

          if (highPriorityMatches.length == 1) {
            nextSitter = _getSitter(highPriorityMatches.first);
          } else {
            for (final player in virtualQueue) {
              if (highPriorityMatches.any((m) => _getSitter(m) == player)) {
                nextSitter = player;
                break;
              }
            }
          }
        } else {
          nextSitter = virtualQueue.isNotEmpty ? virtualQueue.first : null;
        }

        candidateMatches =
            remaining.where((m) => _getSitter(m) == nextSitter).toList();
      }

      if (candidateMatches.isEmpty) {
        // No match found, pick any remaining match
        if (remaining.isNotEmpty) {
          sortedUpcoming.add(remaining.first);
          remaining.removeAt(0);
        }
        continue;
      }

      // STEP 3.3: Among candidates, prefer matches that don't repeat teams
      PadelMatch? bestMatch;

      // First, try to find match with NO team repeats
      for (final match in candidateMatches) {
        final teams = _getTeams(match);
        if (!teams.any((team) => lastTeams.contains(team))) {
          bestMatch = match;
          break;
        }
      }

      // If all have repeats, pick the one with highest priority, then lowest original index
      if (bestMatch == null) {
        candidateMatches.sort((a, b) {
          if (a.queuePriority != b.queuePriority) {
            return b.queuePriority.compareTo(a.queuePriority);
          }
          return a.originalIndex.compareTo(b.originalIndex);
        });
        bestMatch = candidateMatches.first;
      }

      // Add best match to sorted list
      sortedUpcoming.add(bestMatch);
      remaining.remove(bestMatch);

      // Update last teams
      lastTeams = _getTeams(bestMatch).toSet();

      // Update play counts (for 6-player fairness)
      for (final player in [...bestMatch.team1, ...bestMatch.team2]) {
        playCounts[player] = (playCounts[player] ?? 0) + 1;
      }

      // ROTATE QUEUE: move ALL sitters to back (simulate match completion)
      // For 6-player and 7-player, there are multiple sitters per match
      final allSitters =
          bestMatch.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      for (final sitter in allSitters) {
        if (virtualQueue.contains(sitter)) {
          virtualQueue.remove(sitter);
          virtualQueue.add(sitter);
        }
      }
    }

    // ========================================
    // STEP 4: Build final schedule
    // ========================================
    final sortedSchedule = <PadelMatch>[
      ...doneMatches,
      ...currentMatches,
      ...sortedUpcoming,
    ];

    return SortingResult(
      sortedSchedule: sortedSchedule,
      updatedSitOutQueue: sitOutQueue, // Return actual queue (not virtual)
    );
  }

  /// Get the sitting player from a match
  String? _getSitter(PadelMatch match) {
    if (match.sittingOut == null || match.sittingOut!.isEmpty) {
      return null;
    }
    return match.sittingOut!.split(',').first.trim();
  }

  /// Get unique team signatures from a match
  List<String> _getTeams(PadelMatch match) {
    final team1 = List<String>.from(match.team1)..sort();
    final team2 = List<String>.from(match.team2)..sort();
    return [team1.join('-'), team2.join('-')];
  }
}
