/// Configuration for online tournament limits and rules
/// Centralized settings for tournament validity and connection limits

class OnlineTournamentConfig {
  /// Tournament validity duration in hours (48 hours default)
  static const int validityHours = 48;

  /// Get expiry timestamp for a new tournament
  static DateTime getExpiryTimestamp() {
    return DateTime.now().add(const Duration(hours: validityHours));
  }

  /// Check if a tournament has expired
  static bool isExpired(DateTime? expiresAt) {
    if (expiresAt == null) return false; // Legacy tournaments don't expire
    return DateTime.now().isAfter(expiresAt);
  }

  /// Get remaining time until expiry
  static Duration? getRemainingTime(DateTime? expiresAt) {
    if (expiresAt == null) return null;
    final remaining = expiresAt.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Get formatted remaining time string
  static String getFormattedRemainingTime(DateTime? expiresAt) {
    final remaining = getRemainingTime(expiresAt);
    if (remaining == null) return 'No expiry';
    if (remaining == Duration.zero) return 'Expired';

    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;

    if (hours > 24) {
      final days = hours ~/ 24;
      return '${days}d ${hours % 24}h remaining';
    } else if (hours > 0) {
      return '${hours}h ${minutes}m remaining';
    } else {
      return '${minutes}m remaining';
    }
  }

  /// Check if we should show expiry warning (less than 6 hours remaining)
  static bool shouldShowExpiryWarning(DateTime? expiresAt) {
    final remaining = getRemainingTime(expiresAt);
    if (remaining == null) return false;
    return remaining.inHours < 6;
  }

  /// Check if we should show critical expiry warning (less than 1 hour remaining)
  static bool shouldShowCriticalWarning(DateTime? expiresAt) {
    final remaining = getRemainingTime(expiresAt);
    if (remaining == null) return false;
    return remaining.inHours < 1 && remaining.inMinutes > 0;
  }

  // ============ CONNECTION LIMITS ============

  /// Calculate max connections for a mixer tournament
  /// Formula: num_players + 2 (buffer for organizer + spectator)
  static int getMaxConnectionsMixer(int playerCount) {
    return playerCount + 2;
  }

  /// Calculate max connections for a team tournament
  /// Formula: num_teams + 2 (buffer for organizer + spectator)
  static int getMaxConnectionsTeam(int teamCount) {
    return teamCount + 2;
  }

  /// Pro user connection limit (much higher)
  static const int proUserMaxConnections = 50;

  /// Check if a new connection should be allowed
  static bool canConnect({
    required int currentConnections,
    required int maxConnections,
    required bool isCreator,
    required bool isProUser,
  }) {
    // Creator always gets priority
    if (isCreator) return true;

    // Pro users have higher limit
    if (isProUser) {
      return currentConnections < proUserMaxConnections;
    }

    // Regular users subject to limit
    return currentConnections < maxConnections;
  }

  // ============ WARNING THRESHOLDS ============

  /// Warning levels for remaining time
  static const int warningHoursThreshold = 6;
  static const int criticalHoursThreshold = 1;
  static const int criticalMinutesThreshold = 15;
}
