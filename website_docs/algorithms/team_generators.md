# Algorithm: Team Tournament Generators

**Implementation**: `lib/services/*_generator.dart`

## 1. Round Robin (Circle Method)
**File**: `round_robin_generator.dart`

### Pseudo-Code
```javascript
FUNCTION generateRoundRobin(teams):
  IE teams.length is ODD:
    add "BYE" team
    
  numRounds = teams.length - 1
  halfSize = teams.length / 2
  
  rounds = []
  
  // Fixed position: Index 0
  // Rotating: Indices 1..N-1
  
  FOR round IN 1 TO numRounds:
    matches = []
    
    // Match 1: Fixed vs Last Element of Rotating
    matches.add(TeamMatch(teams[0], teams[last]))
    
    // Remaining pairs
    FOR i IN 0 TO (halfSize - 2):
      home = rotating[i]
      away = rotating[end - 1 - i]
      matches.add(TeamMatch(home, away))
      
    rounds.add(matches)
    
    // Rotate Clockwise
    // [1, 2, 3] -> [3, 1, 2]
    rotate(rotating)
    
  RETURN rounds
```

## 2. Knockout Bracket
**File**: `knockout_generator.dart`

### Pseudo-Code
```javascript
FUNCTION generateKnockout(teams):
  // 1. Calculate dimensions
  // Bracket size must be Power of 2 (2, 4, 8, 16, 32)
  size = nextPowerOf2(teams.length)
  numByes = size - teams.length
  
  // 2. Seeding
  // Pad the team list with BYEs (nulls)
  // Reorder standard seeding (1 vs Size, 2 vs Size-1...)
  // Order: [1, 16, 8, 9, 4, 13...]
  seededTeams = seed(teams, numByes)
  
  // 3. Generate Stages
  stages = []
  currentMatches = []
  
  // Stage 1 (Round of X)
  FOR i = 0 TO seededTeams.length STEP 2:
    p1 = seededTeams[i]
    p2 = seededTeams[i+1]
    
    match = Match(p1, p2)
    IF p1 or p2 is BYE:
      match.status = 'completed'
      match.winner = (p1 != null) ? p1 : p2
      
    currentMatches.add(match)
    
  // Subsequent Stages
  // Link matches: Match A + Match B -> Match C
  WHILE currentMatches.length > 1:
    nextMatches = []
    
    FOR i = 0 TO currentMatches.length STEP 2:
      m1 = currentMatches[i]
      m2 = currentMatches[i+1]
      
      // Create next match placeholder
      nextMatch = Match(TBD, TBD)
      
      // Link IDs (Critical for flow)
      m1.feedsInto = nextMatch.id
      m2.feedsInto = nextMatch.id
      nextMatch.dependsOn = [m1.id, m2.id]
      
      nextMatches.add(nextMatch)
      
    currentMatches = nextMatches
    
  RETURN stages
```
