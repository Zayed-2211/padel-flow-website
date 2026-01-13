# Data Models & JSON Schema

## 1. Mixer Tournament (`TournamentState`)
Root object stored in Firestore for a Mixer Tournament.

### Root Structure (`tournamentData` in Firestore)
```json
{
  "id": "int (optional)",
  "gameCode": "string (unique ID)",
  "isTournamentActive": "bool",
  "isFinished": "bool",
  "currentSetIndex": "int (pointer to current match in schedule)",
  "autoSort": "bool",
  "gameFormat": "int (Enum index: 0=BestOf3, 4=Mix)",
  "isDynamic": "bool",
  "players": ["List of Player Objects"],
  "schedule": ["List of PadelMatch Objects"],
  "sitOutQueue": ["List<String> (names)"],
  "servingHistoryOrder": ["List<String> (names)"],
  "userRoles": { "userId": "role" }
}
```

### Player Object
```json
{
  "name": "string",
  "wins": "int",
  "losses": "int",
  "isOnHold": "bool",
  "hiddenGamesPlayed": "int (for balancing when unheld)",
  "hiddenTimesServed": "int"
}
```

### PadelMatch Object
```json
{
  "team1": ["string", "string"],
  "team2": ["string", "string"],
  "sittingOut": "string (comma separated)",
  "status": "string ('upcoming' | 'current' | 'done' | 'skipped')",
  "winner": "int (1 or 2, null if pending)",
  "gamesCount": "int (2 or 3)",
  "servingOrder": ["string"],
  "originalIndex": "int",
  "setName": "string (optional display name)",
  "queuePriority": "int (higher = earlier)",
  "isOnHoldForPlayer": "bool",
  "onHoldPlayerName": "string",
  "finishedAt": "ISO8601 String"
}
```

---

## 2. Team Tournament
Root object for various team formats (Knockout, Groups, Round Robin).

### Team Object
```json
{
  "team_id": "int",
  "team_name": "string",
  "player_1": "string",
  "player_2": "string",
  "seed_rank": "int (optional)",
  "is_disqualified": "bool"
}
```

### TeamMatch Object (Complex!)
Used in all formats. Handles dependency flow (Winner of A goes to B).
```json
{
  "match_id": "int",
  "team_home": "Team Object",
  "team_away": "Team Object (nullable)",
  "status": "string ('tbd' | 'scheduled' | 'playingNow' | 'finished' | 'walkover')",
  "result": "MatchResult Object",
  "feeds_into_match": "int (Match ID this winner moves to)",
  "depends_on": ["List<int> (Match IDs feeding into this one)"],
  "is_bye": "bool",
  "scheduled_time": "string",
  "stage": "string (e.g., 'Quarter Finals')"
}
```

### MatchResult Object
```json
{
  "winner": "string ('home' | 'away')",
  "sets_won_home": "int",
  "sets_won_away": "int",
  "sets": [
    {
      "set_number": "int",
      "games_home": "int",
      "games_away": "int",
      "tiebreak_score": "string"
    }
  ]
}
```
