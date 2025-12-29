import '../models/mixer_tournament_models.dart';
import 'mixer/mixer_sorting_strategy.dart';
import 'mixer/simple_mixer_sorter.dart';

/// Main Entry Point for Mixer Sorting
/// Simple and straightforward - no complex strategies
class MixerSortingEngine {
  static SortingResult sortSchedule({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
    List<String>? persistedSitOutQueue,
  }) {
    final sorter = SimpleMixerSorter();
    return sorter.sortSchedule(
      allSets: allSets,
      allPlayers: allPlayers,
      forcedCurrentSet: forcedCurrentSet,
      persistedSitOutQueue: persistedSitOutQueue,
    );
  }
}
