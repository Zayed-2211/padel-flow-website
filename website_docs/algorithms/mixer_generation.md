# Algorithm: Mixer Schedule Generation

**Implementation**: `lib/services/dynamic_mixer_generator.dart`

## Goal
Generate a balanced schedule of matches for $N$ players (where $4 \le N \le 7$) such that:
1.  All unique combinations of 4 players are generated.
2.  Matches are grouped into "blocks" to ensure variety.
3.  Partnerships are rotated (everyone pairs with everyone in that group of 4).

## Pseudo-Code

### 1. Main Function: `generateMixerSchedule(players)`
```javascript
FUNCTION generateMixerSchedule(players):
  IF players.length < 4: RETURN []

  // Step A: Generate ALL possible unique matches
  allMatches = generateAllUniqueMatches(players)

  // Step B: Group into balanced blocks (Batching)
  // Logic: Use a greedy approach to pick matches that haven't been played recently
  schedule = []
  usedSignatures = Set()
  
  WHILE allMatches is NOT empty:
    // Select a batch of matches that minimizes repetition
    // (Implementation uses BalancedBatchGenerator strategy)
    currentBatch = selectBestNextBatch(allMatches, schedule)
    schedule.addAll(currentBatch)
    remove currentBatch from allMatches

  RETURN schedule
```

### 2. Generate Unique Matches
```javascript
FUNCTION generateAllUniqueMatches(players):
  matches = []
  
  // 1. Find all combinations of 4 players
  combinations = getCombinations(players, 4) // nCr
  
  FOR EACH quartet IN combinations:
    // 2. Identify who is sitting out
    sittingOut = players MINUS quartet
    
    // 3. Generate the 3 unique pairing combinations for these 4
    // P1 plays with P2 (vs P3, P4)
    // P1 plays with P3 (vs P2, P4)
    // P1 plays with P4 (vs P2, P3)
    
    pairings = [
      {team1: [quartet[0], quartet[1]], team2: [quartet[2], quartet[3]]},
      {team1: [quartet[0], quartet[2]], team2: [quartet[1], quartet[3]]},
      {team1: [quartet[0], quartet[3]], team2: [quartet[1], quartet[2]]}
    ]
    
    FOR EACH pair IN pairings:
      matches.add({
        team1: pair.team1,
        team2: pair.team2,
        sittingOut: sittingOut,
        status: 'upcoming'
      })
      
  RETURN matches
```

### 3. Balanced Batch Selection (Simplified)
```javascript
FUNCTION selectBestNextBatch(availableMatches, history):
  // Sort available matches by "Staleness"
  // Staleness = How long ago a similar match (same 4 players) was played
  
  FOR match IN availableMatches:
    calculate staleness_score(match, history)
    
  SORT availableMatches BY staleness_score DESC
  
  // Take top N (Block Size)
  RETURN availableMatches.take(BLOCK_SIZE)
```
