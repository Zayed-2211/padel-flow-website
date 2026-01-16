# Project Structure Map

## Directory: `lib/`

### `models/`
*   `mixer_tournament_models.dart`: JSON classes for Mixer.
*   `team_tournament_models.dart`: JSON classes for Team Tournaments.

### `screens/`
*   `mixer_tournament_screen.dart`: Main Mixer UI.
*   `team_tournament_screen.dart`: Main Team UI.
*   `*_setup_screen.dart`: Creation forms.
*   `live_*.dart`: Read-only views (legacy, now mostly integrated).

### `services/`
*   **Backend**: `firebase_service.dart`, `*_firebase_service.dart`.
*   **Mixer Logic**:
    *   `dynamic_mixer_generator.dart`: Math for combinations.
    *   `mixer/simple_mixer_sorter.dart`: AI sorting logic.
*   **Team Logic**:
    *   `round_robin_generator.dart`
    *   `knockout_generator.dart`
    *   `group_knockout_generator.dart`
    *   `winner_advancement_service.dart`

### `widgets/`
*   Reusable UI components.
*   `mixer/match_card.dart`: The core card for mixer matches.
*   `match_card_widget.dart`: The core card for team matches.

### `config/`
*   `app_theme.dart`: Colors, Fonts, Styles (The Design System source of truth).
