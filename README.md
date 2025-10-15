# Padel Manager

A comprehensive Flutter application for managing padel tournaments with automatic scheduling, match tracking, and player rankings.

## Features

- **Tournament Creation**: Set up tournaments with 4-10 players
- **Smart Scheduling**: Automatically generates balanced match schedules where:
  - Every possible team combination plays against each other
  - Players sit out evenly across matches
  - Fair rotation ensures everyone gets equal play time
- **Live Match Tracking**: 
  - Track current match progress
  - Mark winners for each match
  - Skip matches when needed
  - Edit completed matches
- **Player Rankings**: Real-time leaderboard based on match wins
- **Tournament History**: Save and view past tournaments with final standings
- **Persistent State**: Continue tournaments even after closing the app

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
4. Tap "Start Tournament"

### During Tournament

- **Current Match**: Highlighted with yellow border showing "NOW PLAYING"
- **Mark Winner**: Tap "Team 1 Won" or "Team 2 Won" to record the result
- **Skip Match**: Temporarily skip a match if players aren't ready
- **Play Now**: Move any upcoming match to current
- **Edit**: Modify results of completed matches
- **Rankings**: View current player standings

### Ending Tournament

1. Tap "End" button
2. Confirm to save the tournament to history
3. View past results in "View History"

## Architecture

### Models
- **Player**: Stores player name and win count
- **PadelMatch**: Represents a match with teams, status, and winner
- **TournamentState**: Complete tournament state with players and schedule
- **TournamentHistory**: Archived tournament data

### Screens
- **HomeScreen**: Main navigation hub
- **SetupScreen**: Tournament configuration
- **TournamentScreen**: Live match management
- **HistoryScreen**: Past tournament results

### Data Persistence
- Uses `shared_preferences` for local storage
- Automatically saves tournament state
- Preserves history across app restarts

## Technologies Used

- **Flutter**: Cross-platform UI framework
- **Dart**: Programming language
- **shared_preferences**: Local data persistence
- **intl**: Date formatting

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
