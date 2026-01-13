# Pro Features & Limits

## 1. Membership Tiers

### A. Free Tier
*   **Tournaments**: Max 3 active/created per month.
*   **Players**: Max 7 players per tournament (cannot play 8-player brackets).
*   **Devices**: Max 1 active login session.
*   **Ads**: Visible (if implemented).

### B. Pro Tier
*   **Tournaments**: Max 15 per month.
*   **Players**: Max 16 players (Full brackets).
*   **Devices**: Max 2 active sessions.
*   **Ads**: Hidden.
*   **Badge**: "Pro" badge on profile.

### C. Admin
*   **Limits**: Unlimited everything.
*   **Capabilities**: Can manage other users, view full analytics.

## 2. Feature Gating Logic
**File**: `lib/providers/pro_provider.dart`

The web app must implement these checks *before* allowing actions:
1.  **Create Tournament**:
    *   Check `user.tournaments.length` vs `limit`.
    *   If `count >= limit`, show Upgrade Modal.
2.  **Add Player**:
    *   Check `currentTournament.players.length` vs `limit`.
3.  **Online Mode**:
    *   Strictly gated for **Pro/Admin** only.

## 3. Web Payment Strategy (Instapay Replacement)
Since we are removing RevenueCat (In-App Purchases), the web app follows this manual flow:

### The Flow
1.  **User Clicks Upgrade**:
    *   Displays "Pro Plan" details card.
    *   **UI Design**: Use the **Gold/Premium Theme** (`AppTheme.premiumGold`).
    *   **Badge**: Must show a "LIMITED TIME OFFER" pill.
    *   **Price**: Display Crossed-out old price (e.g., 350 EGP) vs New Price (e.g., 200 EGP).
2.  **Call to Action**:
    *   Button: "Pay via Instapay".
    *   Action: Opens Modal with Instructions.
3.  **Instructions Modal**:
    *   "Transfer **200 EGP** to `username@instapay`".
    *   "Send screenshot to our Telegram Bot".
    *   Button: "Open Telegram" (Link to `t.me/PadelFlowBot`).
4.  **Verification (Manual)**:
    *   Admin receives screenshot on Telegram.
    *   Admin finds user in Firebase (`users` collection).
    *   Admin updates:
        *   `subscription`: 'pro'
        *   `subscriptionEnd`: `now + 30 days`
5.  **Activation**:
    *   User refreshes the web app.
    *   The `ProProvider` (or Context) fetches the updated Firebase document and unlocks features.

## 4. Technical Implementation
*   **Dependencies**: None (Manual).
*   **Validation**: The app naturally "polls" or re-fetches user profile on session start.
*   **Security**: Firestore Security Rules must allow *reading* own profile, but only *Admin* can write to `subscription` field.
