# SettingsScreen Documentation

**File:** `lib/screens/settings_screen.dart`  
**Size:** 24KB (661 lines)  
**Type:** StatefulWidget

---

## Overview

App settings screen with profile access, subscription management, about info, and account deletion.

---

## Components

### Sections
1. **Profile** - Link to ProfileScreen (signed-in users only)
2. **Subscription** - Pro status card or upgrade option
3. **About** - Version, privacy policy, app info
4. **Account Management** - Delete account option (signed-in users only)

### Cards
- `_buildActionCard` - Clickable card with icon, title, subtitle
- `_buildInfoCard` - Display-only card with icon, title, value
- `_buildProSubscriptionCard` - Dynamic card based on subscription status

---

## Functionality

### Subscription Display
- **Admin:** Shield icon, "Admin Account" badge
- **Pro:** Stars icon, renewal info from RevenueCat
- **Free:** Crown icon, upgrade prompt

### Account Deletion
- Password confirmation dialog
- Calls `AuthService.deleteAccount()`
- Navigates to home on success

### External Links
- Privacy policy: `https://padel-flow.web.app/privacy_policy.html`

---

## Dependencies

### Services
- `AuthService` - Account deletion

### Providers
- `ThemeProvider` - Dark/light mode detection
- `ProProvider` - Subscription status

### External
- `purchases_flutter` - RevenueCat for subscription info
- `url_launcher` - Privacy policy link

---

## Styles Analysis

### ✅ SOFTCODED (Using AppTheme)
| Element | AppTheme Usage |
|---------|---------------|
| Spacing | `AppTheme.spacingMedium`, `AppTheme.spacingSmall`, `AppTheme.spacingLarge` |
| Border radius | `AppTheme.borderRadiusMedium`, `AppTheme.borderRadiusSmall` |
| Colors | `AppTheme.surfaceDark/Light`, `AppTheme.cardDark/Light` |
| Text colors | `AppTheme.textPrimary/Light`, `AppTheme.textSecondary/Light` |
| Border colors | `AppTheme.borderGray`, `AppTheme.borderLight` |
| Error color | `AppTheme.errorRed` |
| Primary color | `AppTheme.primaryTeal` |
| Premium gold | `AppTheme.premiumGold` |

### ❌ HARDCODED (Need to be moved to AppTheme)

| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 161 | Input decoration | `AppTheme.inputDecoration()` | ⚠️ Uses non-themed version |
| 200-207 | Success snackbar | Inline SnackBar | Use `AppTheme.showSuccess()` |
| 345-349 | Section header style | Inline TextStyle | Add to AppTheme |
| 493-499 | Admin badge | Inline styling | Use AppTheme badge style |
| 588-595 | Pro badge | Inline styling | Use AppTheme badge style |

### Font Sizes (Hardcoded)
| Line | Size | Usage |
|------|------|-------|
| 319 | `12` | Card subtitle |
| 346 | `16` | Section header |
| 467 | `16` | Admin title |
| 478 | `12` | Admin subtitle |
| 495 | `11` | Admin badge |
| 575 | `16` | Pro title |
| 590 | `10` | Pro badge |
| 607 | `12` | Renewal text |

**Recommendation:** Use `AppTheme.fontSizeSmall`, `AppTheme.fontSizeMedium`, `AppTheme.fontSizeBody`.

---

## Theme Handling

This screen has **good theme awareness** using `ThemeProvider`:

```dart
final isDark = context.watch<ThemeProvider>().isDarkMode(context);
```

Most colors are conditionally selected:
```dart
color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight
```

However, this pattern is verbose. **Recommendation:** Use AppTheme getters instead:
```dart
color: AppTheme.getSurface(context)
```

---

## Potential Bugs/Issues

### 1. Inconsistent Theme Detection
Uses both `context.watch<ThemeProvider>()` and `context.read<ThemeProvider>()`:
- Line 247: `context.read<ThemeProvider>()` (doesn't rebuild on change)
- Line 360: `context.watch<ThemeProvider>()` (rebuilds on change)

**Fix:** Use `context.watch` consistently or use `AppTheme.isDark(context)`.

### 2. Non-Themed Input Decoration
```dart
// Line 161
decoration: AppTheme.inputDecoration(...)
```
Uses legacy non-themed version.
**Fix:** Use `AppTheme.inputDecorationThemed(context, ...)`.

### 3. Manual Snackbar Instead of AppTheme Helper
```dart
// Line 200-207
ScaffoldMessenger.of(context).showSnackBar(
  const SnackBar(
    content: Text('Account deleted successfully'),
    backgroundColor: AppTheme.successGreen,
  ),
);
```
**Fix:** Use `AppTheme.showSuccess(context, 'Account deleted successfully')`.

### 4. Missing Error Handling for URL Launch
```dart
// Line 646-658
Future<void> _launchPrivacyPolicy() async {
  // Only catches general exception, could be more specific
}
```

### 5. Hardcoded Version Number
```dart
// Line 70
value: '1.0.0',
```
**Fix:** Get from package info or config file.

---

## Connections

### Navigates To
- `ProfileScreen` - My Profile card
- `ProDetailsScreen` - Subscription cards

### Navigates From
- `HomeScreen` - Settings icon

### External
- Privacy policy URL

---

## Recommendations

1. **Use AppTheme getters consistently:**
   ```dart
   // Instead of
   color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight
   // Use
   color: AppTheme.getSurface(context)
   ```

2. **Replace manual snackbar** with `AppTheme.showSuccess()`

3. **Use themed input decoration:**
   ```dart
   AppTheme.inputDecorationThemed(context, hint: 'Password', errorText: errorText)
   ```

4. **Add AppTheme constants** for badge styles:
   ```dart
   static BoxDecoration proBadgeDecoration() => BoxDecoration(
     color: primaryTeal,
     borderRadius: BorderRadius.circular(10),
   );
   ```

5. **Get version dynamically** from `package_info_plus`

6. **Standardize theme detection** - use `AppTheme.isDark(context)` everywhere

---

*Document created: January 9, 2026*
