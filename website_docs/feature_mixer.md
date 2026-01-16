# Feature: Mixer Tournament

## 1. Overview
The "Mixer" mode allows individual players (4-7) to play in a rotating schedule where partners and opponents change every match. The goal is to maximize variety and fairness (everyone plays with everyone).

## 2. Setup Flow (`MixerSetupScreen`)
1.  **Input**: User enters 4-7 player names.
2.  **Configuration**:
    *   **Auto-Sort**: Whether to intelligently reorder matches to prevent back-to-back sitting (Default: true).
    *   **Format**: Best of 3, First to 4, Mix, etc.
    *   **Online Mode**: Optional. Creates a Firebase document if selected.
3.  **Generation**:
    *   Calls `DynamicMixerGenerator.generateMixerSchedule()`.
    *   Generates **all possible unique matchups** (combinations of 4 players).
    *   Groups them into "blocks" to ensure balance.
4.  **Storage**:
    *   Saves `TournamentState` to `SharedPreferences` (key: `padelTournamentState`).
    *   If Online: Creates document in `tournaments/{gameCode}` via `MixerFirebaseService`.

## 3. Core Logic: Dynamic Generation
**File**: `lib/services/dynamic_mixer_generator.dart`

> [!IMPORTANT]
> **See Detailed Algorithm**: [Mixer Schedule Generation](algorithms/mixer_generation.md)

*   **Combinations**: Uses `nCr` to find all unique sets of 4 players.
*   **Pairings**: For each set of 4, generates all 3 possible partnering combinations (AB vs CD, AC vs BD, AD vs BC).
*   **Balancing**: Uses `BalancedBatchGenerator` to order matches such that play/sit counts remain even.

## 4. Core Logic: Sorting & Optimization
**File**: `lib/services/mixer/simple_mixer_sorter.dart`

> [!IMPORTANT]
> **See Detailed Algorithm**: [Mixer Sorting & Optimization](algorithms/mixer_sorting.md)

The scheduler (Smart AI) runs whenever `_resortSchedule()` is called.
1.  **Separation**: Splits matches into Done, Current, Upcoming.
2.  **Sit-Out Queue**: Maintains a rotation of who should sit next.
3.  **Selection**: Picks the best next match from the generated pool.
4.  **Exhaustive Permutation Optimization**: Post-processing step to minimize consecutive team repeats.

## 5. Screen Functionality (`MixerTournamentScreen`)
*   **Current Match**:
    *   Highlighted with "Glow" effect.
    *   **Serving Order**: [See Algorithm: Ranking & Serving](algorithms/mixer_ranking.md)
        *   *Rule*: Fewest serves first.
        *   *Tie-Breaker*: "Hazem" first, then Alphabetical Descending (Z-A).
*   **Actions**:
    *   **Play Now**: Forces an upcoming match to become "Current". Triggers re-sort.
    *   **Edit Score**: Opens `AddSetDialog`.
    *   **Swap Teams**: Swaps Team 1 and Team 2 visual positions.
*   **Pro Features**:
    *   **Hold Player**: "Pause" a player (e.g., injury). They are skipped in scheduling logic until "Unhold".
    *   **Next Up Priority**: User can "Star" a match to force it to top of queue.

## 6. Data Persistence
*   **Local**: `SharedPreferences` stores the full JSON state.
*   **Remote (Firebase)**:
    *   `tournaments` collection.
    *   `DebouncedMixerFirebaseService` handles syncing (debounced 2s to save writes).
    *   **Rules**: Creator is "Admin". Joiners are "Editor" or "Viewer".

## 7. Migration Notes
*   **Web Sync**: The `Debounced` logic is crucial for cost control. Replicate this in React (e.g., `useDebounce` hook before writing to Firestore).
*   **Sorting**: The `SimpleMixerSorter` logic is complex Dart code. Needs careful porting to TypeScript/JavaScript.
