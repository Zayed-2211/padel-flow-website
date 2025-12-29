# Shop Feature Implementation Plan

## Goal
Implement a premium "Shop" section in the Padel Flow app to showcase physical Padel Rackets. The purchase flow will offload to Telegram (compliant with Google Play guidelines for physical goods).

## 1. Domain Analysis: Padel Racket Specs
To present rackets professionally, we need to track and display specific technical attributes that players care about.

### Key Attributes
*   **Shape:** Round (Control), Diamond (Power), Teardrop (Hybrid).
*   **Weight:** Usually 350g - 380g.
*   **Balance:** Low (Handle), Medium, High (Head).
*   **Materials:** Face (3K/12K/18K Carbon, Fiberglass) & Core (EVA Soft/Hard).
*   **Level:** Beginner, Intermediate, Advanced/Pro.

## 2. Data Model (`Product` class)
We will likely need a `products` collection in Firestore later, but can start hardcoded or with a simple config.

```dart
class Product {
  final String id;
  final String brand;
  final String model;
  final double price;
  final double? originalPrice; // For "Sale" badges
  final List<String> images;   // URLs
  
  // Tech Specs
  final String shape;    // 'Diamond', 'Round', 'Teardrop'
  final String weight;   // '365-375g'
  final String balance;  // 'High', 'Medium', 'Low'
  final String level;    // 'Pro', 'Intermediate'
  final String description;

  // Telegram Integration
  final String telegramBotId; // e.g., 'PadelShopBot'
}
```

## 3. UI/UX Design

### A. Shop Screen (The Gallery)
**Concept:** A clean, premium grid layout. Dark background, glossy cards.

```text
+--------------------------------------------------+
|  < Back              SHOP               Filter   |
+--------------------------------------------------+
|  [ Search Rackets...                           ] |
+--------------------------------------------------+
|                                                  |
|  [ BRAND LOGO ]   [ BRAND LOGO ]   [ BRAND LOGO ]| < Horizontal Brand Scroll
|                                                  |
|  +---------------------+  +---------------------+|
|  | [   RACKET IMG    ] |  | [   RACKET IMG    ] ||
|  |                     |  |                     ||
|  | NOX AT10 12K        |  | BULLPADEL HACK 03   ||
|  | Power | Diamond     |  | Power | Diamond     ||
|  |                     |  |                     ||
|  | $280      ($320)    |  | $300                ||
|  +---------------------+  +---------------------+|
|                                                  |
|  +---------------------+  +---------------------+|
|  | [   RACKET IMG    ] |  | [   RACKET IMG    ] ||
|  | ...                 |  | ...                 ||
+--------------------------------------------------+
```

### B. Product Detail Screen (The Showcase)
**Concept:** Immersive Hero image, detailed specs, and a sticky "Call to Action" button.

```text
+--------------------------------------------------+
|  <                NOX AT10                       |  < Transparent App Bar
+--------------------------------------------------+
|                                                  |
|                                                  |
|                 [ LARGE HERO                     |
|                   RACKET IMAGE ]                 |
|                                                  |
|                                                  |
+--------------------------------------------------+
|  NOX AT10 Luxury Genius 18K                      |
|  $280  [SAVE $40]                                |
|                                                  |
|  [DESCRIPTION]                                   |
|  The weapon of choice for Agustín Tapia...       |
|                                                  |
|  TECH SPECS -----------------------------------  |
|  +----------------+  +----------------+          |
|  | SHAPE          |  | WEIGHT         |          |
|  | [Icon] Teardrop|  | [Icon] 365g    |          |
|  +----------------+  +----------------+          |
|  +----------------+  +----------------+          |
|  | BALANCE        |  | CORE           |          |
|  | [Icon] Medium  |  | [Icon] HR3 Eva |          |
|  +----------------+  +----------------+          |
|                                                  |
|                                                  |
+--------------------------------------------------+
```

### C. Home Screen Entry Point (The Hook)
**Concept:** A high-visibility carousel or banner on the Home Screen, similar to the Sponsor section but more dynamic.

*   **Behavior:** Auto-scrolling carousel of top racket images.
*   **Content:** High-quality transparent images of rackets + "Hook" phrases.
*   **Phrases examples:**
    *   "Upgrade Your Game"
    *   "Pro Level Equipment"
    *   "Exclusive Deals Inside"
*   **Placement:** Prominently displayed (e.g., below the main actions or above the sponsor list).
*   **Interaction:** Tapping ANYWHERE on this card takes the user directly to the `ShopScreen`.

```text
+--------------------------------------------------+
|  [ SHOP BANNER ]                                 |
|                                                  |
|      "DOMINATE THE COURT"                        |
|                                                  |
|    [Racket 1]   [Racket 2]   [Racket 3]          |
|      (Img)        (Img)        (Img)             |
|                                                  |
|            Tap to View Collection >              |
+--------------------------------------------------+
```

## 4. Telegram Integration Strategy
To make the bot "smart", we won't just open a chat. We will use Telegram **Deep Linking**.

*   **Standard Link:** `https://t.me/PadelShopBot` -> User says "Hi".
*   **Deep Link:** `https://t.me/PadelShopBot?start=order_nox_at10_18k`
    *   **Result:** When the user taps "Start" in Telegram, your bot receives `order_nox_at10_18k`.
    *   **Bot Response:** "Hi! I see you are interested in the **Nox AT10**. The price is **$280**. Do you want to arrange shipping?"
    *   *Note: This requires you to handle the `start` parameter in your bot code. If you don't have a smart bot yet, we can fallback to a pre-filled text message line.*

## 5. Technical Stack
*   **Images:** We need high-quality assets.
*   **State:** Simple `ShopProvider` (or just passing data) since it's read-only for now.
*   **Navigation:** New `ShopScreen` route.
