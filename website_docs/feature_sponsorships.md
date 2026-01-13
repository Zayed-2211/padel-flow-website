# Feature: Sponsorships

## 1. Overview
The app displays sponsor banners/logos to monetization partners. These are managed via Firestore and retrieved dynamically.

## 2. Data Model (`Sponsor` object)
**Collection**: `sponsors`

| Field | Type | Description |
| :--- | :--- | :--- |
| `id` | String | Document ID (Auto-gen). |
| `name` | String | Sponsor name. |
| `imageUrl` | String | URL to banner image (stored in Fire Storage). |
| `redirectUrl` | String | (Optional) URL to open when tapped. |
| `isActive` | Boolean | Toggle visibility. |
| `createdAt` | Timestamp | Creation date. |
| `endDate` | Timestamp | (Optional) Expiration date. |
| `priority` | Number | (Optional) Sorting Order. |

## 3. Logic: `SponsorService`
**File**: `lib/services/sponsor_service.dart`

### Fetching Sponsors
*   **Query**:
    *   Collection: `sponsors`
    *   Order By: `createdAt` (Descending)
*   **Client-Side Filtering**:
    *   `isActive == true`
    *   `endDate` is NULL OR `endDate > now()`

### Usage
*   Sponsors should be displayed in the **Mixer Loading Screen** or **Tournament Header** (depending on UI implementation).
*   **Web Implementation**:
    *   Use a simple `useEffect` hook to fetch `sponsors` collection on app launch.
    *   Cache in Context/State to avoid reading on every page load.

## 4. UI Representation
*   **Banner**: Usually a carousel or fixed bottom banner.
*   **Action**: `onClick` -> `window.open(redirectUrl, '_blank')`.
