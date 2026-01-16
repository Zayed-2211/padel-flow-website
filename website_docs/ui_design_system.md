# UI Design System

## 1. Design Philosophy
*   **Aesthetic**: Premium, Modern, Dark-Themed (by default).
*   **Visual Style**: Glassmorphism (semi-transparent backgrounds with borders), Vibrant Gradients, "Glow" effects for active elements.
*   **Core Colors**: Cyan/Teal (Primary) on Dark Blue/Slate (Background).

## 2. Color Palette
Based on `AppTheme.dart`:

### Dark Mode (Primary)
*   **Background**: `#0F172A` (Slate 900)
*   **Surface**: `#1E293B` (Slate 800)
*   **Card**: `#334155` (Slate 700)
*   **Primary Accent**: `#06B6D4` (Cyan 500)
*   **Text Primary**: `#FFFFFF`
*   **Text Secondary**: `#CBD5E1` (Slate 300)

### Light Mode (Secondary)
*   **Background**: `#F8FAFC`
*   **Surface**: `#FFFFFF`
*   **Primary Accent**: `#06B6D4`

### Status Colors
*   **Finished**: `#4CAF50` (Green) - *Also Winner Color*
*   **Playing Now**: `#FF9800` (Orange)
*   **Scheduled**: `#2196F3` (Blue)
*   **Cancelled/Loser**: `#F44336` (Red)
*   **Walkover**: `#FBBF24` (Amber)

### Team Colors
*   **Team 1**: `#00BCD4` (Cyan)
*   **Team 2**: `#26C6DA` (Light Cyan)

## 3. Gradients
The app relies heavily on gradients for buttons and active states.

*   **Mixer Button**: Teal Gradient (`#06B6D4` -> `#00BFA5`)
*   **Team Button**: Blue Gradient (`#1565C0` -> `#1976D2`)
*   **Win Button**: Base Color -> Base Color (80% Opacity) (Vertical)
*   **Active Border**: Teal -> Cyan (`#06B6D4` -> `#22D3EE`)

## 4. Components style

### Glass Cards
Used for teams and lists.
*   **Background**: Surface color with **35% opacity**.
*   **Border**: 1px solid (40% opacity base color).
*   **Radius**: 12px.

### Match Cards
*   **Background**: Surface Dark (`#1E293B`).
*   **Border**: Thin Gray (`#64748B`) or Medium Primary (if Active/Winner).
*   **Shadows**: "Glow" effect for current matches (Teal opacity 20-40%, Blur 15-25px).

### Buttons
*   **Height**: 52px (Standard mobile touch target).
*   **Radius**: 8px (Small).
*   **Font**: Weight 600 (Semi-Bold).

## 5. Typography
*   **Hero**: 32px Bold (Primary Color)
*   **Title**: 24px Bold (White)
*   **Body**: 16px Regular
*   **Small**: 12px (Secondary Text)
