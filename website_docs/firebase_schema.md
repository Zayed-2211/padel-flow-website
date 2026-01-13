# Firebase Firestore Schema

## 1. Overview
The database is structured to support two distinct tournament types (`Mixer` and `Team`) within the same `tournaments` collection, differentiated by the data structure inside the `tournamentData` field.

## 2. Collections

### `tournaments/{gameCode}`
The core collection. Each document represents one tournament.

| Field | Type | Description |
| :--- | :--- | :--- |
| `creatorId` | String | UID of the user who created it. |
| `createdAt` | Timestamp | Server timestamp. |
| `expiresAt` | Timestamp | TTL for the tournament (auto-cleanup). |
| `status` | String | `'in-progress'`, `'finished'`. |
| `maxConnections` | Number | Limit for simultaneous viewers. |
| `activeConnections` | Number | Current viewer count. |
| `allowViewers` | Boolean | If false, only explicitly added users can view. |
| `allowEditors` | Boolean | If true, joiners can edit (with password/role). |
| `editorPassword` | String | Simple password for admin access (optional). |
| `tournamentData` | Map | **The massive JSON blob containing the entire state.** |

### `users/{userId}`
User profiles.

| Field | Type | Description |
| :--- | :--- | :--- |
| `email` | String | |
| `displayName` | String | |
| `role` | String | `'user'`, `'admin'`, `'pro'` |
| `subscriptions` | Map | RevenueCat subscription status. |
| `tournaments` | Array | List of tournament codes the user has joined/created. |

---

## 3. Data Blobs (`tournamentData`)

### Mixer Variant
See `data_models.md` -> **Mixer Tournament**.
Key keys: `players`, `schedule`, `currentSetIndex`, `sitOutQueue`.

### Team Variant
See `data_models.md` -> **Team Tournament**.
Key keys: `teams`, `rounds` (for RR), `stages` (for Knockout), `groups`.

## 4. Security Concept
*   **Write Access**:
    *   **Creator**: Full access.
    *   **Editors**: Can update `tournamentData` (scores, sets) but not critical settings (delete tournament).
    *   **Viewers**: Read-only.
*   **Concurrency**:
    *   The app currently pushes the **entire** state object on save.
    *   **Migration Risk**: This is prone to "last write wins" race conditions.
    *   **Web Recommendation**: Use `update()` on specific fields (e.g., `tournamentData.schedule.3.status`) instead of replacing the whole `tournamentData` map if possible, or implement field-level merging.

## 5. Indexes
*   `tournaments` collection requires composite indexes for querying by `creatorId` + `createdAt`.
