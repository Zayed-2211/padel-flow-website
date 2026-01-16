# Mobile-First Optimization Strategy

> [!IMPORTANT]
> The web application must be designed **specifically and exclusively for mobile screens**. It should behave like a native app installed on the user's phone.

## 1. Viewport & Layout
*   **Mobile-Only View**:
    *   Restrict the main container max-width to `450px` or `500px` on desktop, centered with a dark background border (like a phone frame).
    *   On actual mobile devices, take up 100% width/height.
*   **No Desktop UI**: Avoid concepts like "Hover states", "Small clickable text", or "Multi-column layouts". Everything is a single column.
*   **Bottom Navigation**: Use a fixed Bottom Navigation Bar for main tabs (Home, Profile, Pro), exactly like the Flutter app.

## 2. Touch Interactions
*   **Touch Targets**: Minimum `44x44px` for all tappable elements.
*   **No Hover**: Do not rely on `:hover` for revealing information.
*   **Gestures**:
    *   Support **Swipe-to-Delete** for list items (e.g., player list).
    *   Support **Swipe Back** navigation gesture if possible (or ensure explicit Back buttons are top-left).

## 3. Component Adaptation
| Flutter Widget | Web Implementation | Mobile Rules |
| :--- | :--- | :--- |
| `Dialog` / `AlertDialog` | **Bottom Sheet** (Drawer) | For complex actions/forms, slide up from bottom. Only use centered modals for critical alerts (e.g., "Delete Account"). |
| `SnackBar` | **Toast** | Show at **Top Center** or **Bottom Center** (above nav bar). |
| `ListView` | `div` with `overflow-y-auto` | Hide scrollbars (`::-webkit-scrollbar { display: none; }`) for a native feel. |
| `GradientDialog` | **Centered Modal** | See `lib/widgets/gradient_dialog.dart`. Maintain the border glow and gradient background. |

## 4. PWA Features (Critical)
To replace the native app feel:
1.  **Manifest**: `manifest.json` with `display: standalone` (removes browser URL bar).
2.  **Icons**: High-res icons (512x512) for Home Screen installation.
3.  **Meta Tags**:
    *   `<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=0">` (Prevents zooming).
    *   `<meta name="theme-color" content="#121212">` (Matches app background).

## 5. Specific Screen Guidelines
*   **Mixer Screen**:
    *   The "Court" or "Match Card" must fill the width.
    *   Actions (Play Now, Score) should be large, thumb-accessible buttons.
*   **Settings**:
    *   Use large list items with chevrons (`>`).
    *   **Delete Account**: Must be a "Destructive Action" (Red text), requiring password confirmation.

## 6. Performance
*   **Touch Latency**: Use `fast-click` principles (remove 300ms delay).
*   **Overscroll**: Implement "Pull to Refresh" where applicable (e.g., history list).
