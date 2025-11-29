# 🚀 Quick Start Guide

## ✅ **GMAIL AUTHENTICATION IS NOW CONFIGURED!**

Your app now supports:
- ✅ Gmail login/logout
- ✅ User accounts
- ✅ Tournament tracking
- ✅ Anonymous usage (no login required)

**Login button is in the top-left corner of the home screen!**

---

## Running the App

### Option 1: Using an Emulator
1. Start your Android/iOS emulator
2. Run:
```bash
cd s:/Flutter/padel_manager
flutter run
```

### Option 2: Using a Physical Device
1. Connect your device via USB
2. Enable USB debugging
3. Run:
```bash
cd s:/Flutter/padel_manager
flutter run
```

### Option 3: Run on Chrome (Web)
```bash
cd s:/Flutter/padel_manager
flutter run -d chrome
```

## Project Structure

```
padel_manager/
├── lib/
│   ├── main.dart              # App entry point, models, home & setup screens
│   ├── tournament_screen.dart # Live tournament management
│   └── history_screen.dart    # Past tournaments view
├── test/
│   └── widget_test.dart       # Basic app tests
├── pubspec.yaml               # Dependencies
└── README.md                  # Full documentation
```

## Key Features Overview

### 1. Home Screen
- Start New Tournament
- Continue Tournament (appears if tournament is active)
- View History

### 2. Setup Screen
- Choose 4-10 players
- Enter player names
- Generate balanced schedule

### 3. Tournament Screen
- View all scheduled matches
- Current match highlighted in yellow
- Mark winners (Team 1 Won / Team 2 Won)
- Skip matches temporarily
- Play any upcoming match immediately
- Edit completed matches
- View live rankings
- End tournament

### 4. History Screen
- View all past tournaments
- See final rankings with medal icons
- Dates and player counts

## Tips

- **Balanced Scheduling**: The app ensures players sit out evenly
- **Flexible Match Order**: Play matches in any order by tapping "Play Now"
- **Edit Mistakes**: Tap "Edit" on completed matches to change the winner
- **Persistent State**: Your tournament saves automatically - close and reopen anytime
- **Rankings**: Updated in real-time as you mark match winners

## Troubleshooting

### Dependencies not installed
```bash
flutter pub get
```

### App won't run
```bash
flutter doctor
flutter clean
flutter pub get
flutter run
```

### Hot reload not working
- Press `r` in terminal for hot reload
- Press `R` for hot restart
- Or use IDE hot reload button
