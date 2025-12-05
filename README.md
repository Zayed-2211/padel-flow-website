# Padel Manager v2

A Flutter app for managing Padel tournaments - both Mixer (rotating players) and Team (fixed teams) formats.

## Features

### 🎾 Mixer Tournament
- Players rotate between teams each set
- Smart scheduling algorithm for fair player rotation
- Serving order tracking
- Support for 4-8 players
- Offline and online modes

### ⚔️ Team Tournament
- Fixed team competitions
- Round Robin format
- Knockout brackets
- Group + Knockout hybrid
- Live score sharing

### 🌐 Online Features
- Share tournament via game code
- Real-time sync across devices
- Viewer/Editor permissions
- Pro subscription for online tournaments

---

## Project Structure

```
lib/
├── main.dart                    # App entry point
├── app_theme.dart               # Design system & theme constants
│
├── config/
│   └── revenue_cat_config.dart  # Subscription configuration
│
├── models/
│   ├── mixer_tournament_models.dart  # Mixer tournament data models
│   ├── team_tournament_models.dart   # Team tournament data models
│   └── unified_tournament.dart       # Unified tournament wrapper
│
├── providers/
│   └── pro_provider.dart        # Pro subscription state management
│
├── screens/
│   │
│   │── # MIXER SCREENS
│   ├── mixer_tournament_screen.dart   # Main mixer game screen
│   ├── mixer_setup_screen.dart        # Mixer setup/configuration
│   ├── live_mixer_screen.dart         # Live online mixer view
│   ├── mixer_player_stats_screen.dart # Player statistics
│   ├── mixer_settings_screen.dart     # Mixer game settings
│   ├── join_mixer_screen.dart         # Join online mixer
│   │
│   │── # TEAM SCREENS
│   ├── team_tournament_screen.dart      # Main team tournament
│   ├── team_tournament_setup_screen.dart # Team setup wizard
│   ├── live_team_tournament_screen.dart # Live online view
│   ├── team_tournament_join_screen.dart # Join online team game
│   ├── tournament_settings_screen.dart  # Tournament settings
│   ├── team_detail_screen.dart         # Team roster view
│   ├── team_match_detail_screen.dart   # Match score entry
│   ├── stage_detail_screen.dart        # Tournament stage details
│   ├── round_detail_screen.dart        # Round details
│   ├── group_detail_screen.dart        # Group standings
│   │
│   │── # SHARED SCREENS
│   ├── home_screen.dart           # App home/dashboard
│   ├── settings_screen.dart       # App settings
│   ├── pro_offer_screen.dart      # Pro subscription paywall
│   ├── tournament_history_screen.dart  # Tournament history
│   └── join_tournament_screen.dart     # Universal join screen
│
├── services/
│   │
│   │── # MIXER SERVICES
│   ├── mixer_firebase_service.dart    # Mixer cloud sync
│   ├── mixer_sorting_engine.dart      # Smart schedule optimizer
│   ├── mixer_match_generator.dart     # Match generation algorithm
│   │
│   │── # TEAM SERVICES
│   ├── team_tournament_firebase_service.dart  # Team cloud sync
│   ├── team_tournament_storage.dart   # Local storage
│   ├── team_tournament_validator.dart # Validation logic
│   ├── team_tournament_code_generator.dart # Game code generation
│   ├── knockout_generator.dart        # Knockout bracket generator
│   ├── round_robin_generator.dart     # Round robin scheduler
│   ├── group_knockout_generator.dart  # Group+KO hybrid
│   ├── standings_calculator.dart      # Standings computation
│   ├── tie_breaker_service.dart       # Tie-breaking logic
│   ├── score_validation_service.dart  # Score validation
│   ├── winner_advancement_service.dart # Bracket advancement
│   │
│   │── # SHARED SERVICES
│   ├── firebase_service.dart          # Core Firebase wrapper
│   ├── debounced_firebase_service.dart # Throttled sync
│   └── auth_service.dart              # Authentication
│
└── widgets/
    │
    │── # MIXER WIDGETS
    ├── mixer/
    │   ├── match_card.dart           # Set/match card display
    │   ├── rankings_dialog.dart      # Player rankings popup
    │   ├── share_dialog.dart         # Share game code dialog
    │   ├── add_set_dialog.dart       # Add new set dialog
    │   └── match_filter_dialog.dart  # Filter sets dialog
    │
    │── # TEAM WIDGETS
    ├── team/
    │   ├── matches_tab.dart          # Matches list tab
    │   ├── standings_tab.dart        # Standings tab
    │   ├── teams_tab.dart            # Teams list tab
    │   └── rounds_tab.dart           # Rounds navigation tab
    │
    │── # HISTORY WIDGETS
    ├── history/
    │   ├── tournament_history_card.dart  # History item card
    │   └── delete_filter_dialog.dart     # Bulk delete dialog
    │
    │── # TEAM DETAIL WIDGETS
    ├── match_card_widget.dart        # Team match card
    ├── match_edit_dialog.dart        # Edit match dialog
    ├── match_results_dialog.dart     # Match results entry
    ├── stage_card_widget.dart        # Stage display card
    ├── stage_edit_dialog.dart        # Edit stage dialog
    ├── round_card_widget.dart        # Round display card
    ├── round_edit_dialog.dart        # Edit round dialog
    ├── group_card_widget.dart        # Group display card
    ├── group_edit_dialog.dart        # Edit group dialog
    │
    │── # SHARED WIDGETS
    ├── tournament_completion_dialog.dart # End tournament dialog
    ├── empty_state.dart              # Empty state placeholder
    └── loading_dialog.dart           # Loading indicator
```

---

## Naming Conventions

### Files
- **Screens**: `<feature>_screen.dart`
- **Widgets**: `<component>_widget.dart` or `<component>_dialog.dart`
- **Services**: `<feature>_service.dart`
- **Models**: `<feature>_models.dart`

### Classes
- **Screens**: `<Feature>Screen` extends `StatefulWidget`
- **Services**: `<Feature>Service` (static methods or instances)
- **Models**: `<ModelName>` with `fromJson`/`toJson`

### Mixer vs Team Prefix
- Mixer-specific files use `mixer_` prefix
- Team-specific files use `team_` or `team_tournament_` prefix
- Shared components have no prefix

---

## Design System

All styles are centralized in `app_theme.dart`:

- **Colors**: `AppTheme.primaryTeal`, `AppTheme.successGreen`, etc.
- **Spacing**: `AppTheme.spacingSmall`, `AppTheme.spacingMedium`, etc.
- **Typography**: `AppTheme.titleText`, `AppTheme.bodyText`, etc.
- **Theme-aware**: `AppTheme.getTextPrimary(context)`, `AppTheme.getCard(context)`

> **Rule**: Never use hardcoded `Colors.xxx` or hex `Color(0xFF...)` - always use `AppTheme` constants.

---

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run in debug mode
flutter run

# Build release APK
flutter build apk --release
```

---

## License

Proprietary - All rights reserved.
