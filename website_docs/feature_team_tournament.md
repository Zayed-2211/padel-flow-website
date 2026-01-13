# Feature: Team Tournament

## 1. Overview
The "Team Tournament" mode supports fixed pairs competing in structured formats. It caters to competitive play with distinct phases (Groups, Brackets).

## 2. Supported Formats
1.  **Round Robin**: Every team plays every other team.
2.  **Knockout**: Single elimination bracket (Quarter -> Semi -> Final).
3.  **Group + Knockout**:
    *   **Phase 1**: Group Stage (Round Robin within groups).
    *   **Phase 2**: Knockout Bracket (Qualified teams advance).

## 3. Setup Flow (`TeamTournamentSetupScreen`)
1.  **Configuration**:
    *   **Format**: Select one of the 3 supported formats.
    *   **Teams**: Input Team Name + Player 1 + Player 2.
    *   **Scoring**:
        *   Sets: 1, 3, or 5.
        *   Games: First to 4, First to 6, or Mixed (e.g., Set 1 is to 6, Set 2 is to 4).
2.  **Group Stage Settings (if applicable)**:
    *   **Group Size**: Prefer 3, Prefer 4, or Mix.
    *   **Qualification**: Top 1 or Top 2 advance.
3.  **Generation**:
    *   Calls specific generator service (`RoundRobinGenerator`, `KnockoutGenerator`, or `GroupKnockoutGenerator`).
    *   Creates detailed `Stage` and `Match` objects with dependencies (`feedsIntoMatch`).

## 4. Core Logic: Generators
**Files**: `lib/services/*_generator.dart`

> [!IMPORTANT]
> **See Detailed Algorithm**: [Team Tournament Generators](algorithms/team_generators.md)

*   **Round Robin**: Standard algorithm (Circle Method).
*   **Knockout**: Power of 2 bracket seeding + linkage.
*   **Group + Knockout**: Hybrid approach.

## 5. Core Logic: Progression
**Files**: `WinnerAdvancementService`, `StatusCalculationService`

> [!IMPORTANT]
> **See Detailed Algorithm**: [Team Progression & Scoring](algorithms/team_progression.md)

*   **Advancement**: Updates `feedsInto` targets.
*   **Standings (`StandingsCalculator`)**: Points, Sets, Games, H2H logic.
*   **Draft Mode**:
    *   Tournaments start in "Draft".
    *   Admin can drag-and-drop to reseed teams or swap groups.
    *   "Start Tournament" locks the structure.

## 6. Screen Functionality (`TeamTournamentScreen`)
*   **Rounds Tab**: Lists matches by Round (Round Robin) or Stage (Knockout). Handled by `RoundDetailScreen` / `StageDetailScreen`.
*   **Standings Tab**: Tables showing P (Played), W, L, Sets, Games, Points.
*   **Teams Tab**: List of teams with roster.
*   **Settings**: Edit scores, disqualify teams, share code.

## 7. Migration Notes
*   **Drag-and-Drop**: The team reseeding in Draft mode uses Flutter's `ReorderableListView`. Needs a web equivalent (e.g., `react-beautiful-dnd`).
*   **Complex State**: The `TournamentState` object is deep/nested (Stages -> Matches -> Teams). React Context or Redux is highly recommended to manage this without prop drilling.
*   **Dependency Graph**: Knockout brackets are essentially directed graphs. Ensure the web data model preserves the `dependsOn` and `feedsIntoMatch` ID links.
