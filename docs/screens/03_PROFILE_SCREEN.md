# ProfileScreen Documentation

**File:** `lib/screens/profile_screen.dart`  
**Size:** 21KB (478 lines)  
**Type:** StatefulWidget

---

## Overview

User profile screen displaying personal information, subscription status, usage statistics, and sign-out functionality.

---

## Components

### Main Sections
1. **Header** - Gradient background with name/email (clickable to edit)
2. **Subscription Card** - Shows plan type, usage stats, expiry info
3. **Sign Out Button** - Red outlined button at bottom

### Edit Profile Dialog
- Full name text field
- Birthdate picker
- Save changes button

---

## Functionality

### Profile Management
- Display user name and email
- Edit name and birthdate via dialog
- Load birthdate from Firestore

### Usage Statistics
- Count tournaments created this month
- Show remaining tournaments
- Display progress bar

### Subscription Info
- Admin: Shows "Unlimited" tournaments
- Pro: Shows expiry date/days left
- Free: Shows usage limits

---

## Dependencies

### Services
- `AuthService` - User data and authentication
- `Purchases` (RevenueCat) - Subscription info

### Providers
- `ProProvider` - Subscription status

### Widgets
- `GradientDialog` - Edit profile dialog

### External
- `cloud_firestore` - Birthdate storage
- `purchases_flutter` - RevenueCat SDK

---

## Styles Analysis

### ✅ SOFTCODED (Using AppTheme)
| Element | AppTheme Usage |
|---------|---------------|
| Background | `AppTheme.getBackground(context)` |
| Card color | `AppTheme.getCard(context)` |
| Surface color | `AppTheme.getSurface(context)` |
| Text colors | `AppTheme.getTextPrimary(context)`, `AppTheme.getTextSecondary(context)` |
| Border color | `AppTheme.getBorder(context)` |
| Primary accent | `AppTheme.primaryTeal` |
| Success/Error colors | `AppTheme.successGreen`, `AppTheme.errorRed` |
| Snackbars | `AppTheme.showSuccess()`, `AppTheme.showError()` |

### ❌ HARDCODED (Need to be moved to AppTheme)

| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 249 | Back icon | `Colors.white` | ⚠️ Should be theme-aware |
| 259-268 | Header gradient | `Color(0xFF0F172A)`, `AppTheme.backgroundDark` | ⚠️ Hardcoded to dark mode only |
| 294-298 | Name text style | `fontSize: 32`, `Colors.white` | Add to AppTheme |
| 304-308 | Email text style | `fontSize: 16`, `Colors.white.withOpacity(0.6)` | Add to AppTheme |
| 316-318 | Edit icon container | `Colors.white.withOpacity(0.1)` | Theme-aware |
| 319 | Edit icon | `Colors.white` | Theme-aware |
| 336 | Card border radius | `20` | Use `AppTheme.borderRadiusXLarge` |
| 356-357 | Crown icon color | `Color(0xFFFFD700)` | Use `AppTheme.premiumGold` |
| 371 | Divider | Default | Should use themed divider |
| 428 | Button height | `56` | Use `AppTheme.buttonHeightStandard` |
| 433 | Button border radius | `16` | Use `AppTheme.borderRadiusLarge` |
| 458-459 | Loading overlay | `Colors.black54` | Add to AppTheme |

### Font Sizes (Hardcoded)
| Line | Size | Usage |
|------|------|-------|
| 168 | `16` | Birthdate text |
| 294 | `32` | Display name (hero) |
| 304 | `16` | Email |
| 362 | `20` | Plan title |
| 443 | `16` | Sign out button |

**Recommendation:** Use `AppTheme.fontSizeHero`, `AppTheme.fontSizeBody`, etc.

---

## Potential Bugs/Issues

### 1. Header Gradient Hardcoded to Dark Mode
```dart
// Line 259-268
Container(
  decoration: const BoxDecoration(
    gradient: LinearGradient(
      colors: [
        Color(0xFF0F172A),  // Always dark
        AppTheme.backgroundDark,  // Always dark
      ],
    ),
  ),
)
```
**Impact:** Will look wrong in light mode.
**Fix:** Create theme-aware header gradient.

### 2. White Text on Header
Lines 294, 304, 319 use `Colors.white` which won't work in light mode.
**Fix:** Use theme-aware text colors or ensure header always has dark background.

### 3. Potential Null Safety Issue
```dart
// Line 469
Icon(icon, size: 18, color: AppTheme.getTextSecondary(context).withOpacity(0.7))
```
Uses deprecated `.withOpacity()`.

### 4. Missing Loading State for Profile Update
The edit profile dialog doesn't show loading state while saving.

### 5. Firestore Document Path
```dart
// Line 39, 193
FirebaseFirestore.instance.collection('users').doc(user.email)
```
Using email as document ID - ensure email is always available and valid.

---

## Connections

### Navigates From
- `HomeScreen` (account menu)
- `SettingsScreen` (My Profile card)

### Uses
- `AuthService.updateDisplayName()`
- `AuthService.getUserTournaments()`
- `Purchases.getCustomerInfo()`
- Firestore `users` collection

---

## Recommendations

1. **Create theme-aware header gradient:**
   ```dart
   static LinearGradient profileHeaderGradient(BuildContext context) {
     return LinearGradient(
       colors: isDark(context) 
         ? [Color(0xFF0F172A), backgroundDark]
         : [primaryTeal.withOpacity(0.8), primaryTeal],
     );
   }
   ```

2. **Add loading state** to edit profile dialog

3. **Use AppTheme constants** for all font sizes and border radii

4. **Replace deprecated** `.withOpacity()` calls

5. **Add error boundary** for Firestore operations

6. **Consider extracting** edit profile dialog to separate widget

---

*Document created: January 9, 2026*
