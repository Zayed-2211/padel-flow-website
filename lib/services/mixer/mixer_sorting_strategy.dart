import '../../models/mixer_tournament_models.dart';

/// Result of sorting operation
class SortingResult {
  final List<PadelMatch> sortedSchedule;
  final List<String> updatedSitOutQueue;

  SortingResult({
    required this.sortedSchedule,
    required this.updatedSitOutQueue,
  });
}

/// Abstract Strategy for Mixer Tournament Sorting
abstract class MixerSortingStrategy {
  /// Sort the schedule based on the implemented algorithm
  SortingResult sortSchedule({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
    List<String>? persistedSitOutQueue,
  });
}
