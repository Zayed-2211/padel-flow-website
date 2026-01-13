# Algorithm: Mixer Sorting Engine (The "AI")

**Implementation**: `lib/services/mixer/simple_mixer_sorter.dart`

## Goal
Determine the **Optimal Next Match** to play from the pool of upcoming matches.
**Objectives**:
1.  **Fairness**: Equalize "Sit Counts" (everyone sits the same amount).
2.  **Variety**: Avoid same teams playing back-to-back.
3.  **Flow**: Ensure people who just sat utilize the court immediately.

## Pseudo-Code

### 1. Main Sort Function
```javascript
FUNCTION sortSchedule(schedule, allPlayers):
  // 1. Separate matches
  completed = schedule.filter(s => s.status == 'done')
  current = schedule.filter(s => s.status == 'current')
  upcoming = schedule.filter(s => s.status == 'upcoming')
  
  // 2. Calculate Stats for Optimization
  playerStats = calculateStats(completed) // (playCount, sitCount)
  
  // 3. Determine "Sit Out Queue" (Who SHOULD sit next?)
  sitOutQueue = calculateSitOutpriority(allPlayers, playerStats)
  
  // 4. Sort Upcoming Matches iteratively
  sortedUpcoming = []
  WHILE upcoming IS NOT empty:
    // Find best match for the NEXT slot
    bestMatch = findBestMatch(upcoming, sitOutQueue, lastPlayedMatch)
    
    sortedUpcoming.add(bestMatch)
    upcoming.remove(bestMatch)
    
    // Update provisional stats for next iteration
    updateProvisionalStats(bestMatch)

  // 5. Apply Exhaustive Permutation Optimization (The "Anti-Repeat" Fix)
  finalSchedule = optimizeConsecutiveRepeats(sortedUpcoming)
  
  RETURN [...completed, ...current, ...finalSchedule]
```

### 2. Candidate Selection (`findBestMatch`)
```javascript
FUNCTION findBestMatch(candidates, sitOutQueue, lastMatch):
  // Filter 1: Must satisfy Sit Out Queue
  // The match MUST have the "correct" people sitting out if possible
  targetSitters = sitOutQueue.peek()
  primaryCandidates = candidates.filter(m => m.sittingOut == targetSitters)
  
  IF primaryCandidates is empty:
    // Fallback: Pick anyone
    primaryCandidates = candidates
    
  // Filter 2: Score Candidates
  scoredCandidates = []
  FOR match IN primaryCandidates:
    score = 0
    
    // Separation Weight: Prioritize matches we haven't seen in a long time (originalIndex)
    score += (totalMatches - match.originalIndex) * 10
    
    // Repeat Penalty:
    IF match.teams == lastMatch.teams:
      score -= 10000 // Huge penalty for immediate repeat
      
    scoredCandidates.add({match, score})
    
  // Pick highest score
  RETURN scoredCandidates.sortBy(score DESC).first
```

### 3. Exhaustive Permutation Strategy (New Fix)
**Implementation**: `_optimizeSchedule` in `simple_mixer_sorter.dart`

**Problem**: The greedy approach above sometimes paints itself into a corner where ONLY repeated teams are left.
**Solution**: Re-shuffle matches *within* chunks of identical sitters.

```javascript
FUNCTION optimizeConsecutiveRepeats(schedule):
  // Step 1: Chunk matches by "Sitters"
  // Example: [A,B sitting], [A,B sitting], [C,D sitting] -> Chunk 1 (2 matches), Chunk 2 (1 match)
  chunks = groupByConsecutiveSitters(schedule)
  
  bestFullSchedule = schedule
  minRepeats = Infinity
  
  // Step 2: Cartesian Product of Permutations
  // We can reorder matches WITHIN a chunk freely because the sitters are the same.
  
  FOR EACH permutation_combination IN cartesianProduct(chunks.permutations):
    // Reconstruct full schedule
    candidateSchedule = flatten(permutation_combination)
    
    // Count consecutive team repeats
    repeats = countConsecutiveRepeats(candidateSchedule)
    
    IF repeats < minRepeats:
      minRepeats = repeats
      bestFullSchedule = candidateSchedule
      
    IF minRepeats == 0: BREAK // Found perfect schedule
    
  RETURN bestFullSchedule
```
