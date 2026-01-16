import 'package:flutter_test/flutter_test.dart';
import 'package:padel_manager/models/mixer_tournament_models.dart';
import 'package:padel_manager/services/dynamic_mixer_generator.dart';
import 'package:padel_manager/services/balanced_batch_generator.dart';

void main() {
  group('Balanced Batch Generator Tests', () {
    test('5 Players - Perfect balance in 15 match batch', () {
      final players = ['A', 'B', 'C', 'D', 'E'];
      final allMatches = DynamicMixerGenerator.generateAllUniqueMatches(
        players,
      );

      expect(
        allMatches.length,
        15,
        reason: '5 players should have exactly 15 unique matches',
      );

      final batch = BalancedBatchGenerator.generateBalancedBatch(
        availableMatches: allMatches,
        players: players,
        batchSize: 15,
      );

      expect(batch.length, 15);

      final metrics = _calculateMetrics(batch, players);

      for (final player in players) {
        expect(
          metrics.playCount[player],
          12,
          reason: 'Player $player should play exactly 12 matches',
        );
        expect(
          metrics.sitCount[player],
          3,
          reason: 'Player $player should sit exactly 3 times',
        );
      }

      final partnershipCounts = metrics.partnershipCount.values.toList();
      expect(
        partnershipCounts.every((c) => c == 3),
        true,
        reason: 'All partnerships should occur exactly 3 times',
      );

      final versusCounts = metrics.versusCount.values.toList();
      expect(
        versusCounts.every((c) => c == 6),
        true,
        reason: 'All versus matchups should occur exactly 6 times',
      );

      print('✓ 5 players: Perfect balance achieved');
      print('  - Play counts: ${metrics.playCount.values.toList()}');
      print('  - Sit counts: ${metrics.sitCount.values.toList()}');
      print('  - Partnership range: ${_getRange(partnershipCounts)}');
      print('  - Versus range: ${_getRange(versusCounts)}');
    });

    test('6 Players - Balanced 15 match batch', () {
      final players = ['A', 'B', 'C', 'D', 'E', 'F'];
      final allMatches = DynamicMixerGenerator.generateAllUniqueMatches(
        players,
      );

      expect(
        allMatches.length,
        45,
        reason: '6 players should have exactly 45 unique matches',
      );

      final batch = BalancedBatchGenerator.generateBalancedBatch(
        availableMatches: allMatches,
        players: players,
        batchSize: 15,
      );

      expect(batch.length, 15);

      final metrics = _calculateMetrics(batch, players);

      for (final player in players) {
        expect(
          metrics.playCount[player],
          10,
          reason: 'Player $player should play exactly 10 matches',
        );
        expect(
          metrics.sitCount[player],
          5,
          reason: 'Player $player should sit exactly 5 times',
        );
      }

      final partnershipCounts = metrics.partnershipCount.values.toList();
      expect(
        partnershipCounts.every((c) => c == 2),
        true,
        reason: 'All partnerships should occur exactly 2 times (PERFECT)',
      );

      final versusCounts = metrics.versusCount.values.toList();
      expect(
        versusCounts.every((c) => c == 4),
        true,
        reason: 'All versus matchups should occur exactly 4 times (PERFECT)',
      );

      print('✓ 6 players: PERFECT balance achieved');
      print(
        '  - Partnership range: ${_getRange(partnershipCounts)} (all exactly 2)',
      );
      print('  - Versus range: ${_getRange(versusCounts)} (all exactly 4)');
    });

    test('7 Players - Balanced 14 match batch', () {
      final players = ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
      final allMatches = DynamicMixerGenerator.generateAllUniqueMatches(
        players,
      );

      expect(
        allMatches.length,
        105,
        reason: '7 players should have exactly 105 unique matches',
      );

      final batch = BalancedBatchGenerator.generateBalancedBatch(
        availableMatches: allMatches,
        players: players,
        batchSize: 14,
      );

      expect(batch.length, 14);

      final metrics = _calculateMetrics(batch, players);

      for (final player in players) {
        expect(
          metrics.playCount[player],
          8,
          reason: 'Player $player should play exactly 8 matches',
        );
        expect(
          metrics.sitCount[player],
          6,
          reason: 'Player $player should sit exactly 6 times',
        );
      }

      final partnershipCounts = metrics.partnershipCount.values.toList();
      final partnershipMin = partnershipCounts.reduce((a, b) => a < b ? a : b);
      final partnershipMax = partnershipCounts.reduce((a, b) => a > b ? a : b);
      expect(
        partnershipMax - partnershipMin,
        lessThanOrEqualTo(1),
        reason: 'Partnership variance should be at most 1',
      );

      final versusCounts = metrics.versusCount.values.toList();
      final versusMin = versusCounts.reduce((a, b) => a < b ? a : b);
      final versusMax = versusCounts.reduce((a, b) => a > b ? a : b);
      expect(
        versusMax - versusMin,
        lessThanOrEqualTo(2),
        reason: 'Versus variance should be at most 2 (mathematical constraint)',
      );

      print('✓ 7 players: Excellent balance achieved');
      print('  - Partnership range: ${_getRange(partnershipCounts)}');
      print('  - Versus range: ${_getRange(versusCounts)}');
    });

    test('Integration - DynamicMixerGenerator uses balanced batches', () {
      final players = ['A', 'B', 'C', 'D', 'E', 'F'];

      final batch1 = DynamicMixerGenerator.generateNextBlock([], players, 15);
      expect(batch1.length, 15);

      final metrics1 = _calculateMetrics(batch1, players);

      for (final player in players) {
        expect(
          metrics1.playCount[player],
          10,
          reason: 'First batch: Player $player should play exactly 10 matches',
        );
        expect(
          metrics1.sitCount[player],
          5,
          reason: 'First batch: Player $player should sit exactly 5 times',
        );
      }

      final batch2 = DynamicMixerGenerator.generateNextBlock(
        batch1,
        players,
        15,
      );
      expect(batch2.length, 15);

      final sigs1 =
          batch1.map((m) => _makeMatchSignature(m.team1, m.team2)).toSet();
      final sigs2 =
          batch2.map((m) => _makeMatchSignature(m.team1, m.team2)).toSet();
      expect(
        sigs1.intersection(sigs2).length,
        0,
        reason:
            'Second batch should have no duplicate matches from first batch',
      );

      print(
        '✓ Integration test passed: DynamicMixerGenerator produces balanced batches',
      );
    });
  });
}

BatchMetrics _calculateMetrics(List<PadelMatch> batch, List<String> players) {
  final metrics = BatchMetrics();

  for (final player in players) {
    metrics.playCount[player] = 0;
    metrics.sitCount[player] = 0;
  }

  for (final match in batch) {
    for (final player in [...match.team1, ...match.team2]) {
      metrics.playCount[player] = (metrics.playCount[player] ?? 0) + 1;
    }

    final sitters =
        match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
    for (final sitter in sitters) {
      metrics.sitCount[sitter] = (metrics.sitCount[sitter] ?? 0) + 1;
    }

    for (final team in [match.team1, match.team2]) {
      if (team.length == 2) {
        final pair = _makePlayerPairKey(team[0], team[1]);
        metrics.partnershipCount[pair] =
            (metrics.partnershipCount[pair] ?? 0) + 1;
      }
    }

    for (final p1 in match.team1) {
      for (final p2 in match.team2) {
        final versus = _makePlayerPairKey(p1, p2);
        metrics.versusCount[versus] = (metrics.versusCount[versus] ?? 0) + 1;
      }
    }
  }

  return metrics;
}

String _makePlayerPairKey(String player1, String player2) {
  final sorted = [player1, player2]..sort();
  return sorted.join('-');
}

String _makeMatchSignature(List<String> team1, List<String> team2) {
  final t1 = List<String>.from(team1)..sort();
  final t2 = List<String>.from(team2)..sort();
  final p1 = t1.join('-');
  final p2 = t2.join('-');
  final match = [p1, p2]..sort();
  return match.join('_vs_');
}

String _getRange(List<int> values) {
  if (values.isEmpty) return '[]';
  final min = values.reduce((a, b) => a < b ? a : b);
  final max = values.reduce((a, b) => a > b ? a : b);
  return '[$min-$max]';
}

class BatchMetrics {
  final Map<String, int> playCount = {};
  final Map<String, int> sitCount = {};
  final Map<String, int> partnershipCount = {};
  final Map<String, int> versusCount = {};
}
