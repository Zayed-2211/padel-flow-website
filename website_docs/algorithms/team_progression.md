# Algorithm: Team Progression & Scoring

**Implementation**: `standings_calculator.dart`, `winner_advancement_service.dart`

## 1. Standings Calculation (Points)
Used for Round Robin and Group Stages.

### Rules
1.  **Win**: 3 Points
2.  **Draw**: 1 Point (Rare)
3.  **Loss**: 0 Points

### Ranking Criteria (Tie-Breakers)
Priority Order:
1.  **Points** (Descending)
2.  **Sets Won** (Descending)
3.  **Games Won** (Descending)
4.  **Goal Difference** (Games Won - Games Lost) (Descending)
5.  **Team Name** (Alphabetical A-Z)

### Pseudo-Code
```javascript
FUNCTION calculateStandings(matches, teams):
  map = initMap(teams)
  
  FOR match IN matches:
    IF match.status != 'completed': CONTINUE
    
    home = map[match.homeId]
    away = map[match.awayId]
    
    // Update raw stats
    home.played++, away.played++
    home.setsWon += match.setsHome
    away.setsWon += match.setsAway
    home.gamesWon += match.gamesHome
    away.gamesWon += match.gamesAway
    
    // Assign Points
    IF match.winner == 'home':
      home.points += 3
    ELSE IF match.winner == 'away':
      away.points += 3
    ELSE:
      home.points += 1
      away.points += 1
      
  // Convert to list
  rankingList = map.values()
  
  // Sort
  rankingList.sort((a, b) => {
    IF a.points != b.points: RETURN b.points - a.points
    IF a.setsWon != b.setsWon: RETURN b.setsWon - a.setsWon
    IF a.gamesWon != b.gamesWon: RETURN b.gamesWon - a.gamesWon
    RETURN a.name.compare(b.name)
  })
  
  RETURN rankingList
```

## 2. Bracket Advancement
Used for Knockout Stages. Links successful matches to future rounds.

### Logic
Every match in a bracket has a `feedsIntoMatch` ID and is part of a `dependsOn` list in the target match.
*   `Match A` (feedsInto: 100)
    *   `dependsOn`: [] (Initial round)
*   `Match B` (feedsInto: 100)
    *   `dependsOn`: []
*   `Match C` (ID: 100)
    *   `dependsOn`: [Match A ID, Match B ID]

### Pseudo-Code
```javascript
FUNCTION advanceWinner(completedMatch, allStages):
  IF completedMatch.result == null: RETURN
  
  targetId = completedMatch.feedsIntoMatch
  IF targetId == null: RETURN // Final match
  
  // Find target match
  targetMatch = findMatchById(allStages, targetId)
  
  // Determine slot (Home or Away)
  // Logic: Check index in dependsOn list
  slotIndex = targetMatch.dependsOn.indexOf(completedMatch.id)
  
  IF slotIndex == 0:
    targetMatch.homeTeam = completedMatch.winner
  ELSE:
    targetMatch.awayTeam = completedMatch.winner
    
  // Update status
  IF targetMatch.homeTeam != null AND targetMatch.awayTeam != null:
    targetMatch.status = 'scheduled' // Ready to play
    
  save(targetMatch)
```
