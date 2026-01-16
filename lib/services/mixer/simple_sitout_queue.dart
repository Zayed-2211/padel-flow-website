import '../../models/mixer_tournament_models.dart';

/// Simple, bulletproof sit-out queue manager for mixer tournaments
///
/// CORE PRINCIPLE: The queue is a circular list. We track who has sat out
/// in completed matches, and rotate the queue accordingly.
///
/// Works for 5, 6, 7+ player tournaments (any that have sit-outs).
class SimpleSitOutQueue {
  /// Calculate the correct sit-out queue based on completed matches
  ///
  /// Algorithm:
  /// 1. Start with initial queue (all players)
  /// 2. For each COMPLETED match, process sitters and rotate queue
  /// 3. Return the current queue state
  ///
  /// This ensures perfect rotation regardless of play order.
  static List<String> calculateQueue({
    required List<String> allPlayers,
    required List<PadelMatch> allMatches,
    List<String>? initialQueue,
  }) {
    // Only applicable when there are sit-outs (5+ players for 4v4 matches)
    if (allPlayers.length < 5) {
      return [];
    }

    // Start with initial queue or default order
    final queue = List<String>.from(initialQueue ?? allPlayers);

    // Validate queue has all players
    if (queue.length != allPlayers.length) {
      // Reset to default if corrupted
      queue.clear();
      queue.addAll(allPlayers);
    }

    // Get all COMPLETED matches in chronological order
    final completedMatches =
        allMatches.where((m) => m.status == 'done').toList()
          ..sort((a, b) => a.originalIndex.compareTo(b.originalIndex));

    // For each completed match, rotate the queue based on who sat
    for (final match in completedMatches) {
      final sittingPlayers = _getSittingPlayers(match);

      // Process each sitter (1 for 5-player, 2 for 6-player, 3 for 7-player)
      for (final sitter in sittingPlayers) {
        if (queue.contains(sitter)) {
          // Move sitter to back of queue (they just sat, others should sit next)
          queue.remove(sitter);
          queue.add(sitter);
        }
      }
    }

    return queue;
  }

  /// Get the next player who should sit out
  static String? getNextSitter(List<String> queue) {
    return queue.isNotEmpty ? queue[0] : null;
  }

  /// Simulate what the queue will be after N more matches complete
  static List<String> simulateQueueAfterMatches({
    required List<String> currentQueue,
    required int matchCount,
    required int sittersPerMatch,
  }) {
    final queue = List<String>.from(currentQueue);

    for (int i = 0; i < matchCount; i++) {
      // For each match, rotate 'sittersPerMatch' players to back
      for (int j = 0; j < sittersPerMatch && queue.isNotEmpty; j++) {
        final front = queue.removeAt(0);
        queue.add(front);
      }
    }

    return queue;
  }

  /// Verify queue integrity (all players present, no duplicates)
  static bool verifyQueue(List<String> queue, List<String> allPlayers) {
    if (queue.length != allPlayers.length) return false;

    final queueSet = Set<String>.from(queue);
    final playersSet = Set<String>.from(allPlayers);

    return queueSet.length == queue.length && // No duplicates
        queueSet.containsAll(playersSet); // All players present
  }

  /// Get sitting players from a match
  static List<String> _getSittingPlayers(PadelMatch match) {
    if (match.sittingOut == null || match.sittingOut!.isEmpty) {
      return [];
    }
    return match.sittingOut!.split(',').map((s) => s.trim()).toList();
  }

  /// Debug: Print queue state
  static void debugPrintQueue(List<String> queue, String context) {
    print('🔄 Queue ($context): [${queue.join(', ')}]');
    print('   Next to sit: ${queue.isNotEmpty ? queue[0] : 'NONE'}');
  }
}
