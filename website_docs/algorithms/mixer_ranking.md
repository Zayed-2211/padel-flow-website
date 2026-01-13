# Algorithm: Mixer Ranking & Serving

**Implementation**: `lib/screens/mixer_tournament_screen.dart` (Serving), `lib/services/mixer_stats_service.dart`

## 1. Serve Order Calculation
**Goal**: Determine the order of 4 servers for the current match.
**Rules**:
1.  **Equity**: Players who have served LEAST should serve first.
2.  **Tie-Breaker 1 (Golden Source)**: If name is "Hazem" (case-insensitive), they go first.
3.  **Tie-Breaker 2 (Consistency)**: Alphabetical Descending (Z to A).

### Pseudo-Code
```javascript
FUNCTION calculateServingOrder(match, allCompletedMatches):
  // 1. Calculate historical serve counts
  servingCounts = {}
  FOR m IN allCompletedMatches:
    FOR server IN m.servingOrder:
      servingCounts[server]++
      
  // 2. Build list for current match players
  candidates = []
  FOR player IN [match.team1, match.team2]:
    candidates.add({
      name: player,
      count: servingCounts[player] ?? 0,
      team: (player in match.team1) ? 1 : 2
    })
    
  // 3. Sort Candidates
  candidates.sort((a, b) => {
    // Primary: Serve Count (Ascending)
    IF a.count != b.count: RETURN a.count - b.count
    
    // Tie-Breaker: Hazem Rule
    IF a.name.lower() == "hazem": RETURN -1 // A comes first
    IF b.name.lower() == "hazem": RETURN 1
    
    // Tie-Breaker: Z -> A
    RETURN b.name.compare(a.name)
  })
  
  // 4. Determine which TEAM starts
  // Sum of counts for Team 1 vs Team 2?
  // Current Logic: The team containing the #1 candidate stats first?
  // CHECK DART CODE: It calculates team totals and lower total starts.
  
  team1Total = sum(candidates.where(team=1).count)
  team2Total = sum(candidates.where(team=2).count)
  
  startingTeam = (team1Total <= team2Total) ? 1 : 2
  
  // 5. Comparison -> Output List
  // Interleave teams: [TeamA_P1, TeamB_P1, TeamA_P2, TeamB_P2]
  finalOrder = []
  
  t1Players = candidates.where(team=1) // already sorted
  t2Players = candidates.where(team=2) // already sorted
  
  IF startingTeam == 1:
    finalOrder = [t1Players[0], t2Players[0], t1Players[1], t2Players[1]]
  ELSE:
    finalOrder = [t2Players[0], t1Players[0], t2Players[1], t1Players[1]]
    
  RETURN finalOrder
```

## 2. Unhold Player Balancing
**Goal**: When a player returns from "On Hold" (injury/break), they shouldn't start with 0 stats (which would force them to never sit for 10 games). They should inherit "average" stats to blend in.

### Pseudo-Code
```javascript
FUNCTION unholdPlayer(player, allActivePlayers):
  // Find the minimum stats among currently active players
  minGames = min(allActivePlayers.map(p => p.gamesPlayed))
  minServes = min(allActivePlayers.map(p => p.timesServed))
  
  // Set "Hidden" offsets
  // The sorter sees (actual + hidden)
  player.hiddenGamesPlayed = minGames
  player.hiddenTimesServed = minServes
```
