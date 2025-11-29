# Padel Manager

A comprehensive Flutter application for managing padel tournaments with automatic scheduling, match tracking, real-time cloud sync, and detailed player statistics.

## Features

### Tournament Management
- **Tournament Creation**: Set up tournaments with 4-10 players
- **Online & Offline Modes**: 
  - Create online tournaments with shareable game codes
  - Control guest permissions (Editor/Viewer access)
  - Real-time cloud synchronization via Firebase
  - Offline tournaments for local-only play
- **Smart Scheduling**: Automatically generates balanced match schedules where:
  - Every possible team combination plays against each other
  - Players sit out evenly across matches
  - Fair rotation ensures everyone gets equal play time
  - Auto-sort feature maintains optimal balance during tournament

### Live Match Tracking
- **Current Match Indicator**: Visual highlight with glowing effect when new set becomes current
- **Match Actions**:
  - Mark winners for each match
  - Skip matches when needed
  - Play Now - jump to any match
  - Edit completed matches
- **Game Format Options**: Best of 3, Best of 5, First to 4, First to 6, or Mix

### Player Statistics
- **Comprehensive Rankings**: 
  - Wins (green) | Losses (red) | Serves (cyan)
  - Real-time leaderboard updates
  - Detailed player stats screen with:
    - Win/loss records
    - Head-to-head statistics
    - Match history
    - Serving counts
- **Tournament History**: Save and view past tournaments with final standings

### Cloud Sync & Collaboration
- **Interactive Sync Icon**: 
  - ✅ Green cloud with check: Successfully synced
  - 🔄 Cyan cloud syncing: Currently syncing
  - ❌ Red cloud with X: Sync error (tap to retry)
- **Multi-User Support**:
  - Admin: Full control (tournament creator)
  - Editor: Can make changes (if enabled)
  - Viewer: Read-only access
- **Real-Time Updates**: Changes sync automatically across all devices

### Persistent State
- Continue tournaments even after closing the app
- Local storage with cloud backup for online tournaments

## Getting Started

### Prerequisites

- Flutter SDK (3.7.2 or higher)
- Dart SDK
- Android Studio / VS Code with Flutter extensions
- An emulator or physical device

### Installation

1. Clone or navigate to the project directory:
```bash
cd s:/Flutter/padel_manager
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

## How to Use

### Creating a Tournament

1. Launch the app and tap "Start New Tournament"
2. Select the number of players (4-10)
3. Enter player names
4. Configure tournament settings:
   - **Auto-sort**: Automatically reorder sets for optimal balance
   - **Game Format**: Choose match format (Best of 3, Best of 5, etc.)
   - **Create as online tournament**: Enable cloud sync and sharing
   - **Allow guests to edit**: Grant editor permissions to joiners (only for online tournaments)
5. Tap "Start Tournament"

### During Tournament

- **Current Match**: Highlighted with cyan border and glowing effect when it becomes current
- **Mark Winner**: Tap "Team 1 Won" or "Team 2 Won" to record the result
- **Skip Match**: Temporarily skip a match if players aren't ready
- **Play Now**: Move any upcoming match to current (triggers visual effect)
- **Edit**: Modify results of completed matches
- **Rankings**: View player standings with Wins | Losses | Serves
- **Cloud Sync**: Monitor sync status via the cloud icon in the app bar
  - Green = Synced successfully
  - Cyan = Currently syncing
  - Red = Error (tap to retry)

### Joining an Online Tournament

1. From home screen, tap "Join Tournament"
2. Enter the game code shared by the tournament creator
3. Access level depends on permissions:
   - **Editor**: Can make changes to the tournament
   - **Viewer**: Can only view the tournament

### Tournament Settings

Access via the settings icon in the tournament screen:
- Toggle auto-sort on/off
- Change game format
- View tournament info (players, sets, online status, guest access)
- See explanations for auto-sort and game format features

### Ending Tournament

1. Tap "End" button
2. Confirm to save the tournament to history
3. View past results in "View History"

## Architecture

### Models
- **Player**: Stores player name, wins, and losses
- **PadelMatch**: Represents a match with teams, status, winner, and serving order
- **TournamentState**: Complete tournament state with:
  - Players and schedule
  - Game code and permissions
  - Auto-sort and game format settings
  - Current set tracking
- **TournamentHistory**: Archived tournament data
- **GameFormat**: Enum for match formats (Best of 3, Best of 5, First to 4, First to 6, Mix)

### Screens
- **HomeScreen**: Main navigation hub
- **SetupScreen**: Tournament configuration with online/offline options
- **TournamentScreen**: Live match management with cloud sync
- **LiveTournamentScreen**: Real-time view for joiners
- **HistoryScreen**: Past tournament results
- **PlayerStatsScreen**: Detailed player statistics
- **TournamentSettingsScreen**: Tournament configuration and info

### Services
- **FirebaseService**: Firebase initialization and management
- **TournamentFirebaseService**: Cloud tournament operations
- **TournamentSortingEngine**: Advanced scheduling algorithm

### Data Persistence
- **Local**: `shared_preferences` for offline storage
- **Cloud**: Firebase Firestore for online tournaments
- **Sync**: Automatic synchronization with error handling
- Preserves history across app restarts

## Technologies Used

- **Flutter**: Cross-platform UI framework
- **Dart**: Programming language
- **Firebase**: Cloud backend (Firestore, Authentication)
- **shared_preferences**: Local data persistence
- **intl**: Date formatting
- **cloud_firestore**: Real-time database
- **firebase_core**: Firebase initialization

## Color Scheme

- Primary (Teal): `#14B8A6`
- Background Dark: `#111827`
- Card Background: `#1F2937`
- Secondary Gray: `#374151`
- Success Green: `#059669`
- Warning Amber: `#FFA500`
- Error Red: `#EF4444`

## License

This project is licensed under the MIT License.
