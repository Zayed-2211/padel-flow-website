# Services and Models Documentation

This document covers all services and data models in the application.

---

## Models

### 1. Team Tournament Models

**File:** `lib/models/team_tournament_models.dart`  
**Size:** 50KB (1542 lines)

#### Enums
| Enum | Values | Description |
|------|--------|-------------|
| `TeamTournamentType` | roundRobin, knockout, groupKnockout | Tournament format |
| `GamesFormat` | firstTo4, firstTo6, bestOf3, bestOf5, mixed | Scoring format |
| `MatchStatus` | tbd, scheduled, playingNow, finished, cancelled, walkover, pending, inProgress, completed | Match state |
| `RoundStatus` | tbd, scheduled, playingNow, finished | Round state |
| `TournamentStatus` | draft, active, completed, cancelled | Tournament state |

#### Classes
| Class | Description |
|-------|-------------|
| `Team` | Team with players, name, ID |
| `TeamMatch` | Match between two teams with results |
| `MatchResult` | Match result with sets |
| `SetResult` | Individual set score |
| `Round` | Collection of matches |
| `Group` | Collection of rounds (for group stage) |
| `Stage` | Knockout stage with matches |
| `TeamTournamentState` | Complete tournament state |
| `FinalStanding` | Final standings entry |

#### Key Extensions
- `MatchStatusExtension` - `isDone`, `isLocked`, `displayName`
- `RoundStatusExtension` - `displayName`, JSON serialization
- `TournamentStatusExtension` - `isDraft`, `isCompleted`, `isActive`

---

### 2. Mixer Tournament Models

**File:** `lib/models/mixer_tournament_models.dart`  
**Size:** 9KB (270 lines)

#### Enums
| Enum | Values | Description |
|------|--------|-------------|
| `TournamentType` | mixer, team | Tournament type |
| `GameFormat` | bestOf3, bestOf5, firstTo4, firstTo6, mix | Scoring format |

#### Classes
| Class | Description |
|-------|-------------|
| `Player` | Player with wins, losses, hold status |
| `PadelMatch` | Match with teams, status, winner |
| `TournamentState` | Complete mixer tournament state |

#### Key Features
- Player hold system (`isOnHold`, `hiddenGamesPlayed`)
- Serving order tracking
- Queue priority for match ordering
- Online tournament support (`gameCode`, `userRole`, `userRoles`)

---

### 3. Sponsor Model

**File:** `lib/models/sponsor_model.dart`  
**Size:** 3KB

#### Class: `Sponsor`
- `id`, `name`, `logoUrl`, `websiteUrl`
- `isActive`, `displayOrder`
- `createdAt`, `updatedAt`

---

### 4. Unified Tournament

**File:** `lib/models/unified_tournament.dart`  
**Size:** 4KB

#### Purpose
Wrapper for displaying both mixer and team tournaments in history/continue screens.

---

## Services

### Firebase Services

#### 1. FirebaseService
**File:** `lib/services/firebase_service.dart` (3KB)
- Firebase initialization status
- Connection checking

#### 2. MixerFirebaseService
**File:** `lib/services/mixer_firebase_service.dart` (8KB)
- Create/read/update mixer tournaments
- Real-time streaming
- Connection tracking
- Tournament expiry

#### 3. TeamTournamentFirebaseService
**File:** `lib/services/team_tournament_firebase_service.dart` (11KB)
- Create/read/update team tournaments
- Real-time streaming
- Connection tracking
- Tournament expiry

#### 4. DebouncedFirebaseService
**File:** `lib/services/debounced_firebase_service.dart` (9KB)
- Debounced writes to prevent rapid updates
- Sync status tracking
- Write failure handling

#### 5. DebouncedMixerFirebaseService
**File:** `lib/services/debounced_mixer_firebase_service.dart` (9KB)
- Same as above for mixer tournaments

---

### Tournament Generation Services

#### 1. RoundRobinGenerator
**File:** `lib/services/round_robin_generator.dart` (5KB)
- Generate round robin schedule
- Support for single/double matches per pairing

#### 2. KnockoutGenerator
**File:** `lib/services/knockout_generator.dart` (12KB)
- Generate knockout bracket
- BYE handling
- Third-place match generation

#### 3. GroupKnockoutGenerator
**File:** `lib/services/group_knockout_generator.dart` (15KB)
- Generate group stage + knockout
- Group distribution
- Knockout seeding

#### 4. DynamicMixerGenerator
**File:** `lib/services/dynamic_mixer_generator.dart` (7KB)
- Generate mixer tournament schedule
- Player rotation algorithms

#### 5. BalancedBatchGenerator
**File:** `lib/services/balanced_batch_generator.dart` (17KB)
- Balanced schedule generation
- Fairness optimization

---

### Calculation Services

#### 1. StandingsCalculator
**File:** `lib/services/standings_calculator.dart` (10KB)
- Calculate team standings
- Points, wins, losses, goal difference
- Sorting by multiple criteria

#### 2. StatusCalculationService
**File:** `lib/services/status_calculation_service.dart` (6KB)
- Auto-calculate round status from matches
- Auto-calculate group status from rounds

#### 3. ScoreValidationService
**File:** `lib/services/score_validation_service.dart` (10KB)
- Validate match scores
- Check set completion
- Determine match winner

#### 4. TieBreakerService
**File:** `lib/services/tie_breaker_service.dart` (10KB)
- Handle tie-breaking scenarios
- Head-to-head comparison
- Goal difference calculation

---

### Tournament Management Services

#### 1. TournamentCompletionService
**File:** `lib/services/tournament_completion_service.dart` (17KB)
- Check if all matches completed
- Calculate final standings
- Finalize/undo tournament

#### 2. TournamentEditService
**File:** `lib/services/tournament_edit_service.dart` (23KB)
- Edit tournament structure
- Add/remove teams
- Regenerate matches

#### 3. WinnerAdvancementService
**File:** `lib/services/winner_advancement_service.dart` (6KB)
- Advance winners to next knockout stage
- Update bracket

#### 4. GroupKnockoutUpdaterV2
**File:** `lib/services/group_knockout_updater_v2.dart` (10KB)
- Update knockout with group qualifiers
- Calculate qualified teams

---

### Storage Services

#### 1. TeamTournamentStorage
**File:** `lib/services/team_tournament_storage.dart` (8KB)
- Save/load active tournament
- Save/load tournament history
- SharedPreferences integration

#### 2. SessionManagementService
**File:** `lib/services/session_management_service.dart` (8KB)
- Session validation
- Auto-save functionality

---

### Authentication & User Services

#### 1. AuthService
**File:** `lib/services/auth_service.dart` (14KB)
- Firebase Auth integration
- Email/password authentication
- Google Sign-In
- User profile management
- Tournament limits tracking

---

### Utility Services

#### 1. GroupDistributionService
**File:** `lib/services/group_distribution_service.dart` (5KB)
- Calculate optimal group sizes
- Min/max team counts
- Step calculations for UI

#### 2. TeamTournamentValidator
**File:** `lib/services/team_tournament_validator.dart` (9KB)
- Validate tournament configuration
- Check team names
- Validate match settings

#### 3. TeamTournamentCodeGenerator
**File:** `lib/services/team_tournament_code_generator.dart` (3KB)
- Generate unique tournament codes
- Format: XXXX-XXXX (8 characters)

#### 4. MixerSortingEngine
**File:** `lib/services/mixer_sorting_engine.dart` (1KB)
- Sort mixer schedule
- Balance player participation

#### 5. ReportService
**File:** `lib/services/report_service.dart` (4KB)
- Generate tournament reports
- Export functionality

#### 6. SponsorService
**File:** `lib/services/sponsor_service.dart` (2KB)
- Load active sponsors
- Firestore integration

---

## Service Dependencies

```
┌─────────────────────────────────────────────────────────────┐
│                      UI Layer (Screens)                      │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    Firebase Services                         │
│  ┌─────────────────┐  ┌─────────────────┐                   │
│  │ MixerFirebase   │  │ TeamTournament  │                   │
│  │ Service         │  │ FirebaseService │                   │
│  └────────┬────────┘  └────────┬────────┘                   │
│           │                    │                             │
│           ▼                    ▼                             │
│  ┌─────────────────────────────────────────┐                │
│  │      DebouncedFirebaseService           │                │
│  └─────────────────────────────────────────┘                │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Generation Services                        │
│  ┌──────────────┐ ┌──────────────┐ ┌──────────────┐        │
│  │ RoundRobin   │ │ Knockout     │ │ GroupKnockout│        │
│  │ Generator    │ │ Generator    │ │ Generator    │        │
│  └──────────────┘ └──────────────┘ └──────────────┘        │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Calculation Services                       │
│  ┌──────────────┐ ┌──────────────┐ ┌──────────────┐        │
│  │ Standings    │ │ Status       │ │ Score        │        │
│  │ Calculator   │ │ Calculation  │ │ Validation   │        │
│  └──────────────┘ └──────────────┘ └──────────────┘        │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      Data Models                             │
│  ┌──────────────────────┐  ┌──────────────────────┐        │
│  │ team_tournament_     │  │ mixer_tournament_    │        │
│  │ models.dart          │  │ models.dart          │        │
│  └──────────────────────┘  └──────────────────────┘        │
└─────────────────────────────────────────────────────────────┘
```

---

## Style-Related Notes

Services and models are **data/logic layers** and generally don't contain UI styling. However, some areas to note:

### Status Display Names
Defined in model extensions (e.g., `MatchStatus.displayName`). These are used by UI but defined in models.

### Color Mapping
Status colors are defined in `AppTheme` and mapped via:
- `AppTheme.getMatchStatusColor(status)`
- `AppTheme.getRoundStatusColor(status)`

### No Direct AppTheme Usage
Services should NOT import or use `AppTheme`. All styling should be handled at the UI layer.

---

## Recommendations

1. **Keep services pure** - No UI/styling code in services
2. **Use dependency injection** - Consider using `get_it` or `riverpod` for service management
3. **Add unit tests** - Services are ideal for unit testing
4. **Document public APIs** - Add dartdoc comments to public methods
5. **Consider extracting interfaces** - For easier testing and mocking

---

*Document created: January 9, 2026*
