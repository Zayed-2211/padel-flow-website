# HomeScreen Documentation

**File:** `lib/screens/home_screen.dart`  
**Size:** 71KB (1884 lines)  
**Type:** StatefulWidget with WidgetsBindingObserver

---

## Overview

The main entry point of the app. Displays action buttons for creating/joining tournaments, user authentication, and sponsor carousel.

---

## Components

### Main Screen (`HomeScreen`)
- **AppBar:** Transparent with account button (left) and Pro/Settings icons (right)
- **Body:** Centered container with action tiles and sponsors section

### Nested Widgets
1. **`_LoginDialog`** - Email/password authentication dialog
2. **`_ProfileCompletionDialog`** - Google sign-in profile completion
3. **`_SponsorCarousel`** - Auto-scrolling sponsor display

---

## Functionality

### Session Management
- Validates session on startup and app resume
- Shows dialog if session invalidated by another device
- Uses `WidgetsBindingObserver` for lifecycle events

### Authentication
- Email/password sign in/up
- Google sign in with profile completion flow
- Password reset functionality
- Sign out

### Navigation
- Mixer Tournament → `MixerSetupScreen`
- Team Tournament → `TeamTournamentSetupScreen` (Pro/Admin only)
- Join Tournament → `JoinTournamentScreen`
- Tournament History → `TournamentHistoryScreen`
- Manage Sponsors → `SponsorManagementScreen` (Admin only)
- Profile → `ProfileScreen`
- Settings → `SettingsScreen`
- Pro Details → `ProDetailsScreen`

---

## Dependencies

### Services
- `AuthService` - Authentication operations
- `SponsorService` - Sponsor data stream

### Providers
- `ProProvider` - Pro subscription status

### Widgets
- `GradientDialog` - Base dialog styling
- `ProInfoDialog` - Pro subscription info

---

## Styles Analysis

### ✅ SOFTCODED (Using AppTheme)
| Element | AppTheme Usage |
|---------|---------------|
| Dialog background | `AppTheme.getCard(context)` |
| Text colors | `AppTheme.getTextPrimary(context)`, `AppTheme.getTextSecondary(context)` |
| Surface colors | `AppTheme.getSurface(context)` |
| Border colors | `AppTheme.getBorder(context)` |
| Primary accent | `AppTheme.primaryTeal` |
| Spacing | `AppTheme.spacingMedium`, `AppTheme.spacingLarge`, etc. |
| Border radius | `AppTheme.borderRadiusMedium`, `AppTheme.borderRadiusLarge` |
| Button gradients | `AppTheme.mixerGradientStart/End`, `AppTheme.teamGradientStart/End`, etc. |
| Snackbars | `AppTheme.showSuccess()`, `AppTheme.showError()`, `AppTheme.showInfo()` |

### ❌ HARDCODED (Need to be moved to AppTheme)

| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 152 | AppBar background | `Colors.transparent` | OK - intentional |
| 189 | Settings icon | `AppTheme.textSecondary` | ⚠️ Should use `getTextSecondary(context)` |
| 249 | Back icon | `Colors.white` | ⚠️ Should be theme-aware |
| 259-267 | Profile gradient | `Color(0xFF0F172A)`, `AppTheme.backgroundDark` | ⚠️ Hardcoded to dark mode |
| 318-319 | Admin badge gradient | `Color(0xFFFFD700)`, `Color(0xFFFFA500)` | Add to AppTheme as `adminGradientStart/End` |
| 375 | Account button teal opacity | `.withOpacity(0.2)` | OK |
| 407-413 | Text shadow | `Colors.black.withOpacity(0.3)` | Add `AppTheme.textShadow` |
| 430-435 | Admin badge gradient | Inline gradient | Use AppTheme constant |
| 657 | Page indicator inactive | `AppTheme.borderGray` | ⚠️ Should use `getBorder(context)` |
| 814 | Action tile icon | `AppTheme.textLight` | OK - on gradient background |
| 1039 | Dialog background | `Colors.transparent` | OK |
| 1052-1055 | Dialog gradient | Inline colors | Could be AppTheme method |
| 1252 | Password visibility icon | `AppTheme.textSecondary` | ⚠️ Should use `getTextSecondary(context)` |

### Font Sizes (Hardcoded)
| Line | Size | Usage |
|------|------|-------|
| 405 | `14` | Account button name |
| 444 | `9` | Admin badge text |
| 464 | `9` | Pro badge text |
| 510-514 | `16` | Sponsor section title |
| 611 | `14` | Empty sponsors text |
| 706 | `15` | Sponsor name |
| 729 | `12` | Sponsor summary |
| 765-769 | `9` | Promo badge |
| 819-821 | `16` | Action tile label |
| 1079 | `24` | Login dialog title |
| 1129 | `16` | Google sign-in button |
| 1154 | `13` | "or" divider text |
| 1307 | `16` | Submit button text |

**Recommendation:** Create AppTheme constants for these sizes or use existing ones.

---

## Potential Bugs/Issues

### 1. Theme Inconsistency in Profile Gradient
```dart
// Line 259-267 - Always uses dark colors
Container(
  decoration: const BoxDecoration(
    gradient: LinearGradient(
      colors: [
        Color(0xFF0F172A),  // Hardcoded dark
        AppTheme.backgroundDark,
      ],
    ),
  ),
)
```
**Fix:** Use `AppTheme.getBackground(context)` or create theme-aware gradient.

### 2. Deprecated `.withOpacity()` Usage
Multiple instances use `.withOpacity()` which is deprecated in newer Flutter versions.
**Fix:** Use `AppTheme.withOpacity(color, opacity)` helper.

### 3. Missing Error Handling in Sponsor Stream
Line 495-536 handles errors but could be more robust.

### 4. Potential Memory Leak
`_sponsorPageController` is disposed but `_autoScrollTimer` in `_SponsorCarousel` could leak if not properly cancelled.

---

## Connections

### Navigates To
- `MixerSetupScreen`
- `TeamTournamentSetupScreen`
- `JoinTournamentScreen`
- `TournamentHistoryScreen`
- `SponsorManagementScreen`
- `SponsorDetailScreen`
- `ProfileScreen`
- `SettingsScreen`
- `ProDetailsScreen`

### Uses Streams
- `_authService.authStateChanges` - Auth state
- `_sponsorService.getActiveSponsors()` - Sponsors list

---

## Recommendations

1. **Extract Login Dialog** to separate file (`widgets/dialogs/login_dialog.dart`)
2. **Extract Profile Completion Dialog** to separate file
3. **Create theme-aware gradient** for profile header
4. **Add AppTheme constants** for:
   - Admin badge gradient colors
   - Text shadow styles
   - Font sizes used in this screen
5. **Replace hardcoded colors** with theme-aware getters
6. **Consider splitting** this 1884-line file into smaller components

---

*Document created: January 9, 2026*
