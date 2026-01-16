# Feature: Auth, Settings & Profile

## 1. Authentication (`AuthService`)
**Methods**: Email/Password and Google Sign-In.

### Google Sign-In Flow
1.  **Trigger**: `signInWithGoogle()`.
2.  **Check**: Does a Firestore doc exist in `users/{email}`?
    *   **Yes**: Log in, update `lastSignIn`.
    *   **No**:
        *   Ask user for **Display Name**, **Birthdate**, **Gender** (Dialog).
        *   Create `users/{email}` doc.
        *   Create Session (`SessionManagementService`).

### Session Management
*   **Limit**: Enforced by Firestore rules and client checks.
*   **Free**: 1 Device.
*   **Pro**: 2 Devices.
*   **Admin**: Unlimited.
*   **Logic**: On login, write `deviceId` to specific sub-collection or array (Check `SessionManagementService` implementation details if needed, usually simple array check).

## 2. Settings Screen (`SettingsScreen`)
**Route**: `/settings`

### Sections
1.  **Profile**: Link to Edit Profile (Name, Gender, Birthdate).
2.  **Subscription**:
    *   **Free**: Shows "Upgrade to Pro" card.
    *   **Pro**: Shows "Active" status + Renewal Date.
    *   **Admin**: Shows "Admin Shield".
3.  **About**: Version, Privacy Policy (Link).
4.  **Account Management**:
    *   **Delete Account**: Destructive action.
    *   **Requirement**: User MUST re-enter password (re-authenticate) before deletion.
    *   **Effect**: Deletes Auth user AND `users/{email}` doc.

## 3. Gradient Dialog
**File**: `lib/widgets/gradient_dialog.dart`
**Usage**: Used for critical alerts or "Pro Upgrade" modal.
**Visuals**:
*   **Gradient Background**: `CardDark` -> `SurfaceDark`.
*   **Border**: Thin borders.
*   **Glow**: Outer shadow (Teal or Gold depending on context).
*   **Web**: Implement as a centered, fixed-width (`450px`) modal with CSS `box-shadow`.
