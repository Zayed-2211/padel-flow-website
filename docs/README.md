# Padel Manager V2 - Documentation Index

This documentation covers the complete structure, styling, functionality, and recommendations for the Padel Manager Flutter application.

---

## Documentation Files

| # | Document | Description |
|---|----------|-------------|
| 00 | [App Architecture](./00_APP_ARCHITECTURE.md) | Project structure, navigation flow, data flow |
| 01 | [App Theme](./01_APP_THEME.md) | Complete AppTheme class documentation |
| 02 | [Home Screen](./screens/02_HOME_SCREEN.md) | Main entry screen |
| 03 | [Profile Screen](./screens/03_PROFILE_SCREEN.md) | User profile and stats |
| 04 | [Settings Screen](./screens/04_SETTINGS_SCREEN.md) | App settings |
| 05 | [Mixer Screens](./screens/05_MIXER_SCREENS.md) | All mixer tournament screens |
| 06 | [Team Tournament Screens](./screens/06_TEAM_TOURNAMENT_SCREENS.md) | All team tournament screens |
| 07 | [Detail Screens](./screens/07_DETAIL_SCREENS.md) | Group, Round, Stage, Team detail screens |
| 08 | [Widgets & Dialogs](./08_WIDGETS_AND_DIALOGS.md) | Reusable components |
| 09 | [Services & Models](./09_SERVICES_AND_MODELS.md) | Business logic and data models |
| 10 | [Style Inventory](./10_STYLE_INVENTORY.md) | Hardcoded vs softcoded analysis |

---

## Quick Reference

### Key Issues Summary

| Issue Type | Count | Priority |
|------------|-------|----------|
| Dark-only backgrounds | ~15 | Critical |
| Non-themed text colors | ~100+ | Critical |
| Non-themed input decorations | ~20 | High |
| Manual SnackBars | ~10 | High |
| Inline font sizes | ~200+ | Medium |
| Inline border radius | ~100+ | Medium |

### Files Needing Most Work

1. `team_tournament_setup_screen.dart` - Many inline styles
2. `match_edit_dialog.dart` - Dark-only colors
3. `match_results_dialog.dart` - Dark-only colors
4. `team_detail_screen.dart` - Dark-only background
5. `stage_detail_screen.dart` - Dark-only background
6. `group_card_widget.dart` - Dark-only colors

### Recommended Refactoring Order

1. **Phase 1** (Critical): Fix light mode support
   - Replace `backgroundDark`, `cardDark`, `surfaceDark` with getters
   - Replace `textPrimary`, `textSecondary`, `textLight` with getters

2. **Phase 2** (High): Input & Dialog consistency
   - Use `inputDecorationThemed(context)` everywhere
   - Replace manual SnackBars with AppTheme helpers

3. **Phase 3** (Medium): Style constants
   - Add missing font size constants
   - Replace inline values with constants

4. **Phase 4** (Low): Polish
   - Add theme-aware text style getters
   - Standardize opacity usage

---

## Architecture Overview

```
lib/
├── main.dart                 # App entry point
├── app_theme.dart            # Centralized styling
├── screens/                  # 26 screen files
│   ├── home_screen.dart
│   ├── profile_screen.dart
│   ├── settings_screen.dart
│   ├── mixer_*.dart          # Mixer tournament screens
│   ├── team_tournament_*.dart # Team tournament screens
│   └── *_detail_screen.dart  # Detail screens
├── widgets/                  # Reusable components
│   ├── *_dialog.dart         # Dialog components
│   └── *_widget.dart         # Card/display widgets
├── services/                 # 28 service files
│   ├── *_firebase_service.dart
│   ├── *_generator.dart
│   └── *_service.dart
├── models/                   # Data models
│   ├── team_tournament_models.dart
│   └── mixer_tournament_models.dart
└── providers/                # State management
    ├── pro_provider.dart
    └── theme_provider.dart
```

---

## Style System

### Current AppTheme Structure

```dart
class AppTheme {
  // Colors (static constants)
  static const Color primaryTeal = ...
  static const Color backgroundDark = ...
  
  // Theme-aware getters (use these!)
  static Color getBackground(BuildContext context) => ...
  static Color getTextPrimary(BuildContext context) => ...
  
  // Component styles
  static ButtonStyle primaryButton() => ...
  static InputDecoration inputDecorationThemed(context, ...) => ...
  
  // Status helpers
  static Color getMatchStatusColor(MatchStatus status) => ...
  static Widget buildMatchStatusBadge(MatchStatus status) => ...
}
```

### Usage Pattern

```dart
// ❌ Wrong (hardcoded to dark)
backgroundColor: AppTheme.backgroundDark,
color: AppTheme.textPrimary,

// ✅ Correct (theme-aware)
backgroundColor: AppTheme.getBackground(context),
color: AppTheme.getTextPrimary(context),
```

---

## Estimated Refactoring Effort

| Phase | Time Estimate |
|-------|---------------|
| Phase 1 (Critical) | 4-6 hours |
| Phase 2 (High) | 2-3 hours |
| Phase 3 (Medium) | 4-6 hours |
| Phase 4 (Low) | 2-4 hours |
| **Total** | **12-19 hours** |

---

## Next Steps

1. Review [Style Inventory](./10_STYLE_INVENTORY.md) for detailed fix list
2. Add missing constants to `app_theme.dart`
3. Start with Phase 1 critical fixes
4. Test light mode after each phase
5. Update documentation as changes are made

---

*Documentation created: January 9, 2026*
