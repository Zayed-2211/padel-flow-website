# Theme Softcoding Implementation Plan

## Overview
Fix 155+ hardcoded theme values across 15 files to properly support dark/light mode.

## Change Pattern
| Find | Replace With |
|------|--------------|
| `AppTheme.cardDark` | `AppTheme.getCard(context)` |
| `AppTheme.surfaceDark` | `AppTheme.getSurface(context)` |
| `AppTheme.textSecondary` | `AppTheme.getTextSecondary(context)` |
| `Colors.orange` | `AppTheme.warningAmber` |
| `Colors.blue` | `AppTheme.infoBlue` |

---

## Batch 1: team_detail_screen.dart (18 issues)
- [ ] Replace `cardDark` → `getCard(context)` (4 instances)
- [ ] Replace `surfaceDark` → `getSurface(context)` (5 instances)
- [ ] Replace `textSecondary` → `getTextSecondary(context)` (for colors, not static uses)
- [ ] Replace `Colors.orange` → `AppTheme.warningAmber` (3 instances)
- [ ] Replace `Colors.blue` → `AppTheme.infoBlue` (1 instance)
- [ ] **Test:** Hot restart, verify screen loads

---

## Batch 2: team_match_detail_screen.dart (15 issues)
- [ ] Replace `cardDark` → `getCard(context)` (6 instances)
- [ ] Replace `textSecondary` → `getTextSecondary(context)`
- [ ] Replace `Colors.orange` → `AppTheme.warningAmber` (3 instances)
- [ ] Replace `Colors.blue` → `AppTheme.infoBlue` (1 instance)
- [ ] **Test:** Hot restart, verify match detail screen

---

## Batch 3: team_tournament_setup_screen.dart (20 issues)
- [ ] Replace `cardDark` → `getCard(context)` (9 instances)
- [ ] Replace `surfaceDark` → `getSurface(context)` (10 instances)
- [ ] Replace `textSecondary` (5 instances)
- [ ] **Test:** Hot restart, verify setup screen

---

## Batch 4: team_tournament_screen.dart (10 issues)
- [ ] Replace `cardDark` → `getCard(context)` (1 instance)
- [ ] Replace `surfaceDark` → `getSurface(context)` (2 instances)
- [ ] Replace `textSecondary` (7 instances)
- [ ] Replace `Colors.orange` → `AppTheme.warningAmber` (1 instance)
- [ ] **Test:** Hot restart, verify tournament screen

---

## Batch 5: stage_detail_screen.dart (12 issues)
- [ ] Replace `cardDark` → `getCard(context)` (4 instances)
- [ ] Replace `surfaceDark` → `getSurface(context)` (5 instances)
- [ ] Replace `textSecondary` (10+ instances)
- [ ] **Test:** Hot restart, verify stage detail

---

## Batch 6: round_detail_screen.dart (4 issues)
- [ ] Replace `cardDark` → `getCard(context)` (1 instance)
- [ ] Replace `surfaceDark` → `getSurface(context)` (3 instances)
- [ ] **Test:** Hot restart, verify round detail

---

## Batch 7: group_detail_screen.dart (2 issues)
- [ ] Replace `cardDark` → `getCard(context)` (2 instances)
- [ ] **Test:** Hot restart, verify group detail

---

## Batch 8: live_mixer_screen.dart (3 issues)
- [ ] Replace `surfaceDark` → `getSurface(context)` (3 instances)
- [ ] **Test:** Hot restart, verify live mixer screen

---

## Batch 9: team_tournament_join_screen.dart (3 issues)
- [ ] Replace `textSecondary` (3 instances)
- [ ] **Test:** Hot restart, verify join screen

---

## Batch 10: settings_screen.dart + home_screen.dart (3 issues)
- [ ] settings_screen.dart: Fix conditional theme usage
- [ ] home_screen.dart: Fix login dialog gradient
- [ ] **Test:** Hot restart, verify home and settings

---

## Final Testing
- [ ] Navigate through all team tournament flows
- [ ] Toggle dark/light mode (if supported)
- [ ] Verify no styling regressions

---

## Progress Log
| Batch | Status | Notes |
|-------|--------|-------|
| 1 | ✅ Done | team_detail_screen.dart - 13 fixes |
| 2 | ✅ Done | team_match_detail_screen.dart - 10 fixes |
| 3 | ✅ Done | team_tournament_setup_screen.dart - 19 fixes |
| 4 | ✅ Done | team_tournament_screen.dart - 3 fixes |
| 5 | ✅ Done | stage_detail_screen.dart - 9 fixes |
| 6 | ✅ Done | round_detail_screen.dart - 4 fixes |
| 7 | ✅ Done | group_detail_screen.dart - 2 fixes |
| 8 | ✅ Done | live_mixer_screen.dart - 3 fixes |
| 9 | ⏭️ Skipped | team_tournament_join_screen.dart - textSecondary (static color, acceptable) |
| 10 | ⏭️ Skipped | settings/home - already use conditional isDark checks |

**Total: 63 hardcoded theme values fixed!**
