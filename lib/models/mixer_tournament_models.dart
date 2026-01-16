/// Models for Mixer Tournament feature
/// Contains Player, PadelMatch, TournamentState, and related enums

// Enums
enum TournamentType {
  mixer, // Current tournament type - players mix and rotate
  team, // New tournament type - fixed teams compete
}

/// Game format options for tournament
enum GameFormat { bestOf3, bestOf5, firstTo4, firstTo6, mix }

/// Get available game counts for a format
List<int> getAvailableGameCounts(GameFormat format) {
  switch (format) {
    case GameFormat.bestOf3:
      return [2, 3];
    case GameFormat.bestOf5:
      return [3, 4, 5];
    case GameFormat.firstTo4:
      return List.generate(8, (i) => i + 4); // 4-11
    case GameFormat.firstTo6:
      return List.generate(8, (i) => i + 6); // 6-13
    case GameFormat.mix:
      return List.generate(12, (i) => i + 2); // 2-13
  }
}

/// Get display name for a game format
String getGameFormatDisplayName(GameFormat format) {
  switch (format) {
    case GameFormat.bestOf3:
      return 'Best of 3 games';
    case GameFormat.bestOf5:
      return 'Best of 5 games';
    case GameFormat.firstTo4:
      return 'First to win 4';
    case GameFormat.firstTo6:
      return 'First to win 6';
    case GameFormat.mix:
      return 'Mix';
  }
}

// Models
class Player {
  String name;
  int wins;
  int losses;
  bool isOnHold; // NEW: Is player currently on hold
  int hiddenGamesPlayed; // NEW: Hidden count for balancing when unhold
  int hiddenTimesServed; // NEW: Hidden serve count for balancing

  Player({
    required this.name,
    this.wins = 0,
    this.losses = 0,
    this.isOnHold = false,
    this.hiddenGamesPlayed = 0,
    this.hiddenTimesServed = 0,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'wins': wins,
    'losses': losses,
    'isOnHold': isOnHold,
    'hiddenGamesPlayed': hiddenGamesPlayed,
    'hiddenTimesServed': hiddenTimesServed,
  };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
    name: json['name'] as String,
    wins: (json['wins'] as int?) ?? 0,
    losses: (json['losses'] as int?) ?? 0,
    isOnHold: (json['isOnHold'] as bool?) ?? false,
    hiddenGamesPlayed: (json['hiddenGamesPlayed'] as int?) ?? 0,
    hiddenTimesServed: (json['hiddenTimesServed'] as int?) ?? 0,
  );
}

class PadelMatch {
  List<String> team1;
  List<String> team2;
  String? sittingOut; // Comma-separated list of sitting out players
  String status; // 'upcoming', 'current', 'done', 'skipped'
  int? winner; // 1 or 2
  int gamesCount; // Number of games played (2 or 3)
  List<String>? servingOrder; // Order of serving for this match
  bool isEditing;
  int originalIndex; // Maintain original set number for sorting
  String? setName; // Display name like "Set 1", "Set 2", etc.
  int queuePriority; // Priority for queue management (higher = earlier)
  bool isOnHoldForPlayer; // NEW: Is this set waiting for a player
  String? onHoldPlayerName; // NEW: Which player is it waiting for
  DateTime? finishedAt; // NEW: When the match was finished

  PadelMatch({
    required this.team1,
    required this.team2,
    this.sittingOut,
    this.status = 'upcoming',
    this.winner,
    this.gamesCount = 2,
    this.servingOrder,
    this.isEditing = false,
    this.originalIndex = 0,
    this.setName,
    this.queuePriority = 0,
    this.isOnHoldForPlayer = false,
    this.onHoldPlayerName,
    this.finishedAt,
  });

  Map<String, dynamic> toJson() => {
    'team1': team1,
    'team2': team2,
    'sittingOut': sittingOut,
    'status': status,
    'winner': winner,
    'gamesCount': gamesCount,
    'servingOrder': servingOrder,
    'isEditing': isEditing,
    'originalIndex': originalIndex,
    'setName': setName,
    'queuePriority': queuePriority,
    'isOnHoldForPlayer': isOnHoldForPlayer,
    'onHoldPlayerName': onHoldPlayerName,
    'finishedAt': finishedAt?.toIso8601String(),
  };

  factory PadelMatch.fromJson(Map<String, dynamic> json) => PadelMatch(
    team1: List<String>.from(json['team1']),
    team2: List<String>.from(json['team2']),
    sittingOut: json['sittingOut'],
    status: json['status'] ?? 'upcoming',
    winner: json['winner'],
    gamesCount: json['gamesCount'] ?? 2,
    servingOrder:
        json['servingOrder'] != null
            ? List<String>.from(json['servingOrder'])
            : null,
    isEditing: json['isEditing'] ?? false,
    originalIndex: json['originalIndex'] ?? 0,
    setName: json['setName'],
    queuePriority: json['queuePriority'] ?? 0,
    isOnHoldForPlayer: json['isOnHoldForPlayer'] ?? false,
    onHoldPlayerName: json['onHoldPlayerName'],
    finishedAt:
        json['finishedAt'] != null
            ? DateTime.parse(json['finishedAt'])
            : null,
  );
}

class TournamentState {
  List<Player> players;
  List<PadelMatch> schedule;
  int currentSetIndex;
  bool isTournamentActive;
  bool isFinished; // True if tournament was ended by user
  int? id;
  List<String> servingHistoryOrder; // Order players served (for tiebreaker)
  String? gameCode; // Firebase game code for sharing
  bool?
  allowEditsByJoiners; // Whether others can edit (null for offline tournaments)
  String? userRole; // User's role: 'Admin', 'Editor', or 'Viewer'
  String? creatorEmail; // Email of creator (if logged in)
  String? creatorName; // Display name of creator (if logged in)
  List<Map<String, String>>
  guests; // List of {email, name, role} for logged-in guests
  Map<String, String>
  userRoles; // Map of userId -> role for persistent role tracking
  int
  currentRotationGroup; // For 6-player format: tracks which group (0, 1, or 2) to use on extend
  bool autoSort; // Whether to automatically resort schedule during tournament
  GameFormat gameFormat; // Game format for the tournament
  bool isDynamic; // Whether this tournament uses dynamic generation logic
  List<String>
  sitOutQueue; // Sit-out rotation queue for 5-player format (persisted)

  TournamentState({
    this.players = const [],
    this.schedule = const [],
    this.currentSetIndex = -1,
    this.isTournamentActive = false,
    this.isFinished = false,
    this.id,
    this.servingHistoryOrder = const [],
    this.gameCode,
    this.allowEditsByJoiners,
    this.userRole,
    this.creatorEmail,
    this.creatorName,
    this.guests = const [],
    this.userRoles = const {}, // Initialize empty map
    this.currentRotationGroup = 0,
    this.autoSort = true, // Default to true for new tournaments
    this.gameFormat = GameFormat.mix, // Default to mix for flexibility
    this.isDynamic = false, // Default to legacy (false)
    this.sitOutQueue = const [], // Initialize empty sit-out queue
  });

  Map<String, dynamic> toJson() => {
    'players': players.map((p) => p.toJson()).toList(),
    'schedule': schedule.map((s) => s.toJson()).toList(),
    'currentSetIndex': currentSetIndex,
    'isTournamentActive': isTournamentActive,
    'isFinished': isFinished,
    'id': id,
    'servingHistoryOrder': servingHistoryOrder,
    'gameCode': gameCode,
    'allowEditsByJoiners': allowEditsByJoiners,
    'userRole': userRole,
    'creatorEmail': creatorEmail,
    'creatorName': creatorName,
    'guests': guests,
    'userRoles': userRoles,
    'currentRotationGroup': currentRotationGroup,
    'autoSort': autoSort,
    'gameFormat': gameFormat.index,
    'isDynamic': isDynamic,
    'sitOutQueue': sitOutQueue,
  };

  factory TournamentState.fromJson(
    Map<String, dynamic> json,
  ) => TournamentState(
    players: (json['players'] as List).map((p) => Player.fromJson(p)).toList(),
    schedule:
        (json['schedule'] as List).map((s) => PadelMatch.fromJson(s)).toList(),
    currentSetIndex: json['currentSetIndex'] ?? -1,
    isTournamentActive: json['isTournamentActive'] ?? false,
    isFinished: json['isFinished'] ?? false,
    id: json['id'],
    servingHistoryOrder:
        json['servingHistoryOrder'] != null
            ? List<String>.from(json['servingHistoryOrder'])
            : [],
    gameCode: json['gameCode'],
    allowEditsByJoiners: json['allowEditsByJoiners'],
    userRole: json['userRole'],
    creatorEmail: json['creatorEmail'],
    creatorName: json['creatorName'],
    guests:
        (json['guests'] as List?)
            ?.map((g) => Map<String, String>.from(g as Map))
            .toList() ??
        [],
    userRoles:
        json['userRoles'] != null
            ? Map<String, String>.from(json['userRoles'] as Map)
            : {},
    currentRotationGroup: json['currentRotationGroup'] ?? 0,
    autoSort: json['autoSort'] ?? true,
    gameFormat:
        json['gameFormat'] != null &&
                json['gameFormat'] is int &&
                json['gameFormat'] >= 0 &&
                json['gameFormat'] < GameFormat.values.length
            ? GameFormat.values[json['gameFormat']]
            : GameFormat.mix, // Safe default for old/invalid tournaments
    isDynamic: json['isDynamic'] ?? false,
    sitOutQueue:
        json['sitOutQueue'] != null
            ? List<String>.from(json['sitOutQueue'])
            : [],
  );
}
