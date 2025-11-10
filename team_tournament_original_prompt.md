Complete Team Tournament System Implementation Guide

This is a comprehensive guide for adding the implementaion of a full-featured Padel team tournament management system. The system supports three tournament types with flexible configuration options.

Keep the ui consistent, make sure everything fits dynamically to never break or overflow on any screen size.

You will add a button in the home page for the team tournament, and inside that you will do the following things.

---

# PHASE 0: Tournament Creation \& Configuration

## Creation Screen UI/UX Design

### Page Structure

```
┌─────────────────────────────────────────────────────────┐
│         CREATE NEW TOURNAMENT                            │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  [Basic Information Section]                            │
│  [Tournament Format Section]                            │
│  [Match Configuration Section]                          │
│  [Teams & Players Section]                              │
│  [Action Buttons]                                       │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

### Form Fields Specification

#### 1. Basic Information Section

**Tournament Name** (Required)

```html
<input 
  type="text" 
  placeholder="e.g., Summer Championship 2025"
  required
  maxlength="100"
/>
```

**Description (English)** (Optional)

```html
<textarea 
  placeholder="Describe your tournament in English (optional)"
  rows="3"
  maxlength="500"
  dir="ltr"
/>
```

**Description (Arabic)** (Optional)

```html
<textarea 
  placeholder="اكتب وصف البطولة بالعربية (اختياري)"
  rows="3"
  maxlength="500"
  dir="rtl"
  lang="ar"
/>
```

**Note to AI Coder**:

- Arabic text field MUST have `dir="rtl"` attribute for right-to-left text alignment
- Both description fields are optional, user can fill one, both, or neither
- Validate that at least tournament name is provided

---

#### 2. Tournament Format Section

**Tournament Type** (Required)

```html
<select required>
  <option value="">-- Select Tournament Type --</option>
  <option value="round_robin">Round Robin</option>
  <option value="knockout">Knockout</option>
  <option value="group_knockout">Group Stage + Knockout</option>
</select>
```

**Explanatory Cards for Each Type:**

```
┌─────────────────────────────────────────────────────────┐
│ ⚪ ROUND ROBIN                                          │
├─────────────────────────────────────────────────────────┤
│ Every team plays every other team. Winner is decided   │
│ by total points/games won across all matches.          │
│                                                          │
│ ✓ Most fair - everyone plays equal matches             │
│ ✓ Good for smaller groups (4-16 teams)                 │
│ ⚠ Takes longest time                                    │
│                                                          │
│ Example: 8 teams = 28 matches, 7 rounds                │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│ 🏆 KNOCKOUT (Single Elimination)                        │
├─────────────────────────────────────────────────────────┤
│ Lose once, you're out! Teams compete in bracket format │
│ until one champion remains.                             │
│                                                          │
│ ✓ Fast and exciting                                     │
│ ✓ Works with any number of teams                       │
│ ⚠ Less fair - one bad match eliminates you             │
│                                                          │
│ Example: 8 teams = 7 matches, 3 stages                 │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│ 🎯 GROUP STAGE + KNOCKOUT                               │
├─────────────────────────────────────────────────────────┤
│ Teams divided into groups (round robin), then top teams│
│ from each group advance to knockout stage.             │
│                                                          │
│ ✓ Balanced fairness and excitement                     │
│ ✓ Everyone plays multiple matches                      │
│ ⚠ Requires teams divisible by 4                         │
│                                                          │
│ Example: 8 teams = 15 matches (12 group + 3 knockout)  │
└─────────────────────────────────────────────────────────┘
```

**Dynamic Validation Rules:**

- Round Robin: Minimum 3 teams, recommended maximum 16
- Knockout: Minimum 2 teams, no maximum (but 4, 8, 16, 32 are ideal)
- Group + Knockout: Must be divisible by 4 (8, 12, 16, 20, 24, 28, 32)

---

#### 3. Match Configuration Section

**Matches Per Team Pairing** (Required for Round Robin only)

```html
<select required>
  <option value="1">Single Match (Home only)</option>
  <option value="2">Double Match (Home & Away)</option>
</select>
```

**Note**: This option is disabled/hidden for Knockout tournaments

---

**Sets Per Match** (Required)

```html
<select required>
  <option value="1">Single Set</option>
  <option value="3">Best of 3 Sets</option>
  <option value="5">Best of 5 Sets</option>
</select>
```

**Explanation below dropdown:**

```
• Single Set: First team to win the set wins the match
• Best of 3: First team to win 2 sets wins the match
• Best of 5: First team to win 3 sets wins the match (rare in padel)
```

---

**Games Per Set Format** (Required)

```html
<select required>
  <option value="first_to_4">First to 4 Games</option>
  <option value="first_to_6">First to 6 Games</option>
  <option value="best_of_3">Best of 3 Games</option>
  <option value="best_of_5">Best of 5 Games</option>
  <option value="mixed">Mixed Format</option>
</select>
```

**Explanation for each:**

```
• First to 4: First team to win 4 games wins the set (max 7 games if deuce)
• First to 6: Standard format - first to 6 games, must lead by 2 (max 13 games with tiebreak)
• Best of 3: First to win 2 games wins the set (max 3 games)
• Best of 5: First to win 3 games wins the set (max 5 games)
• Mixed: You'll set different formats for different sets (configure after)
```

**If "Mixed Format" selected, show additional configuration:**

```html
<!-- Shown only if sets_per_match > 1 and games_format = "mixed" -->
<div class="mixed-format-config">
  <h4>Configure Each Set Format</h4>
  
  Set 1: <select><option>first_to_4</option>...</select>
  Set 2: <select><option>first_to_6</option>...</select>
  Set 3 (if best of 3): <select><option>first_to_4</option>...</select>
  <!-- Add more if best of 5 -->
</div>
```

---

#### 4. Teams \& Players Section

**Number of Teams** (Required)

```html
<input 
  type="number" 
  min="2" 
  max="32"
  required
  placeholder="Enter number of teams"
/>
```

**Dynamic Validation Message:**

```
Based on your selected tournament type:
• Round Robin: 3-16 teams recommended
• Knockout: Any number, but 4, 8, 16, 32 work perfectly
• Group + Knockout: Must be 8, 12, 16, 20, 24, 28, or 32 teams
```

---

**Team Names \& Players** (Dynamic based on number of teams)

```html
<!-- Repeat for each team -->
<div class="team-input-group">
  <h4>Team {N}</h4>
  
  <label>Team Name</label>
  <input 
    type="text"
    placeholder="Team {N}"
    maxlength="50"
  />
  
  <label>Player 1</label>
  <input 
    type="text"
    placeholder="Player 1"
    maxlength="50"
  />
  
  <label>Player 2</label>
  <input 
    type="text"
    placeholder="Player 2"
    maxlength="50"
  />
</div>
```

**Default Behavior:**

- If user leaves fields empty, use placeholders as default values
- Team N → "Team 1", "Team 2", etc.
- Players → "Player 1", "Player 2"

---

#### 5. Tournament Code Generation

**Important Implementation Note:**

```
TOURNAMENT CODE GENERATION:
- Generate 8-digit alphanumeric code (not 6 like mixer tournaments)
- Format: XXXX-XXXX (4 digits - 4 digits)
- Use uppercase letters and numbers only
- Ensure uniqueness before creating tournament
- Store in database with tournament_id

Example codes: 
  - A7K9-M3P2
  - B2QW-7N8X
  - C4RT-9VB3

The online/offline functionality should work EXACTLY like the mixer 
tournament system. Refer to the existing mixer tournament codebase 
for authentication, joining, and real-time sync logic.
```

---

#### 6. Action Buttons

```html
<div class="action-buttons">
  <button type="button" class="btn-cancel">Cancel</button>
  <button type="button" class="btn-preview">Preview Schedule</button>
  <button type="submit" class="btn-create-primary">Create Tournament</button>
</div>
```

**Button Behaviors:**

- **Cancel**: Discard and return to tournaments list
- **Preview**: Show generated schedule before saving
- **Create**: Validate all fields, generate schedule, save to database

---

## Data Model for Tournament Creation

```typescript
interface TournamentConfig {
  // Basic Information
  tournament_name: string;
  description_en?: string;
  description_ar?: string;
  
  // Format Configuration
  tournament_type: 'round_robin' | 'knockout' | 'group_knockout';
  matches_per_pairing: 1 | 2;  // Only for round_robin
  
  // Match Configuration
  sets_per_match: 1 | 3 | 5;
  games_format: 'first_to_4' | 'first_to_6' | 'best_of_3' | 'best_of_5' | 'mixed';
  mixed_format_config?: {
    set_1: string;
    set_2?: string;
    set_3?: string;
    set_4?: string;
    set_5?: string;
  };
  
  // Teams
  number_of_teams: number;
  teams: Array<{
    team_id: number;
    team_name: string;
    player_1: string;
    player_2: string;
  }>;
  
  // Generated
  tournament_code: string;  // 8 digits
  created_at: timestamp;
  created_by: user_id;
}
```

---

## Validation Rules Pseudocode

```python
def validate_tournament_creation(config):
    """
    Validate tournament configuration before creation
    """
    errors = []
  
    # 1. Basic validation
    if not config.tournament_name or len(config.tournament_name.strip()) == 0:
        errors.append("Tournament name is required")
  
    if config.tournament_name and len(config.tournament_name) > 100:
        errors.append("Tournament name must be 100 characters or less")
  
    if config.description_en and len(config.description_en) > 500:
        errors.append("English description must be 500 characters or less")
  
    if config.description_ar and len(config.description_ar) > 500:
        errors.append("Arabic description must be 500 characters or less")
  
    # 2. Tournament type validation
    if config.tournament_type not in ['round_robin', 'knockout', 'group_knockout']:
        errors.append("Invalid tournament type")
  
    # 3. Number of teams validation
    if config.number_of_teams < 2:
        errors.append("Minimum 2 teams required")
  
    if config.number_of_teams > 32:
        errors.append("Maximum 32 teams allowed")
  
    if config.tournament_type == 'round_robin':
        if config.number_of_teams < 3:
            errors.append("Round Robin requires minimum 3 teams")
        if config.number_of_teams > 16:
            errors.append("Round Robin with more than 16 teams not recommended")
  
    if config.tournament_type == 'group_knockout':
        if config.number_of_teams % 4 != 0:
            errors.append("Group + Knockout requires teams divisible by 4 (8, 12, 16, etc.)")
        if config.number_of_teams < 8:
            errors.append("Group + Knockout requires minimum 8 teams")
  
    # 4. Match configuration validation
    if config.sets_per_match not in [1, 3, 5]:
        errors.append("Invalid sets per match configuration")
  
    if config.games_format not in ['first_to_4', 'first_to_6', 'best_of_3', 'best_of_5', 'mixed']:
        errors.append("Invalid games format")
  
    if config.games_format == 'mixed' and config.sets_per_match == 1:
        errors.append("Mixed format requires multiple sets")
  
    if config.games_format == 'mixed' and not config.mixed_format_config:
        errors.append("Mixed format requires configuration for each set")
  
    # 5. Teams validation
    if len(config.teams) != config.number_of_teams:
        errors.append("Number of teams doesn't match team data")
  
    for i, team in enumerate(config.teams):
        if not team.team_name:
            # Use default if empty
            team.team_name = f"Team {i + 1}"
        if not team.player_1:
            team.player_1 = "Player 1"
        if not team.player_2:
            team.player_2 = "Player 2"
  
    # 6. Check for duplicate team names
    team_names = [team.team_name for team in config.teams]
    if len(team_names) != len(set(team_names)):
        errors.append("Duplicate team names found")
  
    return errors
```

---

## Tournament Code Generation

```python
import random
import string

def generate_tournament_code():
    """
    Generate unique 8-digit alphanumeric tournament code
    Format: XXXX-XXXX
    """
    characters = string.ascii_uppercase + string.digits
    # Remove confusing characters: 0, O, I, 1
    characters = characters.replace('0', '').replace('O', '').replace('I', '').replace('1', '')
  
    while True:
        # Generate 8 random characters
        code_part1 = ''.join(random.choices(characters, k=4))
        code_part2 = ''.join(random.choices(characters, k=4))
        code = f"{code_part1}-{code_part2}"
      
        # Check if code already exists in database
        if not tournament_code_exists(code):
            return code

def tournament_code_exists(code):
    """
    Check if tournament code already exists in database
    """
    # Query database
    result = db.query("SELECT COUNT(*) FROM tournaments WHERE tournament_code = ?", code)
    return result > 0
```

---

# PHASE 1: Round Robin Tournament System

## Overview

Round Robin tournaments ensure every team plays every other team (single round robin) or plays each team twice with home and away designation (double round robin).

---

## Core Algorithm: Round Robin Scheduler

### Algorithm Explanation

The **Circle Method** (also called Round-Robin Tournament Scheduling Algorithm):

1. Fix one team position (Team 1)
2. Rotate all other teams clockwise
3. Generate pairings for each rotation
4. Result: Balanced schedule where each team plays once per round

### Pseudocode

```python
def generate_round_robin(teams, double_round=False):
    """
    Generate round robin schedule using circle method
  
    Args:
        teams: List of team objects
        double_round: Boolean - True for home & away format
  
    Returns:
        Dictionary containing rounds with matches
    """
  
    num_teams = len(teams)
  
    # Validation
    if num_teams < 3:
        raise ValueError("Round robin requires minimum 3 teams")
  
    # Handle odd number of teams - add "BYE"
    if num_teams % 2 != 0:
        teams = teams + [{"team_name": "BYE", "is_bye": True}]
        num_teams += 1
  
    num_rounds = num_teams - 1
    matches_per_round = num_teams // 2
  
    # Create initial team arrangement
    # Team 0 stays fixed, others rotate
    fixed_team = teams[0]
    rotating_teams = teams[1:]
  
    rounds = []
    match_id_counter = 1
  
    # Generate first half (home)
    for round_num in range(1, num_rounds + 1):
        round_matches = []
      
        # Create matches for this round
        # Fixed team plays with last rotating team
        team_home = fixed_team
        team_away = rotating_teams[-1]
      
        if not (team_home.get("is_bye") or team_away.get("is_bye")):
            match = create_match_object(
                match_id=match_id_counter,
                round_num=round_num,
                team_home=team_home,
                team_away=team_away,
                match_label=f"Round {round_num} - Match {1}"
            )
            round_matches.append(match)
            match_id_counter += 1
      
        # Pair up remaining teams
        for i in range(len(rotating_teams) // 2):
            team_home = rotating_teams[i]
            team_away = rotating_teams[-(i+2)]
          
            if not (team_home.get("is_bye") or team_away.get("is_bye")):
                match = create_match_object(
                    match_id=match_id_counter,
                    round_num=round_num,
                    team_home=team_home,
                    team_away=team_away,
                    match_label=f"Round {round_num} - Match {i+2}"
                )
                round_matches.append(match)
                match_id_counter += 1
      
        rounds.append({
            "round_number": round_num,
            "round_name": f"Round {round_num}",
            "phase": "first_half",
            "matches": round_matches
        })
      
        # Rotate teams clockwise
        rotating_teams = [rotating_teams[-1]] + rotating_teams[:-1]
  
    # If double round robin, generate second half (away)
    if double_round:
        first_half_rounds = len(rounds)
      
        for original_round_num in range(1, num_rounds + 1):
            round_matches = []
            original_round = rounds[original_round_num - 1]
          
            # Reverse home/away for all matches
            for original_match in original_round["matches"]:
                reversed_match = create_match_object(
                    match_id=match_id_counter,
                    round_num=first_half_rounds + original_round_num,
                    team_home=original_match["team_away"],  # Reversed
                    team_away=original_match["team_home"],  # Reversed
                    match_label=f"Round {first_half_rounds + original_round_num} - Match {len(round_matches)+1}",
                    reverse_of=original_match["match_id"]
                )
                round_matches.append(reversed_match)
                match_id_counter += 1
          
            rounds.append({
                "round_number": first_half_rounds + original_round_num,
                "round_name": f"Round {first_half_rounds + original_round_num}",
                "phase": "second_half",
                "matches": round_matches
            })
  
    return {
        "tournament_type": "round_robin",
        "format": "double" if double_round else "single",
        "total_rounds": len(rounds),
        "total_matches": sum(len(r["matches"]) for r in rounds),
        "rounds": rounds
    }
```

---

## Match Object Structure

```python
def create_match_object(match_id, round_num, team_home, team_away, match_label, reverse_of=None):
    """
    Create standardized match object
    """
    return {
        "match_id": match_id,
        "round_number": round_num,
        "match_label": match_label,
        "team_home": {
            "team_id": team_home["team_id"],
            "team_name": team_home["team_name"],
            "player_1": team_home["player_1"],
            "player_2": team_home["player_2"]
        },
        "team_away": {
            "team_id": team_away["team_id"],
            "team_name": team_away["team_name"],
            "player_1": team_away["player_1"],
            "player_2": team_away["player_2"]
        },
        "reverse_of": reverse_of,  # For double round robin tracking
        "status": "scheduled",  # scheduled, in_progress, completed
        "scheduled_date": None,
        "result": None  # Will be filled when match is played
    }
```

---

## Match Result Structure

```python
def create_match_result(sets_data, sets_per_match, games_format):
    """
    Create match result object with proper scoring
  
    Args:
        sets_data: List of set results
        sets_per_match: 1, 3, or 5
        games_format: Scoring format for games
  
    Returns:
        Complete result object with winner
    """
  
    sets_won_home = 0
    sets_won_away = 0
    total_games_home = 0
    total_games_away = 0
  
    for set_result in sets_data:
        if set_result["games_home"] > set_result["games_away"]:
            sets_won_home += 1
        else:
            sets_won_away += 1
      
        total_games_home += set_result["games_home"]
        total_games_away += set_result["games_away"]
  
    # Determine winner
    if sets_per_match == 1:
        # Single set - winner is who won the set
        winner = "home" if sets_won_home > 0 else "away"
    else:
        # Multiple sets - winner is who won most sets
        winner = "home" if sets_won_home > sets_won_away else "away"
  
    return {
        "sets": sets_data,
        "sets_won": {
            "home": sets_won_home,
            "away": sets_won_away
        },
        "total_games": {
            "home": total_games_home,
            "away": total_games_away
        },
        "winner": winner,
        "completed_at": get_current_timestamp()
    }

# Example set data structure
example_set = {
    "set_number": 1,
    "games_home": 6,
    "games_away": 4,
    "tiebreak_score": None,  # e.g., "7-5" if tiebreak played
    "duration_minutes": 25
}
```

---

## Scoring \& Standings Calculation

```python
def calculate_round_robin_standings(teams, matches):
    """
    Calculate standings for round robin tournament
  
    Points system:
    - Win: 3 points
    - Draw: 1 point (if draws allowed)
    - Loss: 0 points
  
    Tie-breakers (in order):
    1. Total points
    2. Head-to-head result
    3. Total games won
    4. Goal difference (games won - games lost)
    """
  
    standings = {}
  
    # Initialize standings
    for team in teams:
        standings[team["team_id"]] = {
            "team_id": team["team_id"],
            "team_name": team["team_name"],
            "matches_played": 0,
            "matches_won": 0,
            "matches_drawn": 0,
            "matches_lost": 0,
            "sets_won": 0,
            "sets_lost": 0,
            "games_won": 0,
            "games_lost": 0,
            "points": 0,
            "head_to_head": {}  # For tie-breaking
        }
  
    # Process all completed matches
    for match in matches:
        if match["status"] != "completed" or not match["result"]:
            continue
      
        home_id = match["team_home"]["team_id"]
        away_id = match["team_away"]["team_id"]
        result = match["result"]
      
        # Update matches played
        standings[home_id]["matches_played"] += 1
        standings[away_id]["matches_played"] += 1
      
        # Update sets
        standings[home_id]["sets_won"] += result["sets_won"]["home"]
        standings[home_id]["sets_lost"] += result["sets_won"]["away"]
        standings[away_id]["sets_won"] += result["sets_won"]["away"]
        standings[away_id]["sets_lost"] += result["sets_won"]["home"]
      
        # Update games
        standings[home_id]["games_won"] += result["total_games"]["home"]
        standings[home_id]["games_lost"] += result["total_games"]["away"]
        standings[away_id]["games_won"] += result["total_games"]["away"]
        standings[away_id]["games_lost"] += result["total_games"]["home"]
      
        # Determine match winner and update points
        if result["winner"] == "home":
            standings[home_id]["matches_won"] += 1
            standings[away_id]["matches_lost"] += 1
            standings[home_id]["points"] += 3
            standings[home_id]["head_to_head"][away_id] = "win"
            standings[away_id]["head_to_head"][home_id] = "loss"
        elif result["winner"] == "away":
            standings[away_id]["matches_won"] += 1
            standings[home_id]["matches_lost"] += 1
            standings[away_id]["points"] += 3
            standings[away_id]["head_to_head"][home_id] = "win"
            standings[home_id]["head_to_head"][away_id] = "loss"
        else:  # Draw (rare in padel)
            standings[home_id]["matches_drawn"] += 1
            standings[away_id]["matches_drawn"] += 1
            standings[home_id]["points"] += 1
            standings[away_id]["points"] += 1
            standings[home_id]["head_to_head"][away_id] = "draw"
            standings[away_id]["head_to_head"][home_id] = "draw"
  
    # Calculate goal difference
    for team_id in standings:
        standings[team_id]["goal_difference"] = (
            standings[team_id]["games_won"] - standings[team_id]["games_lost"]
        )
  
    # Sort standings
    sorted_standings = sorted(
        standings.values(),
        key=lambda x: (
            -x["points"],  # Higher points first
            -x["games_won"],  # Then more games won
            -x["goal_difference"],  # Then better goal difference
            x["team_name"]  # Finally alphabetical
        )
    )
  
    # Add ranking
    for i, team in enumerate(sorted_standings):
        team["rank"] = i + 1
  
    return sorted_standings
```

---

## Complete Examples with Match Configuration

### Example 1: 6 Teams, Single Round Robin, Best of 3 Sets, First to 6 Games

```python
config = {
    "teams": [
        {"team_id": 1, "team_name": "Thunder", "player_1": "Ahmed", "player_2": "Mohamed"},
        {"team_id": 2, "team_name": "Lightning", "player_1": "Sara", "player_2": "Layla"},
        {"team_id": 3, "team_name": "Storm", "player_1": "Omar", "player_2": "Khaled"},
        {"team_id": 4, "team_name": "Cyclone", "player_1": "Fatma", "player_2": "Nour"},
        {"team_id": 5, "team_name": "Hurricane", "player_1": "Ali", "player_2": "Hassan"},
        {"team_id": 6, "team_name": "Tornado", "player_1": "Mona", "player_2": "Dina"}
    ],
    "tournament_type": "round_robin",
    "double_round": False,
    "sets_per_match": 3,  # Best of 3
    "games_format": "first_to_6"  # Standard format
}

schedule = generate_round_robin(config["teams"], config["double_round"])

"""
OUTPUT:
{
    "tournament_type": "round_robin",
    "format": "single",
    "total_rounds": 5,
    "total_matches": 15,
    "match_config": {
        "sets_per_match": 3,
        "games_format": "first_to_6",
        "win_condition": "First to win 2 sets"
    },
    "rounds": [
        {
            "round_number": 1,
            "round_name": "Round 1",
            "phase": "first_half",
            "matches": [
                {
                    "match_id": 1,
                    "round_number": 1,
                    "match_label": "Round 1 - Match 1",
                    "team_home": {
                        "team_id": 1,
                        "team_name": "Thunder",
                        "player_1": "Ahmed",
                        "player_2": "Mohamed"
                    },
                    "team_away": {
                        "team_id": 6,
                        "team_name": "Tornado",
                        "player_1": "Mona",
                        "player_2": "Dina"
                    },
                    "status": "scheduled",
                    "result": None
                },
                {
                    "match_id": 2,
                    "match_label": "Round 1 - Match 2",
                    "team_home": {"team_id": 2, "team_name": "Lightning", ...},
                    "team_away": {"team_id": 5, "team_name": "Hurricane", ...}
                },
                {
                    "match_id": 3,
                    "match_label": "Round 1 - Match 3",
                    "team_home": {"team_id": 3, "team_name": "Storm", ...},
                    "team_away": {"team_id": 4, "team_name": "Cyclone", ...}
                }
            ]
        },
        {
            "round_number": 2,
            "round_name": "Round 2",
            "matches": [...]
        },
        ... (continues for 5 rounds)
    ]
}
"""
```

### Example 2: 4 Teams, Double Round Robin (Home \& Away), Single Set, First to 4 Games

```python
config = {
    "teams": [
        {"team_id": 1, "team_name": "Eagles", "player_1": "John", "player_2": "Mike"},
        {"team_id": 2, "team_name": "Hawks", "player_1": "Sarah", "player_2": "Emma"},
        {"team_id": 3, "team_name": "Falcons", "player_1": "David", "player_2": "James"},
        {"team_id": 4, "team_name": "Ravens", "player_1": "Lisa", "player_2": "Anna"}
    ],
    "tournament_type": "round_robin",
    "double_round": True,  # Home & Away
    "sets_per_match": 1,  # Single set only
    "games_format": "first_to_4"  # Fast format
}

schedule = generate_round_robin(config["teams"], config["double_round"])

"""
OUTPUT:
{
    "tournament_type": "round_robin",
    "format": "double",
    "total_rounds": 6,
    "total_matches": 12,
    "match_config": {
        "sets_per_match": 1,
        "games_format": "first_to_4",
        "win_condition": "First to 4 games wins"
    },
    "rounds": [
        # FIRST HALF (HOME)
        {
            "round_number": 1,
            "round_name": "Round 1",
            "phase": "first_half",
            "matches": [
                {
                    "match_id": 1,
                    "team_home": {"team_id": 1, "team_name": "Eagles", ...},
                    "team_away": {"team_id": 2, "team_name": "Hawks", ...}
                },
                {
                    "match_id": 2,
                    "team_home": {"team_id": 3, "team_name": "Falcons", ...},
                    "team_away": {"team_id": 4, "team_name": "Ravens", ...}
                }
            ]
        },
        {
            "round_number": 2,
            "round_name": "Round 2",
            "phase": "first_half",
            "matches": [...]
        },
        {
            "round_number": 3,
            "round_name": "Round 3",
            "phase": "first_half",
            "matches": [...]
        },
      
        # SECOND HALF (AWAY) - Teams reversed
        {
            "round_number": 4,
            "round_name": "Round 4",
            "phase": "second_half",
            "matches": [
                {
                    "match_id": 7,
                    "team_home": {"team_id": 2, "team_name": "Hawks", ...},  # REVERSED
                    "team_away": {"team_id": 1, "team_name": "Eagles", ...}, # REVERSED
                    "reverse_of": 1  # This is reverse of match 1
                },
                {
                    "match_id": 8,
                    "team_home": {"team_id": 4, "team_name": "Ravens", ...},
                    "team_away": {"team_id": 3, "team_name": "Falcons", ...},
                    "reverse_of": 2
                }
            ]
        },
        ... (continues through round 6)
    ]
}
"""
```

---

# PHASE 2: Knockout Tournament System

## Overview

Knockout (Single Elimination) tournaments follow a bracket structure where teams are eliminated after losing once. The bracket has clearly defined stages and match dependencies.

---

## Core Algorithm: Knockout Bracket Generator

### Algorithm Explanation

1. Calculate bracket size (next power of 2)
2. Determine number of byes needed
3. Assign seeds (top seeds get byes)
4. Generate stages from bottom to top
5. Create match dependencies

### Pseudocode

```python
import math

def generate_knockout_bracket(teams, seeded=True, sets_per_match=3, games_format="first_to_6"):
    """
    Generate single elimination knockout bracket
  
    Args:
        teams: List of team objects
        seeded: Boolean - if True, use proper seeding (1v16, 8v9, etc.)
        sets_per_match: Number of sets per match
        games_format: Games format configuration
  
    Returns:
        Dictionary containing staged bracket structure
    """
  
    num_teams = len(teams)
  
    if num_teams < 2:
        raise ValueError("Knockout requires minimum 2 teams")
  
    # Calculate bracket size (next power of 2)
    bracket_size = 2 ** math.ceil(math.log2(num_teams))
    num_byes = bracket_size - num_teams
  
    # Seed teams
    if seeded:
        seeded_teams = seed_teams(teams, bracket_size)
    else:
        seeded_teams = teams + [None] * num_byes
  
    # Calculate number of stages
    num_stages = int(math.log2(bracket_size))
    stage_names = get_stage_names(num_stages)
  
    # Generate bracket from first stage to final
    stages = []
    match_id_counter = 1
  
    # Stage 1: Initial matches (with potential byes)
    stage_1_teams = seeded_teams
    stage_1_matches = []
  
    for i in range(0, len(stage_1_teams), 2):
        team_1 = stage_1_teams[i]
        team_2 = stage_1_teams[i + 1]
      
        # Skip if both are None (shouldn't happen)
        if team_1 is None and team_2 is None:
            continue
      
        # Handle bye (one team is None)
        if team_1 is None or team_2 is None:
            # Team with opponent=None gets automatic advancement
            advancing_team = team_1 if team_2 is None else team_2
            # Create a "bye match" record
            bye_match = {
                "match_id": match_id_counter,
                "stage": stage_names[0],
                "stage_number": 1,
                "match_label": f"{stage_names[0]} - Match {len(stage_1_matches) + 1}",
                "team_1": advancing_team,
                "team_2": None,  # Bye
                "is_bye": True,
                "status": "completed",
                "winner": advancing_team,
                "feeds_into_match": None  # Will be set later
            }
            stage_1_matches.append(bye_match)
            match_id_counter += 1
        else:
            # Normal match
            match = {
                "match_id": match_id_counter,
                "stage": stage_names[0],
                "stage_number": 1,
                "match_label": f"{stage_names[0]} - Match {len(stage_1_matches) + 1}",
                "team_1": team_1,
                "team_2": team_2,
                "is_bye": False,
                "status": "scheduled",
                "depends_on": None,  # First round has no dependencies
                "feeds_into_match": None,  # Will be set later
                "result": None
            }
            stage_1_matches.append(match)
            match_id_counter += 1
  
    stages.append({
        "stage_number": 1,
        "stage_name": stage_names[0],
        "num_matches": len(stage_1_matches),
        "matches": stage_1_matches
    })
  
    # Generate subsequent stages
    previous_stage_matches = stage_1_matches
  
    for stage_num in range(2, num_stages + 1):
        current_stage_matches = []
      
        # Pair up winners from previous stage
        for i in range(0, len(previous_stage_matches), 2):
            match_1 = previous_stage_matches[i]
            match_2 = previous_stage_matches[i + 1]
          
            new_match = {
                "match_id": match_id_counter,
                "stage": stage_names[stage_num - 1],
                "stage_number": stage_num,
                "match_label": f"{stage_names[stage_num - 1]} - Match {len(current_stage_matches) + 1}",
                "team_1": None,  # Will be filled by winner of match_1
                "team_2": None,  # Will be filled by winner of match_2
                "is_bye": False,
                "status": "pending",  # Waiting for previous matches
                "depends_on": [match_1["match_id"], match_2["match_id"]],
                "feeds_into_match": None,
                "result": None
            }
          
            # Set feeds_into for previous matches
            match_1["feeds_into_match"] = match_id_counter
            match_2["feeds_into_match"] = match_id_counter
          
            current_stage_matches.append(new_match)
            match_id_counter += 1
      
        stages.append({
            "stage_number": stage_num,
            "stage_name": stage_names[stage_num - 1],
            "num_matches": len(current_stage_matches),
            "matches": current_stage_matches
        })
      
        previous_stage_matches = current_stage_matches
  
    return {
        "tournament_type": "knockout",
        "bracket_size": bracket_size,
        "num_teams": num_teams,
        "num_byes": num_byes,
        "total_stages": num_stages,
        "total_matches": sum(len(stage["matches"]) for stage in stages),
        "match_config": {
            "sets_per_match": sets_per_match,
            "games_format": games_format
        },
        "stages": stages
    }


def get_stage_names(num_stages):
    """
    Get proper stage names based on number of stages
    """
    if num_stages == 1:
        return ["Final"]
    elif num_stages == 2:
        return ["Semi-Finals", "Final"]
    elif num_stages == 3:
        return ["Quarter-Finals", "Semi-Finals", "Final"]
    elif num_stages == 4:
        return ["Round of 16", "Quarter-Finals", "Semi-Finals", "Final"]
    elif num_stages == 5:
        return ["Round of 32", "Round of 16", "Quarter-Finals", "Semi-Finals", "Final"]
    else:
        # For larger brackets
        names = []
        for i in range(num_stages - 3):
            round_size = 2 ** (num_stages - i)
            names.append(f"Round of {round_size}")
        names.extend(["Quarter-Finals", "Semi-Finals", "Final"])
        return names


def seed_teams(teams, bracket_size):
    """
    Seed teams properly for fair bracket
    Standard seeding pattern: 1v16, 8v9, 4v13, 5v12, 2v15, 7v10, 3v14, 6v11
  
    Args:
        teams: List of team objects (sorted by seed ranking)
        bracket_size: Total bracket size (power of 2)
  
    Returns:
        List of teams in proper bracket order
    """
  
    # Sort teams by seed (team_id or provided seed_rank)
    sorted_teams = sorted(teams, key=lambda x: x.get("seed_rank", x["team_id"]))
  
    # Add None for byes
    num_byes = bracket_size - len(teams)
    seeded_list = sorted_teams + [None] * num_byes
  
    # Apply standard bracket seeding
    bracket = [None] * bracket_size
  
    if bracket_size == 4:
        order = [0, 3, 1, 2]  # 1v4, 2v3
    elif bracket_size == 8:
        order = [0, 7, 3, 4, 1, 6, 2, 5]  # 1v8, 4v5, 2v7, 3v6
    elif bracket_size == 16:
        order = [0, 15, 7, 8, 3, 12, 4, 11, 1, 14, 6, 9, 2, 13, 5, 10]
    elif bracket_size == 32:
        # Generate for 32 (full seeding pattern)
        order = generate_seeding_order(32)
    else:
        order = list(range(bracket_size))
  
    for i, pos in enumerate(order):
        bracket[i] = seeded_list[pos]
  
    return bracket


def generate_seeding_order(bracket_size):
    """
    Generate proper seeding order for any power of 2 bracket size
    """
    if bracket_size == 2:
        return [0, 1]
  
    smaller = generate_seeding_order(bracket_size // 2)
    result = []
    for seed in smaller:
        result.append(seed)
        result.append(bracket_size - 1 - seed)
    return result
```

---

## Match Progression Logic

```python
def advance_winner_to_next_match(completed_match, all_stages):
    """
    When a match is completed, advance winner to next match
  
    Args:
        completed_match: The match that was just completed
        all_stages: All stages in the bracket
  
    Returns:
        Updated next match with winner placed
    """
  
    if not completed_match.get("result") or completed_match["status"] != "completed":
        raise ValueError("Match must be completed with result")
  
    winner = completed_match["result"]["winner"]
    winner_team = (
        completed_match["team_1"] if winner == "team_1" 
        else completed_match["team_2"]
    )
  
    next_match_id = completed_match.get("feeds_into_match")
  
    if next_match_id is None:
        # This is the final - no next match
        return None
  
    # Find next match
    next_match = find_match_by_id(next_match_id, all_stages)
  
    if next_match is None:
        raise ValueError(f"Next match {next_match_id} not found")
  
    # Determine which slot this winner fills
    depends_on = next_match["depends_on"]
    slot_index = depends_on.index(completed_match["match_id"])
  
    if slot_index == 0:
        next_match["team_1"] = winner_team
    else:
        next_match["team_2"] = winner_team
  
    # Check if both teams are now set
    if next_match["team_1"] is not None and next_match["team_2"] is not None:
        next_match["status"] = "scheduled"
  
    return next_match


def find_match_by_id(match_id, all_stages):
    """
    Find a match by ID across all stages
    """
    for stage in all_stages:
        for match in stage["matches"]:
            if match["match_id"] == match_id:
                return match
    return None
```

---

## Complete Examples

### Example 1: 8 Teams, Perfect Bracket, Best of 3 Sets

```python
config = {
    "teams": [
        {"team_id": 1, "team_name": "Warriors", "seed_rank": 1, "player_1": "Ali", "player_2": "Omar"},
        {"team_id": 2, "team_name": "Champions", "seed_rank": 2, "player_1": "Sara", "player_2": "Layla"},
        {"team_id": 3, "team_name": "Titans", "seed_rank": 3, "player_1": "Ahmed", "player_2": "Khaled"},
        {"team_id": 4, "team_name": "Legends", "seed_rank": 4, "player_1": "Fatma", "player_2": "Nour"},
        {"team_id": 5, "team_name": "Heroes", "seed_rank": 5, "player_1": "Hassan", "player_2": "Youssef"},
        {"team_id": 6, "team_name": "Fighters", "seed_rank": 6, "player_1": "Mona", "player_2": "Dina"},
        {"team_id": 7, "team_name": "Strikers", "seed_rank": 7, "player_1": "Karim", "player_2": "Tarek"},
        {"team_id": 8, "team_name": "Blazers", "seed_rank": 8, "player_1": "Hana", "player_2": "Aya"}
    ],
    "seeded": True,
    "sets_per_match": 3,
    "games_format": "first_to_6"
}

bracket = generate_knockout_bracket(
    config["teams"], 
    config["seeded"],
    config["sets_per_match"],
    config["games_format"]
)

"""
OUTPUT:
{
    "tournament_type": "knockout",
    "bracket_size": 8,
    "num_teams": 8,
    "num_byes": 0,
    "total_stages": 3,
    "total_matches": 7,
    "match_config": {
        "sets_per_match": 3,
        "games_format": "first_to_6",
        "win_condition": "First to win 2 sets"
    },
    "stages": [
        {
            "stage_number": 1,
            "stage_name": "Quarter-Finals",
            "num_matches": 4,
            "matches": [
                {
                    "match_id": 1,
                    "stage": "Quarter-Finals",
                    "stage_number": 1,
                    "match_label": "Quarter-Finals - Match 1",
                    "team_1": {"team_id": 1, "team_name": "Warriors", "seed_rank": 1, ...},
                    "team_2": {"team_id": 8, "team_name": "Blazers", "seed_rank": 8, ...},
                    "is_bye": False,
                    "status": "scheduled",
                    "depends_on": None,
                    "feeds_into_match": 5,
                    "result": None
                },
                {
                    "match_id": 2,
                    "match_label": "Quarter-Finals - Match 2",
                    "team_1": {"team_id": 4, "team_name": "Legends", "seed_rank": 4, ...},
                    "team_2": {"team_id": 5, "team_name": "Heroes", "seed_rank": 5, ...},
                    "feeds_into_match": 5
                },
                {
                    "match_id": 3,
                    "match_label": "Quarter-Finals - Match 3",
                    "team_1": {"team_id": 2, "team_name": "Champions", "seed_rank": 2, ...},
                    "team_2": {"team_id": 7, "team_name": "Strikers", "seed_rank": 7, ...},
                    "feeds_into_match": 6
                },
                {
                    "match_id": 4,
                    "match_label": "Quarter-Finals - Match 4",
                    "team_1": {"team_id": 3, "team_name": "Titans", "seed_rank": 3, ...},
                    "team_2": {"team_id": 6, "team_name": "Fighters", "seed_rank": 6, ...},
                    "feeds_into_match": 6
                }
            ]
        },
        {
            "stage_number": 2,
            "stage_name": "Semi-Finals",
            "num_matches": 2,
            "matches": [
                {
                    "match_id": 5,
                    "stage": "Semi-Finals",
                    "stage_number": 2,
                    "match_label": "Semi-Finals - Match 1",
                    "team_1": None,  # Winner of match 1
                    "team_2": None,  # Winner of match 2
                    "is_bye": False,
                    "status": "pending",
                    "depends_on": [1, 2],
                    "feeds_into_match": 7,
                    "result": None
                },
                {
                    "match_id": 6,
                    "match_label": "Semi-Finals - Match 2",
                    "team_1": None,  # Winner of match 3
                    "team_2": None,  # Winner of match 4
                    "depends_on": [3, 4],
                    "feeds_into_match": 7
                }
            ]
        },
        {
            "stage_number": 3,
            "stage_name": "Final",
            "num_matches": 1,
            "matches": [
                {
                    "match_id": 7,
                    "stage": "Final",
                    "stage_number": 3,
                    "match_label": "Final",
                    "team_1": None,  # Winner of match 5
                    "team_2": None,  # Winner of match 6
                    "is_bye": False,
                    "status": "pending",
                    "depends_on": [5, 6],
                    "feeds_into_match": None,  # This is the final
                    "result": None
                }
            ]
        }
    ]
}
"""
```

### Example 2: 5 Teams With Byes, Single Set, First to 4 Games

```python
config = {
    "teams": [
        {"team_id": 1, "team_name": "Alpha", "player_1": "John", "player_2": "Mike"},
        {"team_id": 2, "team_name": "Beta", "player_1": "Sarah", "player_2": "Emma"},
        {"team_id": 3, "team_name": "Gamma", "player_1": "David", "player_2": "James"},
        {"team_id": 4, "team_name": "Delta", "player_1": "Lisa", "player_2": "Anna"},
        {"team_id": 5, "team_name": "Epsilon", "player_1": "Tom", "player_2": "Jerry"}
    ],
    "seeded": True,
    "sets_per_match": 1,  # Single set
    "games_format": "first_to_4"  # Fast format
}

bracket = generate_knockout_bracket(config["teams"], config["seeded"], 
                                    config["sets_per_match"], config["games_format"])

"""
OUTPUT:
{
    "tournament_type": "knockout",
    "bracket_size": 8,
    "num_teams": 5,
    "num_byes": 3,
    "total_stages": 3,
    "total_matches": 7,  # Including bye "matches"
    "match_config": {
        "sets_per_match": 1,
        "games_format": "first_to_4",
        "win_condition": "First to 4 games wins"
    },
    "stages": [
        {
            "stage_number": 1,
            "stage_name": "Quarter-Finals",
            "num_matches": 4,
            "matches": [
                {
                    "match_id": 1,
                    "match_label": "Quarter-Finals - Match 1",
                    "team_1": {"team_id": 1, "team_name": "Alpha", ...},
                    "team_2": None,  # BYE
                    "is_bye": True,
                    "status": "completed",
                    "winner": {"team_id": 1, "team_name": "Alpha", ...},
                    "feeds_into_match": 5
                },
                {
                    "match_id": 2,
                    "match_label": "Quarter-Finals - Match 2",
                    "team_1": {"team_id": 4, "team_name": "Delta", ...},
                    "team_2": {"team_id": 5, "team_name": "Epsilon", ...},
                    "is_bye": False,
                    "status": "scheduled",
                    "feeds_into_match": 5
                },
                {
                    "match_id": 3,
                    "match_label": "Quarter-Finals - Match 3",
                    "team_1": {"team_id": 2, "team_name": "Beta", ...},
                    "team_2": None,  # BYE
                    "is_bye": True,
                    "status": "completed",
                    "winner": {"team_id": 2, "team_name": "Beta", ...},
                    "feeds_into_match": 6
                },
                {
                    "match_id": 4,
                    "match_label": "Quarter-Finals - Match 4",
                    "team_1": {"team_id": 3, "team_name": "Gamma", ...},
                    "team_2": None,  # BYE
                    "is_bye": True,
                    "status": "completed",
                    "winner": {"team_id": 3, "team_name": "Gamma", ...},
                    "feeds_into_match": 6
                }
            ]
        },
        {
            "stage_number": 2,
            "stage_name": "Semi-Finals",
            "num_matches": 2,
            "matches": [
                {
                    "match_id": 5,
                    "match_label": "Semi-Finals - Match 1",
                    "team_1": {"team_id": 1, "team_name": "Alpha", ...},  # Auto-advanced
                    "team_2": None,  # Waiting for winner of match 2
                    "status": "pending",
                    "depends_on": [1, 2],
                    "feeds_into_match": 7
                },
                {
                    "match_id": 6,
                    "match_label": "Semi-Finals - Match 2",
                    "team_1": {"team_id": 2, "team_name": "Beta", ...},  # Auto-advanced
                    "team_2": {"team_id": 3, "team_name": "Gamma", ...},  # Auto-advanced
                    "status": "scheduled",  # Both teams ready!
                    "depends_on": [3, 4],
                    "feeds_into_match": 7
                }
            ]
        },
        {
            "stage_number": 3,
            "stage_name": "Final",
            "num_matches": 1,
            "matches": [
                {
                    "match_id": 7,
                    "match_label": "Final",
                    "team_1": None,
                    "team_2": None,
                    "status": "pending",
                    "depends_on": [5, 6],
                    "feeds_into_match": None
                }
            ]
        }
    ]
}
"""
```

---

# PHASE 3: Group Stage + Knockout (Mixed Format)

## Overview

This tournament type combines both Round Robin and Knockout formats. Teams are divided into groups where they play round robin, then top teams from each group advance to a knockout stage.

---

## Core Algorithm: Mixed Tournament Generator

### Pseudocode

```python
def generate_group_knockout_tournament(teams, sets_per_match=3, games_format="first_to_6", 
                                       teams_per_group=4, teams_advance_per_group=2):
    """
    Generate group stage followed by knockout tournament
  
    Args:
        teams: List of team objects
        sets_per_match: Number of sets per match
        games_format: Games format configuration
        teams_per_group: Number of teams in each group (default 4)
        teams_advance_per_group: Top N teams advance from each group (default 2)
  
    Returns:
        Dictionary with both group stage and knockout stage
    """
  
    num_teams = len(teams)
  
    # Validation
    if num_teams < 8:
        raise ValueError("Group + Knockout requires minimum 8 teams")
  
    if num_teams % teams_per_group != 0:
        raise ValueError(f"Number of teams must be divisible by {teams_per_group}")
  
    num_groups = num_teams // teams_per_group
  
    # Phase 1: Divide teams into groups
    groups = divide_into_groups(teams, teams_per_group)
  
    # Phase 2: Generate round robin for each group
    group_stage = []
  
    for group_index, group_teams in enumerate(groups):
        group_letter = chr(65 + group_index)  # A, B, C, D...
      
        # Generate round robin for this group
        group_schedule = generate_round_robin(
            teams=group_teams,
            double_round=False  # Single round robin for groups
        )
      
        # Add group identifier to all matches
        for round_data in group_schedule["rounds"]:
            round_data["group"] = f"Group {group_letter}"
            for match in round_data["matches"]:
                match["group"] = f"Group {group_letter}"
      
        group_stage.append({
            "group_name": f"Group {group_letter}",
            "group_letter": group_letter,
            "teams": group_teams,
            "schedule": group_schedule,
            "standings": None  # Will be filled after matches
        })
  
    # Phase 3: Placeholder for qualified teams
    # (Will be filled after group stage completes)
    qualified_teams_placeholder = []
    for group_index in range(num_groups):
        group_letter = chr(65 + group_index)
        for position in range(1, teams_advance_per_group + 1):
            qualified_teams_placeholder.append({
                "from_group": f"Group {group_letter}",
                "position": position,
                "team": None  # Will be filled after group stage
            })
  
    # Phase 4: Generate knockout bracket structure
    num_qualified = num_groups * teams_advance_per_group
  
    knockout_bracket = generate_knockout_bracket(
        teams=[None] * num_qualified,  # Placeholders
        seeded=True,
        sets_per_match=sets_per_match,
        games_format=games_format
    )
  
    # Set proper match labels for knockout with group references
    knockout_bracket = label_knockout_with_groups(
        knockout_bracket,
        num_groups,
        teams_advance_per_group
    )
  
    return {
        "tournament_type": "group_knockout",
        "num_teams": num_teams,
        "num_groups": num_groups,
        "teams_per_group": teams_per_group,
        "teams_advance_per_group": teams_advance_per_group,
        "num_qualified_teams": num_qualified,
        "match_config": {
            "sets_per_match": sets_per_match,
            "games_format": games_format
        },
        "phases": {
            "group_stage": {
                "total_rounds": group_stage[0]["schedule"]["total_rounds"],
                "total_matches": sum(g["schedule"]["total_matches"] for g in group_stage),
                "groups": group_stage
            },
            "knockout_stage": knockout_bracket
        },
        "total_matches": (
            sum(g["schedule"]["total_matches"] for g in group_stage) +
            knockout_bracket["total_matches"]
        )
    }


def divide_into_groups(teams, teams_per_group):
    """
    Divide teams into balanced groups
    Can use seeding or random distribution
    """
    groups = []
  
    # Option 1: Snake draft (balanced seeding)
    # Sort teams by seed
    sorted_teams = sorted(teams, key=lambda x: x.get("seed_rank", x["team_id"]))
  
    num_groups = len(teams) // teams_per_group
    groups = [[] for _ in range(num_groups)]
  
    # Distribute using snake pattern
    for i, team in enumerate(sorted_teams):
        group_index = i % num_groups
        if (i // num_groups) % 2 == 1:
            # Reverse direction for snake
            group_index = num_groups - 1 - group_index
        groups[group_index].append(team)
  
    return groups


def label_knockout_with_groups(knockout_bracket, num_groups, teams_per_group):
    """
    Update knockout bracket match labels to reference group positions
    Example: "Winner Group A" vs "Runner-up Group B"
    """
  
    # For first stage matches, add group references
    first_stage = knockout_bracket["stages"][0]
  
    position_labels = ["Winner", "Runner-up", "3rd Place", "4th Place"]
  
    # Standard seeding: A1 vs B2, A2 vs B1, etc.
    # This depends on number of groups
  
    if num_groups == 2:
        # Simple: A1 vs B2, A2 vs B1
        matchups = [
            ("A", 1, "B", 2),
            ("B", 1, "A", 2)
        ]
    elif num_groups == 4:
        # 8 teams: A1 vs D2, D1 vs A2, B1 vs C2, C1 vs B2
        matchups = [
            ("A", 1, "D", 2),
            ("D", 1, "A", 2),
            ("B", 1, "C", 2),
            ("C", 1, "B", 2)
        ]
    else:
        # Generate standard pattern
        matchups = generate_group_matchups(num_groups, teams_per_group)
  
    for i, match in enumerate(first_stage["matches"]):
        if i < len(matchups):
            g1, p1, g2, p2 = matchups[i]
            match["team_1_reference"] = f"Group {g1} - {position_labels[p1-1]}"
            match["team_2_reference"] = f"Group {g2} - {position_labels[p2-1]}"
            match["match_label"] = f"{match['stage']} - Match {i+1}: {match['team_1_reference']} vs {match['team_2_reference']}"
  
    return knockout_bracket


def advance_teams_from_groups(tournament):
    """
    After group stage completes, determine qualified teams and populate knockout
  
    Args:
        tournament: Full tournament object with completed group stage
  
    Returns:
        Updated tournament with knockout bracket populated
    """
  
    qualified_teams = []
  
    # Get top teams from each group
    for group in tournament["phases"]["group_stage"]["groups"]:
        # Calculate standings for this group
        standings = calculate_round_robin_standings(
            teams=group["teams"],
            matches=get_all_matches_from_rounds(group["schedule"]["rounds"])
        )
      
        group["standings"] = standings
      
        # Take top N teams
        num_advance = tournament["teams_advance_per_group"]
        for i in range(num_advance):
            qualified_team = standings[i]
            qualified_team["qualified_from_group"] = group["group_name"]
            qualified_team["qualified_position"] = i + 1
            qualified_teams.append(qualified_team)
  
    # Now populate knockout bracket with qualified teams
    knockout = tournament["phases"]["knockout_stage"]
    first_stage = knockout["stages"][0]
  
    # Map qualified teams to bracket positions based on seeding
    bracket_positions = map_groups_to_bracket_positions(
        qualified_teams,
        tournament["num_groups"],
        tournament["teams_advance_per_group"]
    )
  
    for match in first_stage["matches"]:
        if "team_1_reference" in match:
            # Find corresponding qualified team
            team_1 = find_team_by_reference(match["team_1_reference"], qualified_teams)
            team_2 = find_team_by_reference(match["team_2_reference"], qualified_teams)
          
            match["team_1"] = team_1
            match["team_2"] = team_2
            match["status"] = "scheduled"
  
    return tournament


def get_all_matches_from_rounds(rounds):
    """
    Extract all matches from round objects
    """
    all_matches = []
    for round_data in rounds:
        all_matches.extend(round_data["matches"])
    return all_matches
```

---

## Complete Example: 16 Teams, 4 Groups, Best of 3 Sets

```python
config = {
    "teams": [
        {"team_id": 1, "team_name": "Arsenal", "seed_rank": 1, "player_1": "Ali", "player_2": "Omar"},
        {"team_id": 2, "team_name": "Barcelona", "seed_rank": 2, "player_1": "Sara", "player_2": "Layla"},
        {"team_id": 3, "team_name": "Chelsea", "seed_rank": 3, "player_1": "Ahmed", "player_2": "Khaled"},
        {"team_id": 4, "team_name": "Dortmund", "seed_rank": 4, "player_1": "Fatma", "player_2": "Nour"},
        {"team_id": 5, "team_name": "Everton", "seed_rank": 5, "player_1": "Hassan", "player_2": "Youssef"},
        {"team_id": 6, "team_name": "Frankfurt", "seed_rank": 6, "player_1": "Mona", "player_2": "Dina"},
        {"team_id": 7, "team_name": "Galatasaray", "seed_rank": 7, "player_1": "Karim", "player_2": "Tarek"},
        {"team_id": 8, "team_name": "Hamburg", "seed_rank": 8, "player_1": "Hana", "player_2": "Aya"},
        {"team_id": 9, "team_name": "Inter", "seed_rank": 9, "player_1": "Ziad", "player_2": "Mahmoud"},
        {"team_id": 10, "team_name": "Juventus", "seed_rank": 10, "player_1": "Nada", "player_2": "Salma"},
        {"team_id": 11, "team_name": "Kaiserslautern", "seed_rank": 11, "player_1": "Amr", "player_2": "Sherif"},
        {"team_id": 12, "team_name": "Liverpool", "seed_rank": 12, "player_1": "Yasmine", "player_2": "Mariam"},
        {"team_id": 13, "team_name": "Milan", "seed_rank": 13, "player_1": "Adel", "player_2": "Samy"},
        {"team_id": 14, "team_name": "Napoli", "seed_rank": 14, "player_1": "Rana", "player_2": "Noura"},
        {"team_id": 15, "team_name": "Olympique", "seed_rank": 15, "player_1": "Walid", "player_2": "Eslam"},
        {"team_id": 16, "team_name": "PSG", "seed_rank": 16, "player_1": "Lina", "player_2": "Maya"}
    ],
    "sets_per_match": 3,
    "games_format": "first_to_6",
    "teams_per_group": 4,
    "teams_advance_per_group": 2
}

tournament = generate_group_knockout_tournament(
    config["teams"],
    config["sets_per_match"],
    config["games_format"],
    config["teams_per_group"],
    config["teams_advance_per_group"]
)

"""
OUTPUT STRUCTURE:
{
    "tournament_type": "group_knockout",
    "num_teams": 16,
    "num_groups": 4,
    "teams_per_group": 4,
    "teams_advance_per_group": 2,
    "num_qualified_teams": 8,
    "match_config": {
        "sets_per_match": 3,
        "games_format": "first_to_6"
    },
    "phases": {
        "group_stage": {
            "total_rounds": 3,
            "total_matches": 24,  # 6 matches per group × 4 groups
            "groups": [
                {
                    "group_name": "Group A",
                    "group_letter": "A",
                    "teams": [
                        {"team_id": 1, "team_name": "Arsenal", ...},
                        {"team_id": 8, "team_name": "Hamburg", ...},
                        {"team_id": 9, "team_name": "Inter", ...},
                        {"team_id": 16, "team_name": "PSG", ...}
                    ],
                    "schedule": {
                        "tournament_type": "round_robin",
                        "format": "single",
                        "total_rounds": 3,
                        "total_matches": 6,
                        "rounds": [
                            {
                                "round_number": 1,
                                "round_name": "Round 1",
                                "group": "Group A",
                                "matches": [
                                    {
                                        "match_id": 1,
                                        "group": "Group A",
                                        "team_home": {"team_id": 1, "team_name": "Arsenal", ...},
                                        "team_away": {"team_id": 16, "team_name": "PSG", ...}
                                    },
                                    {
                                        "match_id": 2,
                                        "group": "Group A",
                                        "team_home": {"team_id": 8, "team_name": "Hamburg", ...},
                                        "team_away": {"team_id": 9, "team_name": "Inter", ...}
                                    }
                                ]
                            },
                            {
                                "round_number": 2,
                                "round_name": "Round 2",
                                "group": "Group A",
                                "matches": [...]
                            },
                            {
                                "round_number": 3,
                                "round_name": "Round 3",
                                "group": "Group A",
                                "matches": [...]
                            }
                        ]
                    },
                    "standings": null  # Will be populated after matches
                },
                {
                    "group_name": "Group B",
                    "group_letter": "B",
                    "teams": [
                        {"team_id": 2, "team_name": "Barcelona", ...},
                        {"team_id": 7, "team_name": "Galatasaray", ...},
                        {"team_id": 10, "team_name": "Juventus", ...},
                        {"team_id": 15, "team_name": "Olympique", ...}
                    ],
                    "schedule": {...},  # Similar structure
                    "standings": null
                },
                {
                    "group_name": "Group C",
                    "group_letter": "C",
                    "teams": [
                        {"team_id": 3, "team_name": "Chelsea", ...},
                        {"team_id": 6, "team_name": "Frankfurt", ...},
                        {"team_id": 11, "team_name": "Kaiserslautern", ...},
                        {"team_id": 14, "team_name": "Napoli", ...}
                    ],
                    "schedule": {...},
                    "standings": null
                },
                {
                    "group_name": "Group D",
                    "group_letter": "D",
                    "teams": [
                        {"team_id": 4, "team_name": "Dortmund", ...},
                        {"team_id": 5, "team_name": "Everton", ...},
                        {"team_id": 12, "team_name": "Liverpool", ...},
                        {"team_id": 13, "team_name": "Milan", ...}
                    ],
                    "schedule": {...},
                    "standings": null
                }
            ]
        },
        "knockout_stage": {
            "tournament_type": "knockout",
            "bracket_size": 8,
            "num_teams": 8,
            "num_byes": 0,
            "total_stages": 3,
            "total_matches": 7,
            "stages": [
                {
                    "stage_number": 1,
                    "stage_name": "Quarter-Finals",
                    "num_matches": 4,
                    "matches": [
                        {
                            "match_id": 25,  # Continues from group stage
                            "stage": "Quarter-Finals",
                            "match_label": "Quarter-Finals - Match 1: Group A - Winner vs Group D - Runner-up",
                            "team_1": null,  # Will be Group A winner
                            "team_2": null,  # Will be Group D runner-up
                            "team_1_reference": "Group A - Winner",
                            "team_2_reference": "Group D - Runner-up",
                            "status": "pending",
                            "feeds_into_match": 29
                        },
                        {
                            "match_id": 26,
                            "match_label": "Quarter-Finals - Match 2: Group D - Winner vs Group A - Runner-up",
                            "team_1_reference": "Group D - Winner",
                            "team_2_reference": "Group A - Runner-up",
                            "feeds_into_match": 29
                        },
                        {
                            "match_id": 27,
                            "match_label": "Quarter-Finals - Match 3: Group B - Winner vs Group C - Runner-up",
                            "team_1_reference": "Group B - Winner",
                            "team_2_reference": "Group C - Runner-up",
                            "feeds_into_match": 30
                        },
                        {
                            "match_id": 28,
                            "match_label": "Quarter-Finals - Match 4: Group C - Winner vs Group B - Runner-up",
                            "team_1_reference": "Group C - Winner",
                            "team_2_reference": "Group B - Runner-up",
                            "feeds_into_match": 30
                        }
                    ]
                },
                {
                    "stage_number": 2,
                    "stage_name": "Semi-Finals",
                    "num_matches": 2,
                    "matches": [
                        {
                            "match_id": 29,
                            "stage": "Semi-Finals",
                            "match_label": "Semi-Finals - Match 1",
                            "team_1": null,
                            "team_2": null,
                            "depends_on": [25, 26],
                            "feeds_into_match": 31
                        },
                        {
                            "match_id": 30,
                            "match_label": "Semi-Finals - Match 2",
                            "team_1": null,
                            "team_2": null,
                            "depends_on": [27, 28],
                            "feeds_into_match": 31
                        }
                    ]
                },
                {
                    "stage_number": 3,
                    "stage_name": "Final",
                    "num_matches": 1,
                    "matches": [
                        {
                            "match_id": 31,
                            "stage": "Final",
                            "match_label": "Final",
                            "team_1": null,
                            "team_2": null,
                            "depends_on": [29, 30],
                            "feeds_into_match": null
                        }
                    ]
                }
            ]
        }
    },
    "total_matches": 31  # 24 group + 7 knockout
}
"""
```

---

# PHASE 4: Implementation Notes for AI Coder (Windsurf)

## Database Schema Recommendations

```sql
-- Tournaments table
CREATE TABLE tournaments (
    tournament_id INTEGER PRIMARY KEY AUTOINCREMENT,
    tournament_code VARCHAR(9) UNIQUE NOT NULL,  -- 8 digits + hyphen
    tournament_name VARCHAR(100) NOT NULL,
    description_en TEXT,
    description_ar TEXT,
    tournament_type VARCHAR(20) NOT NULL,  -- round_robin, knockout, group_knockout
    num_teams INTEGER NOT NULL,
    sets_per_match INTEGER NOT NULL,
    games_format VARCHAR(20) NOT NULL,
    mixed_format_config JSON,
    status VARCHAR(20) DEFAULT 'draft',  -- draft, active, completed
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by INTEGER,
    FOREIGN KEY (created_by) REFERENCES users(user_id)
);

-- Teams table
CREATE TABLE teams (
    team_id INTEGER PRIMARY KEY AUTOINCREMENT,
    tournament_id INTEGER NOT NULL,
    team_name VARCHAR(50) NOT NULL,
    player_1_name VARCHAR(50) NOT NULL,
    player_2_name VARCHAR(50) NOT NULL,
    seed_rank INTEGER,
    FOREIGN KEY (tournament_id) REFERENCES tournaments(tournament_id)
);

-- Matches table
CREATE TABLE matches (
    match_id INTEGER PRIMARY KEY AUTOINCREMENT,
    tournament_id INTEGER NOT NULL,
    match_number INTEGER NOT NULL,
    stage VARCHAR(50),  -- For knockout: "Quarter-Finals", "Semi-Finals", etc.
    round_number INTEGER,  -- For round robin
    group_name VARCHAR(10),  -- For group stage: "Group A", "Group B", etc.
    phase VARCHAR(20),  -- "first_half", "second_half", "knockout"
    team_home_id INTEGER,
    team_away_id INTEGER,
    is_bye BOOLEAN DEFAULT FALSE,
    status VARCHAR(20) DEFAULT 'scheduled',  -- scheduled, in_progress, completed, pending
    depends_on_match_1 INTEGER,  -- For knockout
    depends_on_match_2 INTEGER,  -- For knockout
    feeds_into_match INTEGER,  -- For knockout
    scheduled_date TIMESTAMP,
    completed_at TIMESTAMP,
    FOREIGN KEY (tournament_id) REFERENCES tournaments(tournament_id),
    FOREIGN KEY (team_home_id) REFERENCES teams(team_id),
    FOREIGN KEY (team_away_id) REFERENCES teams(team_id)
);

-- Match results table
CREATE TABLE match_results (
    result_id INTEGER PRIMARY KEY AUTOINCREMENT,
    match_id INTEGER NOT NULL UNIQUE,
    winner_team_id INTEGER,
    sets_won_home INTEGER NOT NULL,
    sets_won_away INTEGER NOT NULL,
    total_games_home INTEGER NOT NULL,
    total_games_away INTEGER NOT NULL,
    duration_minutes INTEGER,
    FOREIGN KEY (match_id) REFERENCES matches(match_id),
    FOREIGN KEY (winner_team_id) REFERENCES teams(team_id)
);

-- Set results table
CREATE TABLE set_results (
    set_id INTEGER PRIMARY KEY AUTOINCREMENT,
    match_id INTEGER NOT NULL,
    set_number INTEGER NOT NULL,
    games_home INTEGER NOT NULL,
    games_away INTEGER NOT NULL,
    tiebreak_score VARCHAR(10),  -- "7-5" if applicable
    duration_minutes INTEGER,
    FOREIGN KEY (match_id) REFERENCES matches(match_id)
);

-- Standings table (for round robin and group stages)
CREATE TABLE standings (
    standing_id INTEGER PRIMARY KEY AUTOINCREMENT,
    tournament_id INTEGER NOT NULL,
    group_name VARCHAR(10),  -- NULL for pure round robin
    team_id INTEGER NOT NULL,
    rank INTEGER,
    matches_played INTEGER DEFAULT 0,
    matches_won INTEGER DEFAULT 0,
    matches_drawn INTEGER DEFAULT 0,
    matches_lost INTEGER DEFAULT 0,
    sets_won INTEGER DEFAULT 0,
    sets_lost INTEGER DEFAULT 0,
    games_won INTEGER DEFAULT 0,
    games_lost INTEGER DEFAULT 0,
    points INTEGER DEFAULT 0,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (tournament_id) REFERENCES tournaments(tournament_id),
    FOREIGN KEY (team_id) REFERENCES teams(team_id)
);
```

---

## Online/Offline Sync Implementation

**IMPORTANT FOR AI CODER:**

The tournament system should work **exactly like the mixer tournament** you've already implemented. Key points:

1. **8-Digit Tournament Code**: Generate and display 8-digit code (format: XXXX-XXXX)
2. **Offline Mode**: Allow tournament creation and match recording offline
3. **Online Sync**: When online, sync all data to Firebase/backend
4. **Join by Code**: Users can join tournament using the 8-digit code
5. **Real-time Updates**: Live match score updates for all participants
6. **Conflict Resolution**: Handle offline edits when syncing

```python
# Pseudocode for sync logic (same as mixer)
def sync_tournament_data():
    """
    Sync local tournament data with online database
    """
    local_tournaments = get_local_tournaments(modified_since_last_sync=True)
  
    for tournament in local_tournaments:
        try:
            # Check if tournament exists online
            online_version = fetch_tournament_by_code(tournament.code)
          
            if online_version is None:
                # Create new tournament online
                create_online_tournament(tournament)
            else:
                # Merge changes
                merged = merge_tournament_changes(local=tournament, online=online_version)
                update_online_tournament(merged)
                update_local_tournament(merged)
          
            # Mark as synced
            mark_tournament_synced(tournament.id)
          
        except NetworkError:
            # Keep local version, retry later
            continue
```

---

## UI/UX Flow for Tournament Management

### 1. Tournament List Screen

```
┌─────────────────────────────────────────────────────────┐
│  My Tournaments                          [+ Create New]  │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │ Summer Championship 2025                        │    │
│  │ Round Robin • 8 Teams • In Progress            │    │
│  │ Code: A7K9-M3P2 │ 12/28 matches completed      │    │
│  │ [View] [Manage Matches] [Standings]            │    │
│  └────────────────────────────────────────────────┘    │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │ Winter Cup 2025                                 │    │
│  │ Knockout • 16 Teams • Scheduled                │    │
│  │ Code: B2QW-7N8X │ Starts Jan 15                │    │
│  │ [View] [Manage Matches] [Bracket]              │    │
│  └────────────────────────────────────────────────┘    │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

### 2. Match Recording Screen

```
┌─────────────────────────────────────────────────────────┐
│  ← Back to Tournament                                    │
├─────────────────────────────────────────────────────────┤
│  Quarter-Finals - Match 1                               │
│                                                          │
│  ┌──────────────────────┐  VS  ┌──────────────────────┐│
│  │   Warriors           │       │   Champions          ││
│  │   Ali & Omar         │       │   Sara & Layla       ││
│  └──────────────────────┘       └──────────────────────┘│
│                                                          │
│  SET 1                                                   │
│  ┌────────┐ Games ┌────────┐                           │
│  │   6    │       │   4    │                            │
│  └────────┘       └────────┘                            │
│                                                          │
│  SET 2                                                   │
│  ┌────────┐ Games ┌────────┐                           │
│  │   6    │       │   2    │                            │
│  └────────┘       └────────┘                            │
│                                                          │
│  SET 3                                                   │
│  ┌────────┐ Games ┌────────┐                           │
│  │   -    │       │   -    │                            │
│  └────────┘       └────────┘                            │
│                                                          │
│  Winner: Warriors (2-0)                                 │
│                                                          │
│  [Save Result] [Cancel]                                 │
└─────────────────────────────────────────────────────────┘
```

### 3. Standings View (Round Robin)

```
┌─────────────────────────────────────────────────────────┐
│  Tournament Standings - Group A                          │
├──────┬─────────────┬────┬────┬────┬────┬────┬─────────┤
│ Rank │ Team        │ MP │ W  │ D  │ L  │ GW │ Points  │
├──────┼─────────────┼────┼────┼────┼────┼────┼─────────┤
│  1   │ Warriors    │ 3  │ 3  │ 0  │ 0  │ 18 │   9     │
│  2   │ Champions   │ 3  │ 2  │ 0  │ 1  │ 15 │   6     │
│  3   │ Titans      │ 3  │ 1  │ 0  │ 2  │ 12 │   3     │
│  4   │ Legends     │ 3  │ 0  │ 0  │ 3  │  8 │   0     │
└──────┴─────────────┴────┴────┴────┴────┴────┴─────────┘

MP = Matches Played
W = Wins, D = Draws, L = Losses
GW = Games Won
```

### 4. Bracket View (Knockout)

```
┌─────────────────────────────────────────────────────────┐
│  Tournament Bracket                                      │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  Quarter-Finals    Semi-Finals         Final            │
│                                                          │
│  Warriors     ─┐                                        │
│               ├─ Warriors ─┐                           │
│  Champions    ─┘           │                            │
│                            ├─ Warriors ─┐              │
│  Titans       ─┐           │            │               │
│               ├─ Titans  ──┘            │               │
│  Legends      ─┘                        │               │
│                                         ├─ CHAMPION     │
│  Heroes       ─┐                        │               │
│               ├─ Heroes  ──┐            │               │
│  Fighters     ─┘           │            │               │
│                            ├─ Strikers ─┘              │
│  Strikers     ─┐           │                            │
│               ├─ Strikers ─┘                           │
│  Blazers      ─┘                                        │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

---

## Testing Checklist

```python
# Unit tests to implement

def test_round_robin_generation():
    """Test round robin schedule generation"""
    # Test with 4, 6, 8, 10 teams
    # Verify each team plays every other team
    # Verify balanced rounds
    # Test double round robin
    pass

def test_knockout_bracket():
    """Test knockout bracket generation"""
    # Test perfect brackets (4, 8, 16, 32)
    # Test brackets with byes (5, 6, 7, 9, 10, 12)
    # Verify seeding correctness
    # Test winner progression
    pass

def test_group_knockout():
    """Test group + knockout generation"""
    # Test 8, 12, 16, 20 teams
    # Verify group divisions
    # Verify qualification logic
    # Test bracket population after groups
    pass

def test_match_result_recording():
    """Test match result recording"""
    # Test different set formats (1, 3, 5)
    # Test different game formats
    # Verify winner determination
    # Test standings calculation
    pass

def test_standings_calculation():
    """Test standings calculation"""
    # Test points calculation
    # Test tie-breaking
    # Test head-to-head
    # Test goal difference
    pass

def test_tournament_code_generation():
    """Test unique 8-digit code generation"""
    # Generate 1000 codes, verify uniqueness
    # Verify format (XXXX-XXXX)
    # Verify uppercase and numbers only
    pass

def test_offline_sync():
    """Test offline/online sync"""
    # Create tournament offline
    # Sync when online
    # Test conflict resolution
    # Test real-time updates
    pass
```

---

## Summary for AI Coder

**Dear Windsurf AI Agent:**

This is a comprehensive implementation guide for a Padel tournament management system. Here are the key points:

1. **Three Tournament Types**:
   - Round Robin (all play all)
   - Knockout (single elimination)
   - Group + Knockout (mixed)
2. **Two Core Functions**:
   - `generate_round_robin()` - handles round robin scheduling
   - `generate_knockout_bracket()` - handles elimination brackets
   - Group+Knockout uses both functions
3. **Match Configuration**:
   - Sets per match: 1, 3, or 5
   - Games format: first_to_4, first_to_6, best_of_3, best_of_5, or mixed
   - Track games won/lost for statistics
4. **8-Digit Tournament Code**:
   - Format: XXXX-XXXX (not 6 digits like mixer)
   - Unique, uppercase letters + numbers
   - Used for joining and syncing
5. **Online/Offline**:
   - Implement exactly like mixer tournament
   - Local storage with sync capability
   - Real-time updates when online
6. **UI Considerations**:
   - Arabic text must have `dir="rtl"`
   - Default team/player names if user leaves blank
   - Clear explanations for each tournament type
   - Visual bracket display for knockouts
   - Standings table for round robin
7. **Data Persistence**:
   - Use provided database schema
   - Store complete match results (sets \& games)
   - Calculate and cache standings
   - Track match dependencies for knockouts
8. **Validation**:
   - Enforce team count rules per tournament type
   - Validate match results before saving
   - Check dependencies before enabling knockout matches

### Note: the online/offline part will be the same as the mixer tournament but with 8-digit code instead of 6, but the part where there's no password means any joiner will be an editor and a password means there are both viewers and editors it the same

Please implement this system with attention to the order of matches, proper seeding, and maintaining data integrity across online/offline modes. The pseudocode provided should give you clear logic for all core functions.

Good luck with the implementation! 🎾
