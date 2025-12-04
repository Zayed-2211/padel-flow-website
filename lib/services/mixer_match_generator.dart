/// Service for generating mixer match configurations for different player counts.
/// Contains the rotation logic for 6 and 7 player formats.
class MixerMatchGenerator {
  /// Get 6-player group matchups (0, 1, or 2)
  /// Returns a list of match configurations with team1, team2, and sitting players.
  static List<Map<String, dynamic>> get6PlayerGroupMatchups(
    List<String> playerNames,
    int groupIndex,
  ) {
    final p = playerNames;

    // Group 0: 15 sets
    final group0 = [
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[3]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[4], p[5]],
        'sitting': '${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[2], p[3]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[3], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[4]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[0]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[2], p[4]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[3]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[2], p[5]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[2]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[3], p[4]],
        'sitting': '${p[0]}, ${p[5]}',
      },
    ];

    // Group 1: 15 sets
    final group1 = [
      {
        'team1': [p[0], p[1]],
        'team2': [p[3], p[2]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[4], p[5]],
        'sitting': '${p[3]}, ${p[2]}',
      },
      {
        'team1': [p[3], p[2]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[4]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[5]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[0]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[2]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[3], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[3]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[2], p[4]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[0]}, ${p[5]}',
      },
    ];

    // Group 2: 15 sets
    final group2 = [
      {
        'team1': [p[1], p[2]],
        'team2': [p[0], p[3]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[4], p[5]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[0]],
        'team2': [p[3], p[5]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[0]],
        'team2': [p[2], p[4]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[1]}, ${p[0]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[0], p[4]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[0], p[4]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[0]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[0], p[5]],
        'sitting': '${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[2], p[3]],
        'team2': [p[0], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[2], p[0]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[2]}, ${p[0]}',
      },
      {
        'team1': [p[2], p[0]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
    ];

    // Return the requested group (cycle through 0, 1, 2)
    final selectedGroupIndex = groupIndex % 3;
    if (selectedGroupIndex == 1) return group1;
    if (selectedGroupIndex == 2) return group2;
    return group0;
  }

  /// Get 7-player group matchups (0, 1, or 2)
  /// Returns a list of match configurations with team1, team2, and sitting players.
  static List<Map<String, dynamic>> get7PlayerGroupMatchups(
    List<String> playerNames,
    int groupIndex,
  ) {
    final p = playerNames; // p[0..6] = Player1..Player7

    // GROUP 1: Sets 1-14
    final group0 = [
      {
        'team1': [p[3], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[6]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // GROUP 2: Sets 15-28
    final group1 = [
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[3]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // GROUP 3: Sets 29-42
    final group2 = [
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[6]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[3]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // Return the requested group (cycle through 0, 1, 2)
    final selectedGroupIndex = groupIndex % 3;
    if (selectedGroupIndex == 1) return group1;
    if (selectedGroupIndex == 2) return group2;
    return group0;
  }
}
