# Padel Manager V2 - App Architecture Documentation

## Overview
Padel Manager is a Flutter application for managing padel tournaments. It supports two main tournament types:
1. **Mixer Tournaments** - Individual player-based tournaments with dynamic team formation
2. **Team Tournaments** - Team-based tournaments with multiple formats (Round Robin, Knockout, Group+Knockout)

---

## Project Structure

```
lib/
├── main.dart                    # App entry point
├── app_theme.dart               # Theme definitions (28KB - MAIN STYLE FILE)
├── firebase_options.dart        # Firebase configuration
│
├── config/
│   └── online_tournament_config.dart    # Tournament configuration constants
│
├── models/
│   ├── mixer_tournament_models.dart     # Mixer tournament data models
│   ├── team_tournament_models.dart      # Team tournament data models (50KB)
│   ├── sponsor_model.dart               # Sponsor data model
│   └── unified_tournament.dart          # Unified tournament wrapper
│
├── providers/
│   ├── pro_provider.dart                # Pro subscription state management
│   └── theme_provider.dart              # Theme state management
│
├── screens/                             # 26 screen files
│   ├── home_screen.dart                 # Main home screen (71KB)
│   ├── profile_screen.dart              # User profile
│   ├── settings_screen.dart             # App settings
│   │
│   │ # Mixer Tournament Screens
│   ├── mixer_setup_screen.dart          # Create mixer tournament (49KB)
│   ├── join_mixer_screen.dart           # Join mixer via code
│   ├── live_mixer_screen.dart           # Live mixer management
│   ├── mixer_tournament_screen.dart     # Main mixer screen (73KB)
│   ├── mixer_settings_screen.dart       # Mixer settings
│   ├── mixer_player_stats_screen.dart   # Player statistics
│   │
│   │ # Team Tournament Screens
│   ├── team_tournament_setup_screen.dart # Create team tournament (55KB)
│   ├── join_tournament_screen.dart       # Join tournament via code
│   ├── team_tournament_join_screen.dart  # Team tournament join flow
│   ├── live_team_tournament_screen.dart  # Live team tournament
│   ├── team_tournament_screen.dart       # Main team tournament (71KB)
│   ├── tournament_settings_screen.dart   # Tournament settings
│   ├── tournament_preview_screen.dart    # Preview before starting
│   │
│   │ # Detail Screens
│   ├── group_detail_screen.dart          # Group details (31KB)
│   ├── round_detail_screen.dart          # Round details
│   ├── stage_detail_screen.dart          # Knockout stage details (33KB)
│   ├── team_detail_screen.dart           # Team details (40KB)
│   ├── team_match_detail_screen.dart     # Match details (32KB)
│   │
│   │ # History & Other
│   ├── tournament_history_screen.dart    # Tournament history (42KB)
│   │
│   │ # Subscription & Sponsors
│   ├── pro_offer_screen.dart             # Pro subscription offer
│   ├── pro_details_screen.dart           # Pro subscription details
│   ├── sponsor_management_screen.dart    # Manage sponsors
│   └── sponsor_detail_screen.dart        # Sponsor details
│
├── services/                            # 28 service files
│   ├── auth_service.dart                # Authentication
│   ├── firebase_service.dart            # Base Firebase service
│   │
│   │ # Mixer Services
│   ├── mixer_firebase_service.dart      # Mixer Firebase operations
│   ├── debounced_mixer_firebase_service.dart
│   ├── dynamic_mixer_generator.dart     # Dynamic match generation
│   ├── balanced_batch_generator.dart    # Balanced batch generation
│   ├── mixer_sorting_engine.dart        # Sorting engine
│   ├── mixer/                           # Mixer sorting strategies
│   │   ├── mixer_sorting_helpers.dart
│   │   ├── mixer_sorting_strategy.dart
│   │   ├── simple_mixer_sorter.dart
│   │   ├── simple_sitout_queue.dart
│   │   └── strategies/
│   │       ├── backtracking_strategy.dart
│   │       └── greedy_strategy.dart
│   │
│   │ # Team Tournament Services
│   ├── team_tournament_firebase_service.dart
│   ├── debounced_firebase_service.dart
│   ├── team_tournament_storage.dart     # Local storage
│   ├── team_tournament_code_generator.dart
│   ├── team_tournament_validator.dart
│   │
│   │ # Tournament Generation
│   ├── round_robin_generator.dart       # Round robin format
│   ├── knockout_generator.dart          # Knockout format
│   ├── group_knockout_generator.dart    # Group + Knockout format
│   ├── group_knockout_updater_v2.dart   # Update knockout with qualifiers
│   ├── group_distribution_service.dart  # Distribute teams to groups
│   │
│   │ # Tournament Logic
│   ├── standings_calculator.dart        # Calculate standings
│   ├── tie_breaker_service.dart         # Tie breaker logic
│   ├── score_validation_service.dart    # Validate scores
│   ├── status_calculation_service.dart  # Auto-calculate statuses
│   ├── winner_advancement_service.dart  # Advance winners
│   ├── tournament_completion_service.dart # Finalize tournaments
│   ├── tournament_edit_service.dart     # Edit tournament structure
│   │
│   │ # Other Services
│   ├── session_management_service.dart  # Session management
│   ├── report_service.dart              # Reporting
│   └── sponsor_service.dart             # Sponsor operations
│
├── widgets/                             # Reusable widgets
│   ├── common/                          # (Empty)
│   │
│   │ # Root Level Widgets
│   ├── empty_state.dart                 # Empty state display
│   ├── gradient_dialog.dart             # Gradient dialog base
│   ├── loading_dialog.dart              # Loading indicator dialog
│   ├── tournament_expiry_banner.dart    # Expiry warning banner
│   │
│   │ # Team Tournament Widgets
│   ├── group_card_widget.dart           # Group card (18KB)
│   ├── group_edit_dialog.dart           # Edit group dialog
│   ├── round_card_widget.dart           # Round card
│   ├── round_edit_dialog.dart           # Edit round dialog
│   ├── stage_card_widget.dart           # Knockout stage card (14KB)
│   ├── stage_edit_dialog.dart           # Edit stage dialog
│   ├── match_card_widget.dart           # Match card
│   ├── match_edit_dialog.dart           # Edit match dialog
│   ├── match_results_dialog.dart        # Enter match results
│   ├── tournament_completion_dialog.dart # Finalize tournament (29KB)
│   │
│   ├── dialogs/
│   │   ├── add_team_dialog.dart         # Add new team
│   │   ├── disqualify_team_dialog.dart  # Disqualify team
│   │   ├── team_swap_dialog.dart        # Swap teams
│   │   └── tournament_schedule_dialog.dart # Schedule dialog (21KB)
│   │
│   ├── history/
│   │   ├── tournament_history_card.dart # History card (27KB)
│   │   └── delete_filter_dialog.dart    # Delete/filter dialog (21KB)
│   │
│   ├── mixer/
│   │   ├── match_card.dart              # Mixer match card (30KB)
│   │   ├── add_set_dialog.dart          # Add set scores
│   │   ├── match_filter_dialog.dart     # Filter matches
│   │   ├── rankings_dialog.dart         # Rankings display
│   │   └── share_dialog.dart            # Share tournament
│   │
│   ├── preview/
│   │   ├── bracket_preview_widget.dart  # Knockout bracket preview
│   │   ├── groups_preview_widget.dart   # Groups preview
│   │   ├── rounds_preview_widget.dart   # Rounds preview
│   │   └── reorderable_team_list.dart   # Reorderable team list
│   │
│   ├── subscription/
│   │   ├── pro_info_dialog.dart         # Pro info dialog (14KB)
│   │   ├── upgrade_button.dart          # Upgrade button
│   │   └── upgrade_dialog.dart          # Upgrade dialog
│   │
│   ├── team/
│   │   ├── matches_tab.dart             # Matches tab content
│   │   ├── rounds_tab.dart              # Rounds tab content
│   │   ├── standings_tab.dart           # Standings tab (20KB)
│   │   └── teams_tab.dart               # Teams tab (15KB)
│   │
│   └── tournament/
│       ├── draft_mode_bottom_bar.dart   # Draft mode bar
│       └── tournament_settings_tab.dart # Settings tab (22KB)
│
└── utils/
    └── error_handling_utils.dart        # Error handling utilities
```

---

## App Flow & Navigation

### Entry Points
```
main.dart
    └── MaterialApp
        └── HomeScreen (home_screen.dart)
```

### Home Screen Navigation
```
HomeScreen
├── [Tab 1] Mixer Tournaments
│   ├── Create New → MixerSetupScreen
│   ├── Join → JoinMixerScreen
│   └── Active/History → MixerTournamentScreen
│
├── [Tab 2] Team Tournaments
│   ├── Create New → TeamTournamentSetupScreen
│   ├── Join → JoinTournamentScreen / TeamTournamentJoinScreen
│   └── Active/History → TeamTournamentScreen
│
├── [Tab 3] History → TournamentHistoryScreen
│
├── [Profile Icon] → ProfileScreen
├── [Settings Icon] → SettingsScreen
└── [Pro Badge] → ProOfferScreen / ProDetailsScreen
```

### Mixer Tournament Flow
```
MixerSetupScreen (Create)
    └── MixerTournamentScreen (Main)
        ├── [Matches Tab] → Match cards with scoring
        ├── [Players Tab] → Player list
        ├── [Rankings Tab] → Rankings display
        └── [Settings Tab] → MixerSettingsScreen
            └── MixerPlayerStatsScreen (per player)
```

### Team Tournament Flow
```
TeamTournamentSetupScreen (Create)
    └── TournamentPreviewScreen (Preview)
        └── TeamTournamentScreen (Main)
            │
            ├── [Round Robin Format]
            │   ├── [Rounds Tab] → RoundCardWidget → RoundDetailScreen
            │   ├── [Standings Tab] → StandingsTab
            │   └── [Teams Tab] → TeamsTab → TeamDetailScreen
            │
            ├── [Knockout Format]
            │   ├── [Matches Tab] → StageCardWidget → StageDetailScreen
            │   └── [Teams Tab] → TeamsTab → TeamDetailScreen
            │
            ├── [Group + Knockout Format]
            │   ├── [Groups Tab] → GroupCardWidget → GroupDetailScreen
            │   │                                      ├── [Rounds Tab]
            │   │                                      └── [Standings Tab]
            │   ├── [Knockout Tab] → StageCardWidget → StageDetailScreen
            │   └── [Teams Tab] → TeamsTab → TeamDetailScreen
            │
            └── [Settings Tab] → TournamentSettingsScreen
```

### Detail Screen Hierarchy
```
TeamTournamentScreen
├── GroupDetailScreen
│   └── RoundDetailScreen
│       └── TeamMatchDetailScreen
├── RoundDetailScreen
│   └── TeamMatchDetailScreen
├── StageDetailScreen
│   └── TeamMatchDetailScreen
└── TeamDetailScreen
```

---

## Data Flow

### Firebase Structure
```
Firestore
├── users/{userId}
│   ├── profile data
│   └── subscription status
│
├── mixer_tournaments/{tournamentId}
│   ├── tournament metadata
│   ├── players[]
│   ├── matches[]
│   └── settings
│
├── team_tournaments/{tournamentId}
│   ├── tournament metadata
│   ├── teams[]
│   ├── groups[] (if applicable)
│   │   └── rounds[]
│   │       └── matches[]
│   ├── knockoutStages[] (if applicable)
│   │   └── matches[]
│   └── settings
│
└── sponsors/{sponsorId}
    └── sponsor data
```

### State Management
- **Provider** for global state (Pro subscription, Theme)
- **StatefulWidget** with local state for screens
- **StreamBuilder** for real-time Firebase updates
- **Local Storage** for offline support (team_tournament_storage.dart)

---

## Key Connections

### Screen → Service Dependencies
| Screen | Primary Services |
|--------|-----------------|
| MixerTournamentScreen | MixerFirebaseService, DebouncedMixerFirebaseService, BalancedBatchGenerator |
| TeamTournamentScreen | TeamTournamentFirebaseService, DebouncedFirebaseService, StandingsCalculator |
| GroupDetailScreen | StatusCalculationService, StandingsCalculator |
| RoundDetailScreen | StatusCalculationService |
| StageDetailScreen | WinnerAdvancementService, StatusCalculationService |

### Widget → Screen Dependencies
| Widget | Used In |
|--------|---------|
| GroupCardWidget | TeamTournamentScreen |
| RoundCardWidget | TeamTournamentScreen, GroupDetailScreen |
| StageCardWidget | TeamTournamentScreen |
| MatchCardWidget | RoundDetailScreen, StageDetailScreen |
| TournamentHistoryCard | TournamentHistoryScreen |

### Dialog → Parent Dependencies
| Dialog | Triggered From |
|--------|---------------|
| MatchResultsDialog | MatchCardWidget, TeamMatchDetailScreen |
| MatchEditDialog | MatchCardWidget, TeamMatchDetailScreen |
| GroupEditDialog | GroupCardWidget, GroupDetailScreen |
| RoundEditDialog | RoundCardWidget, RoundDetailScreen |
| StageEditDialog | StageCardWidget, StageDetailScreen |
| AddTeamDialog | TeamTournamentScreen, TeamsTab |
| TeamSwapDialog | TeamDetailScreen |
| DisqualifyTeamDialog | TeamDetailScreen |

---

## Tournament Types & Formats

### Mixer Tournament
- Dynamic team formation each round
- Individual player tracking
- Sit-out queue management
- Batch generation for matches

### Team Tournament Formats
1. **Round Robin** - Every team plays every other team
2. **Knockout** - Single elimination bracket
3. **Group + Knockout** - Group stage followed by knockout

### Status Flow
```
TBD → Scheduled → Playing Now → Finished
         ↑
    (auto when date+time set)
```

---

## File Size Analysis (Potential Refactoring Candidates)

### Large Files (>30KB)
| File | Size | Notes |
|------|------|-------|
| mixer_tournament_screen.dart | 73KB | Main mixer screen |
| home_screen.dart | 71KB | Main home screen |
| team_tournament_screen.dart | 71KB | Main team tournament |
| team_tournament_setup_screen.dart | 55KB | Setup wizard |
| team_tournament_models.dart | 50KB | All team models |
| mixer_setup_screen.dart | 49KB | Mixer setup |
| tournament_history_screen.dart | 42KB | History screen |
| team_detail_screen.dart | 40KB | Team details |
| live_mixer_screen.dart | 39KB | Live mixer |
| stage_detail_screen.dart | 33KB | Stage details |
| team_match_detail_screen.dart | 32KB | Match details |
| tournament_settings_screen.dart | 32KB | Settings |
| group_detail_screen.dart | 31KB | Group details |
| match_card.dart (mixer) | 30KB | Mixer match card |
| tournament_completion_dialog.dart | 29KB | Completion dialog |
| app_theme.dart | 28KB | Theme definitions |

---

## Next Steps
Individual documentation will be created for each screen/widget covering:
1. **Functionality** - What it does
2. **Styles** - Hardcoded vs softcoded colors/styles
3. **Bugs/Issues** - Known problems
4. **Connections** - Dependencies and relationships
5. **Recommendations** - Suggested improvements

---

*Document created: January 9, 2026*
*Last updated: January 9, 2026*
