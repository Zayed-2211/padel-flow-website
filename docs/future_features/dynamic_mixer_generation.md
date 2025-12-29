# Dynamic Mixer Match Generation System

## Overview
This document describes the system for dynamically generating and ordering Padel Mixer matches. 
The goal is to replace hardcoded match lists with a fair, balanced algorithm that works for any player count.

---

## 1. Mathematical Foundations

### 1.1 Player Format Constraints

| Players | Matches/Block | Games Each | Sits Each | Partner Balance | Notes |
|---------|--------------|------------|-----------|-----------------|-------|
| **4**   | All unique   | All        | 0         | Perfect         | Trivial: everyone always plays |
| **5**   | 15           | 12         | 3         | 3x each partner | Perfect balance achievable |
| **6**   | 15 (x3 = 45) | 10/block   | 5/block   | ~2-3x each      | 3 groups needed for full coverage |
| **7**   | 14           | 8          | 6         | 1-2x each       | Cannot be perfectly balanced |

### 1.2 Key Invariants

```
For N players, 4 playing per match, (N-4) sitting:
- Total player slots per match = 4
- Total sit slots per match = (N - 4)
- For M matches: 
  - Each player plays = (4 × M) / N
  - Each player sits = ((N-4) × M) / N
```

---

## 2. System Architecture

### 2.1 Two-Phase Design

```
┌─────────────────────┐      ┌─────────────────────┐
│   PHASE 1:          │      │   PHASE 2:          │
│   GENERATION        │ ───► │   ORDERING          │
│   (Create Matches)  │      │   (Sort Schedule)   │
└─────────────────────┘      └─────────────────────┘
         │                            │
         ▼                            ▼
   DynamicMixerGenerator       MixerSortingEngine
   (NEW - to be built)         (EXISTS - enhance)
```

### 2.2 Existing Components

| File | Purpose |
|------|---------|
| `mixer_match_generator.dart` | **Legacy**: Hardcoded 6/7 player groups |
| `mixer_sorting_engine.dart` | **Active**: Greedy sorting algorithm |
| `mixer_setup_screen.dart` | UI + calls generators |

---

## 3. Phase 1: Match Generation (Pseudo-code)

### 3.1 Helper Functions

```pseudo
FUNCTION combinations(items, k):
    """Generate all k-size combinations from items. FINITE: C(n,k) results."""
    IF k == 0:
        RETURN [[]]
    IF items.isEmpty:
        RETURN []
    
    result = []
    first = items[0]
    rest = items[1:]
    
    // Include first item
    FOR combo IN combinations(rest, k - 1):
        result.add([first] + combo)
    
    // Exclude first item
    FOR combo IN combinations(rest, k):
        result.add(combo)
    
    RETURN result
    // GUARANTEED TERMINATION: items shrinks each recursion


FUNCTION getPairings(fourPlayers):
    """Get all 3 ways to pair 4 players. Always returns exactly 3."""
    // [A, B, C, D] → [(AB, CD), (AC, BD), (AD, BC)]
    p = fourPlayers
    RETURN [
        (team1: [p[0], p[1]], team2: [p[2], p[3]]),
        (team1: [p[0], p[2]], team2: [p[1], p[3]]),
        (team1: [p[0], p[3]], team2: [p[1], p[2]])
    ]
    // GUARANTEED TERMINATION: Fixed 3 outputs


FUNCTION makeTeamSignature(team):
    """Create sorted key for a team. Example: ['Bob', 'Alice'] → 'Alice-Bob'"""
    RETURN team.sorted().join('-')


FUNCTION makeMatchSignature(team1, team2):
    """Create unique key for a match. Order-independent."""
    sig1 = makeTeamSignature(team1)
    sig2 = makeTeamSignature(team2)
    RETURN [sig1, sig2].sorted().join('_vs_')
    // Example: 'Alice-Bob_vs_Carol-Dave'
```

### 3.2 Core Generation Function

```pseudo
FUNCTION generateAllUniqueMatches(players):
    """
    Generate ALL possible unique matches for N players.
    
    COUNTS:
    - 4 players: C(4,4) × 3 = 1 × 3 = 3 matches
    - 5 players: C(5,4) × 3 = 5 × 3 = 15 matches
    - 6 players: C(6,4) × 3 = 15 × 3 = 45 matches
    - 7 players: C(7,4) × 3 = 35 × 3 = 105 matches
    
    GUARANTEED TERMINATION: Finite nested loops.
    """
    matches = []
    usedSignatures = SET()
    
    // Step 1: Get all combinations of 4 players
    playerCombos = combinations(players, 4)
    // FINITE: C(n, 4) combos
    
    FOR combo IN playerCombos:
        // Step 2: Get all 3 pairings for these 4
        pairings = getPairings(combo)
        // FINITE: Always 3
        
        FOR pairing IN pairings:
            sig = makeMatchSignature(pairing.team1, pairing.team2)
            
            // Step 3: Deduplicate
            IF sig NOT IN usedSignatures:
                usedSignatures.add(sig)
                
                // Calculate who sits out
                sittingOut = players.filter(p => p NOT IN combo)
                
                matches.add(Match(
                    team1: pairing.team1,
                    team2: pairing.team2,
                    sitting: sittingOut,
                    signature: sig
                ))
    
    RETURN matches
    // NO INFINITE LOOP: Both loops are bounded by finite combinatorics
```

### 3.3 Block Generation (With Duplicate Handling)

```pseudo
FUNCTION generateNextBlock(existingMatches, players, blockSize):
    """
    Generate the NEXT block of matches, avoiding recent duplicates.
    
    INPUTS:
    - existingMatches: All matches already in tournament (done + upcoming)
    - players: List of player names
    - blockSize: Number of matches to generate (e.g., 15)
    
    EDGE CASES HANDLED:
    - Empty existingMatches → Generate fresh
    - User manually added duplicates → Track in signature map
    - All unique matches exhausted → Allow stale repeats
    
    GUARANTEED TERMINATION: Bounded by blockSize.
    """
    
    // Step 1: Build signature → last_played_index map from EXISTING matches
    signatureLastIndex = MAP()
    FOR i, match IN enumerate(existingMatches):
        sig = makeMatchSignature(match.team1, match.team2)
        signatureLastIndex[sig] = i  // Later occurrences overwrite earlier
    
    // Step 2: Generate all possible unique matches
    allPossible = generateAllUniqueMatches(players)
    // FINITE: See counts above
    
    // Step 3: Partition into UNUSED and USED
    unused = []
    used = []
    FOR match IN allPossible:
        IF match.signature IN signatureLastIndex:
            used.add(match)
        ELSE:
            unused.add(match)
    
    // Step 4: Prioritize unused, then sort used by "staleness"
    candidates = []
    
    IF unused.length >= blockSize:
        // Plenty of fresh matches available
        candidates = unused.shuffle().take(blockSize)
    ELSE:
        // Need to reuse some matches
        currentIndex = existingMatches.length
        
        // Calculate staleness for each used match
        FOR match IN used:
            lastIndex = signatureLastIndex[match.signature]
            match.staleness = currentIndex - lastIndex
        
        // Sort used by staleness DESCENDING (oldest first)
        used.sortBy(match => -match.staleness)
        
        // Combine: unused first, then oldest used matches
        candidates = unused + used
        candidates = candidates.take(blockSize)
    
    // Step 5: Assign indices for new matches
    result = []
    nextIndex = existingMatches.length
    FOR i, match IN enumerate(candidates):
        match.originalIndex = nextIndex + i
        match.status = 'upcoming'
        result.add(match)
    
    RETURN result
    // GUARANTEED: Returns exactly min(blockSize, allPossible.length) matches
```

---

## 4. Phase 2: Sorting Engine (Pseudo-code)

### 4.1 State Snapshot Builder

```pseudo
FUNCTION buildSnapshot(allMatches, players):
    """
    Build a complete state snapshot from match history.
    
    HANDLES:
    - Done matches: Fully counted
    - Current match: Counted as played
    - Skipped matches: EXCLUDED from counting (they didn't happen)
    - Upcoming matches: EXCLUDED (not yet played)
    
    GUARANTEED TERMINATION: Single pass through matches.
    """
    snapshot = {
        gamesPlayed: MAP(player => 0 FOR player IN players),
        gamesSat: MAP(player => 0 FOR player IN players),
        pairCount: MAP(),        // "Alice-Bob" → 3
        teamLastIndex: MAP(),    // "Alice-Bob" → 12 (last match index)
        matchLastIndex: MAP(),   // "Alice-Bob_vs_Carol-Dave" → 8
        lastSittingPlayers: [],  // Who sat in the PREVIOUS match
        lastPlayingPairs: [],    // Which pairs played in PREVIOUS match
        sitOutQueue: players.copy()  // For 5-player rotation
    }
    
    // Only process DONE and CURRENT matches
    processable = allMatches.filter(m => m.status IN ['done', 'current'])
    processable.sortBy(m => m.originalIndex)
    
    FOR match IN processable:
        // Update play counts
        playingPlayers = match.team1 + match.team2
        FOR player IN playingPlayers:
            snapshot.gamesPlayed[player] += 1
        
        // Update sit counts
        sittingPlayers = match.sitting
        FOR player IN sittingPlayers:
            snapshot.gamesSat[player] += 1
        
        // Update pair counts and last-seen
        team1Sig = makeTeamSignature(match.team1)
        team2Sig = makeTeamSignature(match.team2)
        matchSig = makeMatchSignature(match.team1, match.team2)
        
        snapshot.pairCount[team1Sig] = (snapshot.pairCount[team1Sig] ?? 0) + 1
        snapshot.pairCount[team2Sig] = (snapshot.pairCount[team2Sig] ?? 0) + 1
        
        snapshot.teamLastIndex[team1Sig] = match.originalIndex
        snapshot.teamLastIndex[team2Sig] = match.originalIndex
        snapshot.matchLastIndex[matchSig] = match.originalIndex
        
        // Update "last game" trackers (for consecutive prevention)
        snapshot.lastSittingPlayers = sittingPlayers
        snapshot.lastPlayingPairs = [team1Sig, team2Sig]
        
        // Update sit-out queue (5-player)
        IF players.length == 5 AND sittingPlayers.length == 1:
            sitter = sittingPlayers[0]
            snapshot.sitOutQueue.remove(sitter)
            snapshot.sitOutQueue.add(sitter)  // Move to back
    
    RETURN snapshot
```

### 4.2 Match Validation (Hard Constraints)

```pseudo
FUNCTION isMatchValid(match, snapshot, strictMode):
    """
    Check if a match can be played next without violating hard constraints.
    
    HARD CONSTRAINTS (strictMode = true):
    1. No player sits out twice in a row
    2. No team plays twice in a row
    
    RELAXED CONSTRAINTS (strictMode = false):
    1. No player sits out twice in a row (still enforced)
    2. Teams CAN repeat (relaxed)
    
    GUARANTEED TERMINATION: O(players) checks.
    """
    
    // Constraint 1: Consecutive sit-out prevention
    FOR player IN match.sitting:
        IF player IN snapshot.lastSittingPlayers:
            RETURN false  // Would sit twice in a row
    
    // Constraint 2: Consecutive pair prevention (if strict)
    IF strictMode:
        team1Sig = makeTeamSignature(match.team1)
        team2Sig = makeTeamSignature(match.team2)
        
        IF team1Sig IN snapshot.lastPlayingPairs:
            RETURN false  // Team played last game
        IF team2Sig IN snapshot.lastPlayingPairs:
            RETURN false
    
    RETURN true
```

### 4.3 Match Scoring (Soft Preferences)

```pseudo
FUNCTION scoreMatch(match, snapshot, currentIndex, totalPlayers):
    """
    Score a match for optimality. LOWER IS BETTER.
    
    SCORING FACTORS:
    - Sit-out balance: Prefer players who sat less
    - Play balance: Prefer players who played less
    - Team recency: Penalize recently-played teams
    - Match recency: Penalize recently-played exact matchups
    
    GUARANTEED TERMINATION: O(players) calculations.
    """
    score = 0.0
    
    // === Factor 1: Sit-out balance ===
    // Who SHOULD sit next? The player who sat least.
    minSitCount = MIN(snapshot.gamesSat.values())
    
    FOR player IN match.sitting:
        sitCount = snapshot.gamesSat[player]
        sitDeviation = sitCount - minSitCount
        score += sitDeviation * 1000  // Heavy weight
    
    // === Factor 2: Play balance ===
    minPlayCount = MIN(snapshot.gamesPlayed.values())
    
    FOR player IN (match.team1 + match.team2):
        playCount = snapshot.gamesPlayed[player]
        playDeviation = playCount - minPlayCount
        score += playDeviation * 100  // Medium weight
    
    // === Factor 3: Team recency ===
    team1Sig = makeTeamSignature(match.team1)
    team2Sig = makeTeamSignature(match.team2)
    
    FOR teamSig IN [team1Sig, team2Sig]:
        lastIndex = snapshot.teamLastIndex[teamSig] ?? -999
        gamesSince = currentIndex - lastIndex
        
        IF gamesSince < 5:  // Team played recently
            recencyPenalty = (5 - gamesSince) * 200
            score += recencyPenalty
    
    // === Factor 4: Match recency (exact same matchup) ===
    matchSig = makeMatchSignature(match.team1, match.team2)
    lastMatchIndex = snapshot.matchLastIndex[matchSig] ?? -999
    gamesSinceMatch = currentIndex - lastMatchIndex
    
    IF gamesSinceMatch < 10:
        score += (10 - gamesSinceMatch) * 300
    
    // === Factor 5: Queue position (5-player only) ===
    IF totalPlayers == 5 AND match.sitting.length == 1:
        sitter = match.sitting[0]
        queuePos = snapshot.sitOutQueue.indexOf(sitter)
        score += queuePos * 2000  // Front of queue should sit
    
    RETURN score
```

### 4.4 Main Sorting Algorithm

```pseudo
FUNCTION sortUpcomingMatches(allMatches, players):
    """
    Sort all UPCOMING matches into optimal order.
    
    HANDLES:
    - Done matches: Left in place
    - Current match: Left in place
    - Skipped matches: Moved to end
    - Upcoming matches: SORTED by greedy selection
    - On-hold matches: Pushed to back of queue
    - Priority matches: Jump to front
    
    GUARANTEED TERMINATION: 
    - Outer loop: Exactly `upcoming.length` iterations
    - No infinite loop possible: We always remove one match per iteration
    """
    
    // === Step 1: Partition matches by status ===
    done = allMatches.filter(m => m.status == 'done').sortBy(m => m.originalIndex)
    current = allMatches.filter(m => m.status == 'current')
    upcoming = allMatches.filter(m => m.status == 'upcoming')
    skipped = allMatches.filter(m => m.status == 'skipped')
    
    IF upcoming.isEmpty:
        RETURN done + current + skipped  // Nothing to sort
    
    // === Step 2: Build initial snapshot ===
    snapshot = buildSnapshot(done + current, players)
    
    // === Step 3: Greedy selection loop ===
    sorted = []
    remaining = upcoming.copy()
    currentIndex = (done + current).length
    
    // FINITE LOOP: remaining shrinks by 1 each iteration
    WHILE remaining.isNotEmpty:
        
        // --- Separate by priority ---
        highPriority = remaining.filter(m => m.queuePriority > 0)
        normal = remaining.filter(m => m.queuePriority == 0 AND NOT m.isOnHold)
        onHold = remaining.filter(m => m.isOnHold AND m.queuePriority == 0)
        
        chosen = null
        
        // --- Priority 1: High priority matches (user boosted) ---
        IF highPriority.isNotEmpty:
            chosen = highPriority.maxBy(m => m.queuePriority)
        
        // --- Priority 2: Normal matches (constraint-based) ---
        ELSE IF normal.isNotEmpty:
            
            // Try strict validation first
            valid = normal.filter(m => isMatchValid(m, snapshot, strictMode=true))
            
            // Fallback: Relax pair constraint
            IF valid.isEmpty:
                valid = normal.filter(m => isMatchValid(m, snapshot, strictMode=false))
            
            // Last resort: Take any normal match
            IF valid.isEmpty:
                valid = normal
            
            // Score and select best
            scored = valid.map(m => (m, scoreMatch(m, snapshot, currentIndex, players.length)))
            scored.sortBy(entry => entry.score)
            chosen = scored.first().match
        
        // --- Priority 3: On-hold matches (only if nothing else) ---
        ELSE IF onHold.isNotEmpty:
            chosen = onHold.first()
        
        // --- Safety: This should never happen if remaining is non-empty ---
        IF chosen == null:
            THROW Error("Impossible: remaining non-empty but no match selected")
        
        // --- Update state ---
        sorted.add(chosen)
        remaining.remove(chosen)  // CRITICAL: Ensures loop terminates
        
        // Simulate this match being played
        updateSnapshotWithMatch(snapshot, chosen, players)
        currentIndex += 1
    
    // === Step 4: Reassemble final order ===
    result = done + current + sorted + skipped
    
    // === Step 5: Renumber set names ===
    FOR i, match IN enumerate(result):
        IF match.status != 'skipped':
            match.setName = "Set ${i + 1}"
    
    RETURN result
```

### 4.5 Snapshot Update Helper

```pseudo
FUNCTION updateSnapshotWithMatch(snapshot, match, players):
    """
    Update snapshot to simulate a match being played.
    Called during greedy sorting to track virtual state.
    
    GUARANTEED TERMINATION: O(players) operations.
    """
    
    // Update play counts
    FOR player IN (match.team1 + match.team2):
        snapshot.gamesPlayed[player] += 1
    
    // Update sit counts
    FOR player IN match.sitting:
        snapshot.gamesSat[player] += 1
    
    // Update pair tracking
    team1Sig = makeTeamSignature(match.team1)
    team2Sig = makeTeamSignature(match.team2)
    
    snapshot.pairCount[team1Sig] = (snapshot.pairCount[team1Sig] ?? 0) + 1
    snapshot.pairCount[team2Sig] = (snapshot.pairCount[team2Sig] ?? 0) + 1
    snapshot.teamLastIndex[team1Sig] = match.originalIndex
    snapshot.teamLastIndex[team2Sig] = match.originalIndex
    
    // Update last-game trackers
    snapshot.lastSittingPlayers = match.sitting
    snapshot.lastPlayingPairs = [team1Sig, team2Sig]
    
    // Update sit-out queue (5-player)
    IF players.length == 5 AND match.sitting.length == 1:
        sitter = match.sitting[0]
        snapshot.sitOutQueue.remove(sitter)
        snapshot.sitOutQueue.add(sitter)
```

---

## 5. Edge Case Reference

| Scenario | Handling |
|----------|----------|
| **Empty tournament** | `buildSnapshot` returns zeros; sorting works normally |
| **All matches skipped** | No `done` matches; snapshot empty; all upcoming sorted |
| **User adds duplicate match** | Accepted; `signatureLastIndex` tracks it; sorting avoids recent |
| **All unique exhausted** | `generateNextBlock` reuses oldest matches first |
| **Player sits 2× in row constraint fails** | Relaxed mode tried; last-resort takes any match |
| **On-hold match only option** | On-hold processed after normal pool empty |
| **Priority match during sort** | Jumped to front regardless of constraints |
| **7 players: imperfect balance** | Scoring minimizes variance; accepts ±1 deviation |

---

## 6. Infinite Loop Prevention Summary

| Function | Termination Guarantee |
|----------|----------------------|
| `combinations(n, k)` | Recursion depth = n, each call shrinks input |
| `generateAllUniqueMatches` | Nested loops over finite C(n,4) × 3 |
| `generateNextBlock` | Returns `min(blockSize, allPossible.length)` |
| `buildSnapshot` | Single pass over matches |
| `sortUpcomingMatches` | `remaining.remove(chosen)` ensures progress |
| `scoreMatch` | O(players) arithmetic only |

---

## 7. Implementation Checklist

### Phase 1: Generator
- [ ] Create `lib/services/dynamic_mixer_generator.dart`
- [ ] Implement `combinations<T>(list, k)` helper
- [ ] Implement `getPairings(fourPlayers)` 
- [ ] Implement `generateAllUniqueMatches(players)`
- [ ] Implement `generateNextBlock(existing, players, size)`
- [ ] Add signature utilities for deduplication

### Phase 2: Sorting Engine Updates  
- [ ] Add `teamLastIndex` to `TournamentSnapshot`
- [ ] Add `matchLastIndex` to `TournamentSnapshot`
- [ ] Enhance `scoreMatch` with recency penalties
- [ ] Ensure `buildSnapshot` excludes skipped matches

### Phase 3: UI Integration
- [ ] Add "Use Dynamic Generation (Beta)" checkbox
- [ ] Wire to call `DynamicMixerGenerator` vs legacy
- [ ] Test 4, 5, 6, 7 player counts

---

## 8. Validation Tests

```pseudo
TEST "5 players: perfect sit-out rotation":
    matches = generateAllUniqueMatches(['A', 'B', 'C', 'D', 'E'])
    sorted = sortUpcomingMatches(matches, players)
    
    FOR player IN players:
        sitCount = COUNT(m IN sorted WHERE player IN m.sitting)
        ASSERT sitCount == 3
    
    // No consecutive sit-outs
    FOR i IN 1..sorted.length:
        prev = sorted[i-1].sitting
        curr = sorted[i].sitting
        ASSERT intersection(prev, curr).isEmpty


TEST "6 players: no immediate team repeat":
    matches = generateAllUniqueMatches(6 players)
    sorted = sortUpcomingMatches(matches, players)
    
    FOR i IN 1..sorted.length:
        prevPairs = [makeTeamSig(sorted[i-1].team1), makeTeamSig(sorted[i-1].team2)]
        currPairs = [makeTeamSig(sorted[i].team1), makeTeamSig(sorted[i].team2)]
        ASSERT intersection(prevPairs, currPairs).isEmpty


TEST "Extend beyond unique: staleness applied":
    players = ['A', 'B', 'C', 'D', 'E']
    first15 = generateNextBlock([], players, 15)  // All unique
    next15 = generateNextBlock(first15, players, 15)  // Must reuse
    
    // Verify oldest matches from first15 are reused
    FOR match IN next15:
        // Should be matches from early in first15, not recent ones
        ASSERT match.staleness >= 10
```

