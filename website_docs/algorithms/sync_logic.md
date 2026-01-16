# Algorithm: Sync & Offline Logic

**Implementation**: `lib/services/debounced_mixer_firebase_service.dart`

## 1. The Problem
*   **Cost**: Writing to Firestore on *every* score change (e.g., 15 -> 30 -> 40) is expensive and hits write limits.
*   **UX**: Users expect instant updates, but network lag makes "Optimistic UI" necessary.

## 2. Debounce Strategy
The web app must implement a "Debounced Write" mechanism similar to the Flutter `DebouncedMixerFirebaseService`.

### Logic
1.  **State Change**: User taps "+1 Point".
2.  **Local Update**: UI updates instantly (React State).
3.  **Pending Write**: Store the *entire* new Tournament State object in a "Pending" variable.
4.  **Timer**:
    *   **If Editor/Admin**: Write **Immediately** (0ms delay) to ensure other screens see it fast.
    *   **If Viewer**: (Edge case) Delay 10s. (Viewers shouldn't edit, but this is a safeguard).
5.  **Execution**:
    *   If a new change happens before the timer fires, **Cancel** the old timer and replace the "Pending" data with the newest data.
    *   When timer fires -> `setDoc(tournamentRef, pendingData)`.

### Pseudo-Code (React Hook)
```javascript
function useDebouncedSync(gameCode, tournamentData, role) {
  const [isSyncing, setSyncing] = useState(false);
  const debounceTimer = useRef(null);

  useEffect(() => {
    // 1. Determine Delay
    const delay = (role === 'admin' || role === 'editor') ? 0 : 2000; // 2s safety buffer or 0 for instant

    // 2. Clear previous
    clearTimeout(debounceTimer.current);
    setSyncing(true);

    // 3. Set Timer
    debounceTimer.current = setTimeout(async () => {
      try {
        await updateFirestore(gameCode, tournamentData);
        setSyncing(false);
      } catch (e) {
        console.error("Sync failed", e);
        // Implement Retry Logic here
      }
    }, delay);

    return () => clearTimeout(debounceTimer.current);
  }, [tournamentData]); // Triggers on every data change
}
```

## 3. Conflict Resolution
*   **Current Strategy**: "Last Write Wins". The app sends the *entire* JSON blob.
*   **Risk**: If Admin A and Admin B edit simultaneously, one overwrites the other.
*   **Mitigation**: The app currently relies on the high speed of updates to minimize window of alignment. For the Web App, consider using `update({ 'schedule.0.score': ... })` (Dot Notation) for granular updates if possible, though complexity is higher. Stick to "Last Write Wins" for full compatibility with existing App behavior.
