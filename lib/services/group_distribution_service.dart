/// Service for calculating optimal group distribution
class GroupDistributionService {
  /// Calculate optimal group sizes for a given team count
  /// 
  /// Example: 18 teams with 'mix' preference
  /// → [4, 4, 4, 3, 3] (5 groups total)
  /// 
  /// Preference options:
  /// - 'prefer4': All groups of 4, remaining as 3s
  /// - 'prefer3': All groups of 3, remaining as 4s
  /// - 'mix': Optimal distribution (same as prefer4)
  static List<int> calculateGroupSizes(int teamCount, String preference) {
    if (teamCount < 3) return [teamCount]; // Minimum for a group
    
    switch (preference) {
      case 'prefer4':
      case 'mix':
        return _distributePreferring(teamCount, preferSize: 4, altSize: 3);
      case 'prefer3':
        return _distributePreferring(teamCount, preferSize: 3, altSize: 4);
      default:
        return _distributePreferring(teamCount, preferSize: 4, altSize: 3);
    }
  }
  
  /// Distribute preferring a specific group size
  /// For 'prefer4': tries to maximize groups of 4, uses 3s for remainder
  /// For 'prefer3': tries to maximize groups of 3, uses 4s for remainder
  static List<int> _distributePreferring(int total, {required int preferSize, required int altSize}) {
    // Try to find a valid combination
    // For prefer4: check 4s + 3s combinations
    // For prefer3: check 3s + 4s combinations
    
    // Maximum number of preferred-size groups possible
    int maxPreferredGroups = total ~/ preferSize;
    
    // Try combinations from max preferred groups down
    for (int preferredCount = maxPreferredGroups; preferredCount >= 0; preferredCount--) {
      int remaining = total - (preferredCount * preferSize);
      
      // Check if remaining can be perfectly divided by alt size
      if (remaining >= 0 && (remaining == 0 || remaining % altSize == 0)) {
        int altCount = remaining ~/ altSize;
        // Need at least 2 groups for a tournament
        if (preferredCount + altCount >= 2) {
          return [
            ...List.filled(preferredCount, preferSize),
            ...List.filled(altCount, altSize),
          ];
        }
      }
    }
    
    // Fallback: use only alt size if preferred doesn't work
    if (total % altSize == 0 && total ~/ altSize >= 2) {
      return List.filled(total ~/ altSize, altSize);
    }
    
    // Edge case: can't divide evenly, make best effort
    // This shouldn't happen with valid team counts
    int groups = total ~/ preferSize;
    if (groups < 2) groups = 2;
    int perGroup = total ~/ groups;
    int extra = total % groups;
    
    List<int> result = [];
    for (int i = 0; i < groups; i++) {
      result.add(perGroup + (i < extra ? 1 : 0));
    }
    return result;
  }
  
  /// Get group count for a team count and preference
  static int getGroupCount(int teamCount, String preference) {
    return calculateGroupSizes(teamCount, preference).length;
  }
  
  /// Get minimum team count for a preference
  static int getMinTeamCount(String preference) {
    switch (preference) {
      case 'prefer3':
        return 6; // Minimum 2 groups of 3
      case 'prefer4':
      case 'mix':
      default:
        return 8; // Minimum 2 groups of 4
    }
  }
  
  /// Get team count step for a preference
  static int getTeamCountStep(String preference) {
    switch (preference) {
      case 'prefer3':
        return 3; // Step by 3
      case 'prefer4':
        return 4; // Step by 4
      case 'mix':
      default:
        return 1; // Step by 1 (flexible)
    }
  }
  
  /// Validate if a team count is valid for a preference
  static bool isValidTeamCount(int teamCount, String preference) {
    int min = getMinTeamCount(preference);
    if (teamCount < min) return false;
    
    if (preference == 'mix') return true; // Mix accepts any count >= min
    
    int step = getTeamCountStep(preference);
    return (teamCount - min) % step == 0;
  }
  
  /// Get the nearest valid team count for a preference
  static int getNearestValidTeamCount(int teamCount, String preference) {
    int min = getMinTeamCount(preference);
    if (teamCount < min) return min;
    
    if (preference == 'mix') return teamCount; // Mix accepts any count
    
    int step = getTeamCountStep(preference);
    // Round to nearest valid step
    int stepsFromMin = ((teamCount - min) / step).round();
    return min + (stepsFromMin * step);
  }
}
