# Navigation Flow

## 1. App Entry
*   **Splash Screen**: Checks auth state.
*   **Auth Screen**: Login/Register (Firebase Auth).
*   **Home Screen (`HomeScreen`)**:
    *   Dashboard with "Create Tournament", "Join Tournament", "History".
    *   Bottom Navigation: Home, Profile, Pro.

## 2. Creation Flows

### Mixer Path
1.  Home -> **Create Tournament**
2.  Select **Mixer**.
3.  **Mixer Setup (`MixerSetupScreen`)**:
    *   Add 4-7 Players.
    *   Settings (Format, Online/Offline).
    *   "Start" -> Generates State.
4.  **Mixer Screen (`MixerTournamentScreen`)**: The live tournament view.

### Team Path
1.  Home -> **Create Tournament**
2.  Select **Team Tournament**.
3.  **Team Setup (`TeamTournamentSetupScreen`)**:
    *   Select Format (RR, KO, Group).
    *   Add Teams.
    *   "Start" -> Generates State (Draft Mode).
4.  **Team Screen (`TeamTournamentScreen`)**:
    *   If Draft: Shows "Start Tournament" bar.
    *   If Active: Shows Tabs (Rounds, Standings...).
5.  **Match Detail (`TeamMatchDetailScreen`)**:
    *   Tap any match in Rounds/Brackets -> enter scores.

## 3. Join Flow
1.  Home -> **Join Tournament**
2.  Input **Game Code** (6 characters).
3.  Checks Firebase.
4.  Navigates to `MixerTournamentScreen` or `TeamTournamentScreen` (Read-only or Editor based on password).

## 4. History Flow
1.  Home -> **History**
2.  Lists local (SharedPreferences) and online (Firebase user profile) tournaments.
3.  Tap -> Resumes the tournament screen.

## 5. Web Routes Recommendation
Map these screens to URLs for the web app:

*   `/` -> Dashboard (Home)
*   `/login` -> Auth
*   `/create/mixer` -> Mixer Setup
*   `/create/team` -> Team Setup
*   `/play/mixer/:gameCode` -> Mixer Live
*   `/play/team/:gameCode` -> Team Live
*   `/play/team/:gameCode/match/:matchId` -> Match Detail (Deep linking!)
