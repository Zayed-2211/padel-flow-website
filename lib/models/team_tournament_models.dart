/// Team in a team tournament
class TeamTournamentTeam {
  final String teamId;
  final int teamNumber;
  final String teamName;
  final String player1Name;
  final String player2Name;
  final String notes;

  TeamTournamentTeam({
    required this.teamId,
    required this.teamNumber,
    required this.teamName,
    required this.player1Name,
    required this.player2Name,
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'teamId': teamId,
        'teamNumber': teamNumber,
        'teamName': teamName,
        'player1Name': player1Name,
        'player2Name': player2Name,
        'notes': notes,
      };

  factory TeamTournamentTeam.fromJson(Map<String, dynamic> json) =>
      TeamTournamentTeam(
        teamId: json['teamId'] as String,
        teamNumber: json['teamNumber'] as int,
        teamName: json['teamName'] as String,
        player1Name: json['player1Name'] as String,
        player2Name: json['player2Name'] as String,
        notes: json['notes'] as String? ?? '',
      );
}

/// Location for matches
class TournamentLocation {
  final String locationId;
  final String locationName;

  TournamentLocation({
    required this.locationId,
    required this.locationName,
  });

  Map<String, dynamic> toJson() => {
        'locationId': locationId,
        'locationName': locationName,
      };

  factory TournamentLocation.fromJson(Map<String, dynamic> json) =>
      TournamentLocation(
        locationId: json['locationId'] as String,
        locationName: json['locationName'] as String,
      );
}

/// Set score in a match
class SetScore {
  final int home;
  final int away;

  SetScore({required this.home, required this.away});

  Map<String, dynamic> toJson() => {
        'home': home,
        'away': away,
      };

  factory SetScore.fromJson(Map<String, dynamic> json) => SetScore(
        home: json['home'] as int,
        away: json['away'] as int,
      );

  bool get isEmpty => home == 0 && away == 0;
}

/// Match in team tournament
class TeamTournamentMatch {
  final String matchId;
  final int matchNumber;
  final int roundNumber;
  final String homeTeamId;
  final String awayTeamId;
  final String matchType; // 'first' or 'second' for double mode
  final String locationId;
  final DateTime? matchDate;
  final String matchTime;
  final String status; // 'scheduled', 'in_progress', 'completed'
  final SetScore? set1;
  final SetScore? set2;
  final SetScore? set3;
  final String? winnerTeamId;
  final Map<String, int>? setsWon; // {home: 2, away: 1}
  final String notes;

  TeamTournamentMatch({
    required this.matchId,
    required this.matchNumber,
    required this.roundNumber,
    required this.homeTeamId,
    required this.awayTeamId,
    this.matchType = 'first',
    required this.locationId,
    this.matchDate,
    this.matchTime = '18:00',
    this.status = 'scheduled',
    this.set1,
    this.set2,
    this.set3,
    this.winnerTeamId,
    this.setsWon,
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'matchId': matchId,
        'matchNumber': matchNumber,
        'roundNumber': roundNumber,
        'homeTeamId': homeTeamId,
        'awayTeamId': awayTeamId,
        'matchType': matchType,
        'locationId': locationId,
        'matchDate': matchDate?.millisecondsSinceEpoch,
        'matchTime': matchTime,
        'status': status,
        'set1': set1?.toJson(),
        'set2': set2?.toJson(),
        'set3': set3?.toJson(),
        'winnerTeamId': winnerTeamId,
        'setsWon': setsWon,
        'notes': notes,
      };

  factory TeamTournamentMatch.fromJson(Map<String, dynamic> json) =>
      TeamTournamentMatch(
        matchId: json['matchId'] as String,
        matchNumber: json['matchNumber'] as int,
        roundNumber: json['roundNumber'] as int,
        homeTeamId: json['homeTeamId'] as String,
        awayTeamId: json['awayTeamId'] as String,
        matchType: json['matchType'] as String? ?? 'first',
        locationId: json['locationId'] as String,
        matchDate: json['matchDate'] != null
            ? DateTime.fromMillisecondsSinceEpoch(json['matchDate'] as int)
            : null,
        matchTime: json['matchTime'] as String? ?? '18:00',
        status: json['status'] as String? ?? 'scheduled',
        set1: json['set1'] != null
            ? SetScore.fromJson(json['set1'] as Map<String, dynamic>)
            : null,
        set2: json['set2'] != null
            ? SetScore.fromJson(json['set2'] as Map<String, dynamic>)
            : null,
        set3: json['set3'] != null
            ? SetScore.fromJson(json['set3'] as Map<String, dynamic>)
            : null,
        winnerTeamId: json['winnerTeamId'] as String?,
        setsWon: json['setsWon'] != null
            ? Map<String, int>.from(json['setsWon'] as Map)
            : null,
        notes: json['notes'] as String? ?? '',
      );
}

/// Team standing in tournament
class TeamStanding {
  final String teamId;
  final int position;
  final int matchesPlayed;
  final int matchesWon;
  final int matchesDrawn;
  final int matchesLost;
  final int setsWon;
  final int setsLost;
  final int setDifference;
  final int gamesWon;
  final int gamesLost;
  final int gameDifference;
  final int points;
  final List<String> form; // ['W', 'L', 'W', 'W', 'L']

  TeamStanding({
    required this.teamId,
    required this.position,
    this.matchesPlayed = 0,
    this.matchesWon = 0,
    this.matchesDrawn = 0,
    this.matchesLost = 0,
    this.setsWon = 0,
    this.setsLost = 0,
    this.setDifference = 0,
    this.gamesWon = 0,
    this.gamesLost = 0,
    this.gameDifference = 0,
    this.points = 0,
    this.form = const [],
  });

  Map<String, dynamic> toJson() => {
        'teamId': teamId,
        'position': position,
        'matchesPlayed': matchesPlayed,
        'matchesWon': matchesWon,
        'matchesDrawn': matchesDrawn,
        'matchesLost': matchesLost,
        'setsWon': setsWon,
        'setsLost': setsLost,
        'setDifference': setDifference,
        'gamesWon': gamesWon,
        'gamesLost': gamesLost,
        'gameDifference': gameDifference,
        'points': points,
        'form': form,
      };

  factory TeamStanding.fromJson(Map<String, dynamic> json) => TeamStanding(
        teamId: json['teamId'] as String,
        position: json['position'] as int,
        matchesPlayed: json['matchesPlayed'] as int? ?? 0,
        matchesWon: json['matchesWon'] as int? ?? 0,
        matchesDrawn: json['matchesDrawn'] as int? ?? 0,
        matchesLost: json['matchesLost'] as int? ?? 0,
        setsWon: json['setsWon'] as int? ?? 0,
        setsLost: json['setsLost'] as int? ?? 0,
        setDifference: json['setDifference'] as int? ?? 0,
        gamesWon: json['gamesWon'] as int? ?? 0,
        gamesLost: json['gamesLost'] as int? ?? 0,
        gameDifference: json['gameDifference'] as int? ?? 0,
        points: json['points'] as int? ?? 0,
        form: json['form'] != null
            ? List<String>.from(json['form'] as List)
            : [],
      );
}

/// Tournament settings
class TournamentSettings {
  final String matchMode; // 'single' or 'double'
  final int pointsForWin;
  final int pointsForDraw;
  final int pointsForLoss;
  final int setsToWin;
  final int gamesPerSet;
  final bool deuceEnabled;

  TournamentSettings({
    this.matchMode = 'single',
    this.pointsForWin = 3,
    this.pointsForDraw = 1,
    this.pointsForLoss = 0,
    this.setsToWin = 2,
    this.gamesPerSet = 6,
    this.deuceEnabled = true,
  });

  Map<String, dynamic> toJson() => {
        'matchMode': matchMode,
        'pointsForWin': pointsForWin,
        'pointsForDraw': pointsForDraw,
        'pointsForLoss': pointsForLoss,
        'setsToWin': setsToWin,
        'gamesPerSet': gamesPerSet,
        'deuceEnabled': deuceEnabled,
      };

  factory TournamentSettings.fromJson(Map<String, dynamic> json) =>
      TournamentSettings(
        matchMode: json['matchMode'] as String? ?? 'single',
        pointsForWin: json['pointsForWin'] as int? ?? 3,
        pointsForDraw: json['pointsForDraw'] as int? ?? 1,
        pointsForLoss: json['pointsForLoss'] as int? ?? 0,
        setsToWin: json['setsToWin'] as int? ?? 2,
        gamesPerSet: json['gamesPerSet'] as int? ?? 6,
        deuceEnabled: json['deuceEnabled'] as bool? ?? true,
      );
}

/// Access control settings
class TournamentAccess {
  final bool isOnline;
  final bool allowEditors;
  final String? editorPassword; // Hashed password
  final String adminUid;

  TournamentAccess({
    required this.isOnline,
    this.allowEditors = false,
    this.editorPassword,
    required this.adminUid,
  });

  Map<String, dynamic> toJson() => {
        'isOnline': isOnline,
        'allowEditors': allowEditors,
        'editorPassword': editorPassword,
        'adminUid': adminUid,
      };

  factory TournamentAccess.fromJson(Map<String, dynamic> json) =>
      TournamentAccess(
        isOnline: json['isOnline'] as bool? ?? false,
        allowEditors: json['allowEditors'] as bool? ?? false,
        editorPassword: json['editorPassword'] as String?,
        adminUid: json['adminUid'] as String,
      );
}

/// Tournament statistics
class TournamentStats {
  final int totalMatches;
  final int completedMatches;
  final int totalRounds;
  final int currentRound;
  final double completionPercentage;

  TournamentStats({
    this.totalMatches = 0,
    this.completedMatches = 0,
    this.totalRounds = 0,
    this.currentRound = 1,
    this.completionPercentage = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'totalMatches': totalMatches,
        'completedMatches': completedMatches,
        'totalRounds': totalRounds,
        'currentRound': currentRound,
        'completionPercentage': completionPercentage,
      };

  factory TournamentStats.fromJson(Map<String, dynamic> json) =>
      TournamentStats(
        totalMatches: json['totalMatches'] as int? ?? 0,
        completedMatches: json['completedMatches'] as int? ?? 0,
        totalRounds: json['totalRounds'] as int? ?? 0,
        currentRound: json['currentRound'] as int? ?? 1,
        completionPercentage:
            (json['completionPercentage'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Main Team Tournament model
class TeamTournament {
  final String tournamentId;
  final String tournamentName;
  final String description;
  final String createdBy;
  final String? creatorEmail; // Email of creator (if logged in)
  final String? creatorName; // Display name of creator (if logged in)
  final List<Map<String, String>> guests; // List of {email, name, role} for logged-in guests
  final DateTime createdAt;
  final String status; // 'setup', 'ongoing', 'completed'
  final TournamentSettings settings;
  final TournamentAccess access;
  final List<TeamTournamentTeam> teams;
  final List<TournamentLocation> locations;
  final List<TeamTournamentMatch> matches;
  final List<TeamStanding> standings;
  final Map<String, Map<String, dynamic>> headToHead;
  final TournamentStats stats;

  TeamTournament({
    required this.tournamentId,
    required this.tournamentName,
    this.description = '',
    required this.createdBy,
    this.creatorEmail,
    this.creatorName,
    this.guests = const [],
    required this.createdAt,
    this.status = 'setup',
    required this.settings,
    required this.access,
    this.teams = const [],
    this.locations = const [],
    this.matches = const [],
    this.standings = const [],
    this.headToHead = const {},
    required this.stats,
  });

  Map<String, dynamic> toJson() => {
        'tournamentId': tournamentId,
        'tournamentName': tournamentName,
        'description': description,
        'createdBy': createdBy,
        'creatorEmail': creatorEmail,
        'creatorName': creatorName,
        'guests': guests,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'status': status,
        'settings': settings.toJson(),
        'access': access.toJson(),
        'teams': teams.map((t) => t.toJson()).toList(),
        'locations': locations.map((l) => l.toJson()).toList(),
        'matches': matches.map((m) => m.toJson()).toList(),
        'standings': standings.map((s) => s.toJson()).toList(),
        'headToHead': headToHead,
        'stats': stats.toJson(),
      };

  factory TeamTournament.fromJson(Map<String, dynamic> json) => TeamTournament(
        tournamentId: json['tournamentId'] as String,
        tournamentName: json['tournamentName'] as String,
        description: json['description'] as String? ?? '',
        createdBy: json['createdBy'] as String,
        creatorEmail: json['creatorEmail'] as String?,
        creatorName: json['creatorName'] as String?,
        guests: (json['guests'] as List?)
                ?.map((g) => Map<String, String>.from(g as Map))
                .toList() ??
            [],
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            json['createdAt'] as int),
        status: json['status'] as String? ?? 'setup',
        settings: TournamentSettings.fromJson(
            json['settings'] as Map<String, dynamic>),
        access: TournamentAccess.fromJson(
            json['access'] as Map<String, dynamic>),
        teams: (json['teams'] as List?)
                ?.map((t) =>
                    TeamTournamentTeam.fromJson(t as Map<String, dynamic>))
                .toList() ??
            [],
        locations: (json['locations'] as List?)
                ?.map((l) =>
                    TournamentLocation.fromJson(l as Map<String, dynamic>))
                .toList() ??
            [],
        matches: (json['matches'] as List?)
                ?.map((m) =>
                    TeamTournamentMatch.fromJson(m as Map<String, dynamic>))
                .toList() ??
            [],
        standings: (json['standings'] as List?)
                ?.map(
                    (s) => TeamStanding.fromJson(s as Map<String, dynamic>))
                .toList() ??
            [],
        headToHead: (json['headToHead'] as Map<String, dynamic>?)
                ?.map((key, value) =>
                    MapEntry(key, Map<String, dynamic>.from(value as Map))) ??
            {},
        stats: TournamentStats.fromJson(
            json['stats'] as Map<String, dynamic>),
      );
}
