# Padel Manager - Codebase Documentation

**Last Updated:** November 10, 2025  
**Version:** 2.0 (Post Team Tournament Removal)  
**Purpose:** Complete technical documentation for future development and maintenance

---

## Table of Contents
1. [Project Overview](#project-overview)
2. [Architecture](#architecture)
3. [Core Files Documentation](#core-files-documentation)
4. [Services Layer](#services-layer)
5. [UI Components](#ui-components)
6. [Data Models](#data-models)
7. [Firebase Configuration](#firebase-configuration)
8. [Authentication System](#authentication-system)
9. [Tournament System](#tournament-system)
10. [Removed Features](#removed-features)

---

## Project Overview

### Description
Padel Manager is a Flutter-based mobile application for managing Padel (paddle tennis) tournaments. The app supports mixer tournaments with real-time synchronization via Firebase Firestore.

### Key Features
- **Mixer Tournaments**: Create and manage mixer-style tournaments (4-7 players)
- **Online/Offline Modes**: Tournaments can be created offline or synced online with unique 6-digit codes
- **Access Control**: Flexible viewer/editor/both permissions with optional editor passwords
- **Real-time Sync**: Live updates across multiple devices for online tournaments
- **Smart Scheduling**: Automatic set generation and reordering based on play balance
- **Match Management**: Track scores, winners, and player statistics
- **User Authentication**: Email/password authentication with user profiles (name, age, gender)

### Technology Stack
- **Framework**: Flutter 3.x
- **Language**: Dart
- **Backend**: Firebase (Auth, Firestore)
- **State Management**: StatefulWidget (local state)
- **Storage**: SharedPreferences (local persistence)

---

## Architecture

### Application Structure
```
lib/
├── main.dart                          # App entry point, home screen, setup screen
├── app_theme.dart                     # Centralized theme and styling
├── tournament_screen.dart             # Main tournament management UI
├── live_tournament_screen.dart        # Real-time tournament viewer
├── tournament_settings_screen.dart    # Tournament configuration
├── player_stats_screen.dart           # Player statistics display
├── unified_join_tournament_screen.dart # Join tournament by code
├── continue_tournament_screen.dart    # Resume saved tournaments
├── services/
│   ├── firebase_service.dart          # Firebase initialization
│   ├── auth_service.dart              # Authentication logic
│   ├── tournament_firebase_service.dart # Tournament CRUD operations
│   └── tournament_sorting_engine.dart  # Schedule optimization
└── widgets/
    ├── match_filter_dialog.dart       # Match filtering UI
    └── add_set_dialog.dart            # Add new match UI
```

### Data Flow
1. **Local-First**: All tournament data is stored locally in SharedPreferences
2. **Optional Sync**: Online tournaments sync to Firestore in real-time
3. **Listener Pattern**: Firebase listeners update UI automatically when remote changes occur
4. **Conflict Resolution**: Last-write-wins strategy for concurrent edits

---

## Core Files Documentation

### 1. `main.dart`
**Purpose**: Application entry point, home screen, and tournament setup

**Key Components**:
- `PadelManagerApp`: Root widget with MaterialApp configuration
- `HomeScreen`: Main landing page with tournament creation options
- `SetupScreen`: Tournament configuration (players, format, online/offline, access control)
- `_LoginDialog`: Modern authentication UI with email/password/profile fields

**Key Functions**:
- `main()`: Initializes Firebase and launches app
- `_startTournament()`: Creates tournament (local + optional Firebase)
- `_generateTournament()`: Generates initial match schedule based on player count

**Data Models Defined**:
- `Player`: Player name, wins, losses
- `PadelMatch`: Match details (teams, status, winner, games count)
- `TournamentState`: Complete tournament state (players, schedule, settings)
- `GameFormat`: Enum for match formats (bestOf3, bestOf5, firstTo4, firstTo6, mix)

**Access Control Implementation**:
```dart
// Three access modes for online tournaments:
String accessMode = 'viewer'; // 'viewer', 'editor', or 'both'
TextEditingController _editorPasswordController; // Password for editors when mode is 'both'

// Stored in Firebase as:
{
  'allowViewers': bool,
  'allowEditors': bool,
  'editorPassword': String? // Only if mode is 'both'
}
```

**Authentication UI**:
- Modern gradient design with circular avatar icon
- Form fields: Email, Password, Name (signup), Age (signup), Gender (signup)
- Password visibility toggle
- Gender dropdown with Male/Female options
- Responsive validation and error handling

---

### 2. `app_theme.dart`
**Purpose**: Centralized theme constants and styling

**Color Palette**:
```dart
primaryTeal: #00BFA5
primaryTealDark: #00897B
backgroundDark: #1A1A1A
surfaceDark: #2A2A2A
cardDark: #333333
textLight: #FFFFFF
textSecondary: #B0B0B0
successGreen: #4CAF50
errorRed: #F44336
warningAmber: #FFC107
infoBlue: #2196F3
```

**Typography**:
- `heroText`: 28px bold (titles)
- `titleText`: 20px bold (section headers)
- `bodyText`: 16px normal (body content)
- `smallText`: 14px normal (captions)
- `labelText`: 12px uppercase (labels)

**Spacing System**:
- XSmall: 4px
- Small: 8px
- Medium: 16px
- Large: 24px
- XLarge: 32px

**Button Styles**:
- `primaryButton()`: Teal gradient with elevation
- `secondaryButton()`: Outlined style
- `dangerButton()`: Red for destructive actions

---

### 3. `tournament_screen.dart`
**Purpose**: Main tournament management interface

**Key Features**:
- Match list with status indicators (upcoming, current, done, skipped)
- Real-time Firebase synchronization
- Match editing (scores, winners, games count)
- Set management (add, skip, play now, complete)
- Player statistics
- Tournament settings access
- Share dialog with access settings display

**State Management**:
```dart
TournamentState? state; // Current tournament
bool isSyncing; // Firebase sync status
StreamSubscription? _firebaseListener; // Real-time updates
```

**Firebase Integration**:
- `_setupFirebaseListener()`: Subscribes to tournament changes
- `_syncToFirebase()`: Pushes local changes to cloud
- `_manualSync()`: Bidirectional sync (push + pull)

**Share Dialog** (`_ShareTournamentDialog`):
- Displays 6-digit game code
- Shows access mode (Viewers Only / Editors Only / Both)
- Displays editor password with visibility toggle (eye icon)
- Copy code button

**Match Actions**:
- Complete Set: Mark match as done, record winner
- Skip Set: Mark as skipped, move to next
- Play Now: Reorder to make current
- Edit: Modify teams, scores, games count

---

### 4. `live_tournament_screen.dart`
**Purpose**: Real-time viewer for online tournaments

**Key Features**:
- Join by 6-digit code
- Real-time updates via Firebase listener
- Read-only view of tournament progress
- Player statistics
- Match schedule with live status

**Access Control**:
- Viewers: Can only view, no edit buttons
- Editors: Can view and edit (if they have password)
- Admin: Full control (creator)

---

### 5. `tournament_settings_screen.dart`
**Purpose**: Tournament configuration and information

**Settings**:
- **Auto-sort Schedule**: Toggle automatic reordering
- **Game Format**: Select match format (Best of 3/5, First to 4/6, Mix)
- **Tournament Info**: Players, sets, completion status
- **Online Status**: Display game code and access mode

**Guest Access Display**:
- Shows "Check share dialog for details" (access settings stored in Firebase, not local state)

---

### 6. `player_stats_screen.dart`
**Purpose**: Display player performance statistics

**Statistics Tracked**:
- Total matches played
- Wins / Losses
- Win percentage
- Current streak
- Best partner (most wins with)
- Toughest opponent (most losses against)

---

### 7. `unified_join_tournament_screen.dart`
**Purpose**: Join online tournaments by code

**Flow**:
1. User enters 6-digit code
2. App checks Firebase for tournament existence
3. Validates access permissions
4. Navigates to `LiveTournamentScreen`

**Validation**:
- Code must be exactly 6 characters
- Tournament must exist in Firebase
- User must have appropriate permissions

---

### 8. `continue_tournament_screen.dart`
**Purpose**: Resume saved tournaments from history

**Features**:
- List of past tournaments
- Restore tournament state
- Delete from history

---

## Services Layer

### 1. `firebase_service.dart`
**Purpose**: Firebase initialization and configuration

**Key Methods**:
```dart
Future<void> initialize() // Initialize Firebase app
bool get isInitialized // Check if Firebase is ready
FirebaseFirestore get firestore // Get Firestore instance
String? get currentUserId // Get authenticated user ID
```

**Initialization**:
- Called in `main()` before app starts
- 10-second timeout for initialization
- App continues in offline mode if Firebase fails

---

### 2. `auth_service.dart`
**Purpose**: User authentication and profile management

**Authentication Methods**:
```dart
Future<UserCredential?> signUpWithEmail(
  String email,
  String password,
  String displayName, {
  int? age,
  String? gender,
})

Future<UserCredential?> signInWithEmail(
  String email,
  String password,
)

Future<void> signOut()
```

**User Profile**:
Stored in Firestore `users/{uid}`:
```json
{
  "email": "user@example.com",
  "displayName": "John Doe",
  "age": 25,
  "gender": "Male",
  "createdAt": Timestamp,
  "lastSignIn": Timestamp,
  "tournaments": []
}
```

**Profile Fields**:
- `email`: User's email address
- `displayName`: Full name
- `age`: Age (optional, integer)
- `gender`: "Male" or "Female" (optional)
- `photoURL`: Profile picture URL (future feature)
- `tournaments`: Array of tournament IDs user has joined

**Getters**:
```dart
User? get currentUser
String? get currentUserEmail
String? get currentUserName
bool get isSignedIn
Stream<User?> get authStateChanges
```

**User Document Management**:
- `_createOrUpdateUserDocument()`: Creates user profile on signup, updates on signin
- `addTournamentToUser()`: Links tournament to user profile
- `getUserTournaments()`: Retrieves user's tournament history
- `removeTournamentFromUser()`: Unlinks tournament from profile

---

### 3. `tournament_firebase_service.dart`
**Purpose**: Tournament CRUD operations in Firestore

**Key Methods**:
```dart
Future<String> generateUniqueGameCode() // Generate 6-char code
Future<String> createTournament({
  required TournamentState tournamentData,
  required bool allowViewers,
  required bool allowEditors,
  String? editorPassword,
})
Future<void> updateTournament({
  required String gameCode,
  required TournamentState tournamentData,
})
Future<Map<String, dynamic>?> getTournament(String gameCode)
Stream<DocumentSnapshot> listenToTournament(String gameCode)
```

**Tournament Document Structure**:
```json
{
  "creatorId": "user_uid",
  "allowViewers": true,
  "allowEditors": false,
  "editorPassword": null,
  "createdAt": Timestamp,
  "status": "in-progress",
  "tournamentData": {
    "players": [...],
    "schedule": [...],
    "currentSetIndex": 0,
    "gameFormat": 4,
    "autoSort": true
  }
}
```

**Code Generation**:
- 6 uppercase alphanumeric characters (A-Z, 0-9)
- Uniqueness check with retry logic (max 10 attempts)
- Example codes: "A3B7C9", "XYZ123"

**Access Control Storage**:
- `allowViewers`: Boolean, if true viewers can join
- `allowEditors`: Boolean, if true editors can join
- `editorPassword`: String (plain text), required if both viewers and editors allowed

---

### 4. `tournament_sorting_engine.dart`
**Purpose**: Intelligent match scheduling and reordering

**Algorithm**:
1. **Play Balance**: Prioritize players with fewer matches
2. **Rest Period**: Avoid back-to-back matches for same player
3. **Team Variety**: Prevent same team pairings in consecutive sets
4. **Sit-out Rotation**: Fair rotation for 5-6 player tournaments

**Key Function**:
```dart
List<PadelMatch> sortSchedule(
  List<PadelMatch> schedule,
  int currentSetIndex,
)
```

**Scoring System**:
Each match gets a priority score based on:
- Players' total play counts (lower = higher priority)
- Recent play (penalize if played in last 2 sets)
- Team repetition (penalize if same pairing recently)

---

## UI Components

### 1. `widgets/match_filter_dialog.dart`
**Purpose**: Filter matches by players

**Features**:
- Multi-select player chips
- Filter by Team 1, Team 2, or Sitting Out
- Real-time filter application

---

### 2. `widgets/add_set_dialog.dart`
**Purpose**: Add custom matches to tournament

**Features**:
- Player selection for Team 1 and Team 2
- Sit-out player selection (for 5-6 player tournaments)
- Validation (no duplicate players, correct team sizes)

---

## Data Models

### Player Model
```dart
class Player {
  String name;
  int wins;
  int losses;
  
  Player({
    required this.name,
    this.wins = 0,
    this.losses = 0,
  });
  
  Map<String, dynamic> toJson();
  factory Player.fromJson(Map<String, dynamic> json);
}
```

### PadelMatch Model
```dart
class PadelMatch {
  List<String> team1;           // 2 player names
  List<String> team2;           // 2 player names
  String? sittingOut;           // Comma-separated names (5-6 players)
  String status;                // 'upcoming', 'current', 'done', 'skipped'
  int? winner;                  // 1 or 2
  int gamesCount;               // 2-13 games
  List<String>? servingOrder;   // Serving rotation
  bool isEditing;               // UI state
  int originalIndex;            // Original position
  String? setName;              // Display name
  
  Map<String, dynamic> toJson();
  factory PadelMatch.fromJson(Map<String, dynamic> json);
}
```

### TournamentState Model
```dart
class TournamentState {
  List<Player> players;
  List<PadelMatch> schedule;
  int currentSetIndex;
  bool isTournamentActive;
  bool isFinished;
  int? id;
  List<String> servingHistoryOrder;
  String? gameCode;              // Firebase code (null for offline)
  bool? allowEditsByJoiners;     // DEPRECATED - use Firebase access settings
  String? userRole;              // 'Admin', 'Editor', 'Viewer'
  String? creatorEmail;
  String? creatorName;
  List<Map<String, String>> guests;
  int currentRotationGroup;      // For 6-player rotation
  bool autoSort;
  GameFormat gameFormat;
  
  Map<String, dynamic> toJson();
  factory TournamentState.fromJson(Map<String, dynamic> json);
}
```

**Note**: `allowEditsByJoiners` field is deprecated. Access control is now managed in Firebase with `allowViewers`, `allowEditors`, and `editorPassword` fields.

### GameFormat Enum
```dart
enum GameFormat {
  bestOf3,   // First to win 2 games
  bestOf5,   // First to win 3 games
  firstTo4,  // First to win 4 games
  firstTo6,  // First to win 6 games
  mix,       // Flexible (2-13 games)
}
```

---

## Firebase Configuration

### Current Firestore Security Rules
```javascript
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {

    // User profile data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }

    // Mixer Tournament collection
    match /tournaments/{gameCode} {
      // Allow a read if the user is authenticated. This is needed to check
      // for unique game codes before creation.
      allow read: if request.auth != null;

      // Allow creation if the user is authenticated.
      allow create: if request.auth != null;

      // Allow updates if the user is the creator (admin) or if editors are allowed.
      allow update: if request.auth.uid == resource.data.creatorId || 
                     (resource.data.allowEditors == true && request.auth != null);
      
      // Only the creator can delete.
      allow delete: if request.auth.uid == resource.data.creatorId;
    }
  }
}
```

### Rule Explanation

**User Collection (`/users/{userId}`)**:
- Users can only read/write their own profile
- Prevents unauthorized access to other users' data
- Required for sign-up and profile management

**Tournament Collection (`/tournaments/{gameCode}`)**:
- **Read**: Any authenticated user (needed for code uniqueness check and joining)
- **Create**: Any authenticated user can create tournaments
- **Update**: Creator (admin) OR any authenticated user if `allowEditors` is true
- **Delete**: Only creator can delete

**Access Control Logic**:
1. **Viewers Only** (`allowViewers: true, allowEditors: false`):
   - Users can read but not update
   - Only creator can update

2. **Editors Only** (`allowViewers: false, allowEditors: true`):
   - Users can read and update
   - Password check happens client-side before write

3. **Both** (`allowViewers: true, allowEditors: true`):
   - All users can read
   - Editors can update (password validated client-side)
   - Viewers cannot update

**Security Notes**:
- Password is stored in plain text in Firebase (consider hashing in future)
- Client-side password validation before write operations
- Creator always has full access regardless of settings

---

## Authentication System

### Sign Up Flow
1. User opens login dialog
2. Toggles to "Sign Up" mode
3. Fills in: Name, Age, Gender, Email, Password
4. App calls `AuthService.signUpWithEmail()`
5. Firebase creates user account
6. User profile created in Firestore `/users/{uid}`
7. Display name updated in Firebase Auth
8. User automatically signed in
9. Dialog closes, welcome message shown

### Sign In Flow
1. User opens login dialog
2. Enters Email and Password
3. App calls `AuthService.signInWithEmail()`
4. Firebase authenticates user
5. User document updated with `lastSignIn` timestamp
6. Dialog closes, welcome message shown

### Sign Out Flow
1. User clicks sign out in profile menu
2. App calls `AuthService.signOut()`
3. Firebase signs out user
4. UI updates via `StreamBuilder` listening to `authStateChanges`
5. User avatar replaced with login button

### UI Components
- **Login Button**: Shown when signed out (top-left)
- **User Avatar**: Circular gradient button with user initial (top-left when signed in)
- **Profile Menu**: Dropdown with user info and sign out option
- **Login Dialog**: Modern full-screen dialog with gradient background

---

## Tournament System

### Tournament Creation Flow
1. User clicks "New Mixer Tournament" on home screen
2. `SetupScreen` opens
3. User configures:
   - Number of players (4-7)
   - Player names
   - Game format
   - Auto-sort setting
   - Online/Offline mode
   - Access control (if online)
4. User clicks "Start Tournament"
5. `_startTournament()` executes:
   - Generates match schedule
   - Saves locally to SharedPreferences
   - If online: Creates in Firebase with unique code
   - Navigates to `TournamentScreen`

### Match Schedule Generation
**Algorithm** (in `_generateTournament()`):
1. Create all possible team combinations
2. Shuffle for randomness
3. Assign set names ("Set 1", "Set 2", etc.)
4. Set first match as "current"
5. Apply initial sorting if auto-sort enabled

**Player Counts**:
- **4 players**: 3 matches (each player plays once with each other player)
- **5 players**: 10 matches (1 sits out each round)
- **6 players**: 15 matches (2 sit out each round)
- **7 players**: 21 matches (3 sit out each round)

### Online Tournament Sync
**Real-time Synchronization**:
1. Tournament creator starts Firebase listener
2. Any change to local state triggers `_syncToFirebase()`
3. Firebase updates document
4. All connected clients receive update via listener
5. UI updates automatically

**Conflict Resolution**:
- Last-write-wins strategy
- No merge logic (simpler, acceptable for this use case)
- Manual sync button for recovery

### Access Control Implementation
**Setup** (in `SetupScreen`):
```dart
// User selects access mode
String accessMode = 'viewer'; // or 'editor' or 'both'
TextEditingController _editorPasswordController;

// On tournament creation
bool allowViewers = accessMode == 'viewer' || accessMode == 'both';
bool allowEditors = accessMode == 'editor' || accessMode == 'both';
String? editorPassword = (accessMode == 'both') 
    ? _editorPasswordController.text 
    : null;

// Stored in Firebase
await tournamentService.createTournament(
  tournamentData: state,
  allowViewers: allowViewers,
  allowEditors: allowEditors,
  editorPassword: editorPassword,
);
```

**Joining** (in `unified_join_tournament_screen.dart`):
```dart
// Fetch tournament
final doc = await FirebaseFirestore.instance
    .collection('tournaments')
    .doc(code)
    .get();

final allowViewers = doc.data()!['allowViewers'] as bool;
final allowEditors = doc.data()!['allowEditors'] as bool;
final editorPassword = doc.data()!['editorPassword'] as String?;

// Determine user role
String role = 'Viewer'; // Default
if (allowEditors && userEnteredPassword == editorPassword) {
  role = 'Editor';
}

// Navigate with role
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => LiveTournamentScreen(
      gameCode: code,
      userRole: role,
    ),
  ),
);
```

**UI Restrictions**:
- Viewers: No edit buttons, read-only
- Editors: Full edit access
- Admin (creator): Full access + delete

---

## Removed Features

### Team Tournaments (Removed November 2025)
**Reason**: Simplification and focus on mixer tournaments

**Files Deleted**:
- `lib/models/team_tournament_models.dart`
- `lib/services/team_tournament_utils.dart`
- `lib/team_tournament_*.dart` (13 files total)

**Code Cleaned**:
- Removed `TournamentType` enum from `main.dart`
- Removed team tournament button from home screen
- Removed team tournament routing in join screen
- Removed team tournament imports

**Database Impact**:
- Old team tournaments in Firestore remain but are inaccessible
- Consider cleanup script if needed in future

### QR Code Sharing (Removed November 2025)
**Reason**: 6-digit codes are simpler and more user-friendly

**Changes**:
- Removed QR code generation
- Removed QR code scanning
- Removed QR code icons from UI
- Kept 6-digit code input in join screen

---

## Development Guidelines

### Code Style
- Use `AppTheme` constants for all colors and spacing
- Follow Flutter naming conventions (camelCase for variables, PascalCase for classes)
- Add comments for complex logic
- Use `const` constructors where possible for performance

### State Management
- Use `StatefulWidget` for local state
- Use `StreamBuilder` for Firebase real-time data
- Use `FutureBuilder` for async operations
- Avoid global state (keep state localized)

### Error Handling
- Wrap Firebase operations in try-catch
- Show user-friendly error messages via SnackBar
- Log errors to console for debugging
- Don't rethrow errors that would crash the app

### Testing Checklist
- [ ] Test offline tournament creation
- [ ] Test online tournament creation with all access modes
- [ ] Test joining tournament as viewer
- [ ] Test joining tournament as editor (with password)
- [ ] Test real-time sync across multiple devices
- [ ] Test sign up with all profile fields
- [ ] Test sign in and sign out
- [ ] Test match completion and statistics
- [ ] Test auto-sort toggle
- [ ] Test game format changes

### Future Enhancements
1. **User Profile Page**: View/edit profile, change password
2. **Tournament History**: Browse past tournaments
3. **Statistics Dashboard**: Global player stats, leaderboards
4. **Push Notifications**: Match updates, tournament invites
5. **Social Features**: Friend system, chat
6. **Advanced Scheduling**: Custom match rules, seeding
7. **Export/Import**: Tournament data backup
8. **Multi-language Support**: Internationalization
9. **Dark/Light Theme Toggle**: User preference
10. **Password Hashing**: Secure editor passwords in Firebase

---

## Troubleshooting

### Common Issues

**1. Firebase Permission Denied**
- **Cause**: Security rules not updated
- **Solution**: Apply rules from this document to Firebase Console

**2. Tournament Not Syncing**
- **Cause**: No internet connection or Firebase not initialized
- **Solution**: Check connection, use manual sync button

**3. Login Dialog Crash**
- **Cause**: TextEditingController used after disposal
- **Solution**: Already fixed with StatefulWidget pattern

**4. Duplicate Tournament Codes**
- **Cause**: Race condition in code generation
- **Solution**: Already fixed with retry logic and uniqueness check

**5. User Profile Not Created**
- **Cause**: Firestore rules blocking write
- **Solution**: Ensure `/users/{userId}` rule allows write for authenticated user

---

## Conclusion

This documentation provides a complete overview of the Padel Manager codebase as of November 2025. All team tournament features have been removed, and the app now focuses exclusively on mixer tournaments with a modern authentication system and flexible access control.

For questions or contributions, refer to this document as the single source of truth for the application's architecture and implementation details.

**Key Takeaways**:
- Mixer tournaments only (team tournaments removed)
- Email/password authentication with user profiles
- Flexible access control (viewer/editor/both with optional password)
- Real-time Firebase synchronization
- Local-first architecture with optional cloud sync
- Modern, gradient-based UI design
- Smart scheduling algorithm for optimal match distribution

---

**Document Version**: 1.0  
**Author**: AI Assistant  
**Date**: November 10, 2025
