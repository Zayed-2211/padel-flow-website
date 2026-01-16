# Project Overview

## 1. Introduction
This document outlines the architecture and structure of the **Padel Manager V2** Flutter application to assist in migrating it to a **mobile-optimized website**. The website aims to replicate all features (Mixer Tournament, Team Tournament, Sponsorships, Pro Features) except for native online payments (replacing them with manual Instapay verification).

## 2. Tech Stack & Architecture
*   **Framework**: Flutter (Dart) -> Target: React/Next.js (Web)
*   **State Management**: `Provider` (Global state), `setState` (Local UI state), `Streams` (Real-time updates).
*   **Backend**: Firebase (Firestore, Auth likely).
*   **Local Storage**: `SharedPreferences` (Theme, Settings, Caching).
*   **Navigation**: Flutter Native Navigation (Stack-based).

## 3. Folder Structure (`lib/`)
*   **`main.dart`**: Entry point. Initializes Firebase, Providers, and the main App Widget.
*   **`app_theme.dart`**: Central design system (Colors, Gradients, Styles).
*   **`models/`**: Data classes (DTOs) for Tournaments, Players, etc.
*   **`screens/`**: UI Pages. Grouped by feature:
    *   **Mixer**: `mixer_*.dart`, `live_mixer_*.dart`
    *   **Team**: `team_tournament_*.dart`, `group_*.dart`, `stage_*.dart`
    *   **Core**: `home_*.dart`, `settings_*.dart`
*   **`services/`**: Business Logic & Backend Interactions.
    *   **Logic**: `*_generator.dart`, `*_sorter.dart`
    *   **Backend**: `*_firebase_service.dart`
*   **`widgets/`**: Reusable UI components.

## 4. Key Global Providers
1.  **`ThemeProvider`**: Manages Light/Dark mode.
2.  **`ProProvider`**: Manages User Pro status (Premium features).
3.  **`FirebaseService`**: Singleton for Firebase initialization.

## 5. Web Adaptation Strategy
> [!IMPORTANT]
> **Mobile-First Mandate**: The web app must designed **exclusively** for mobile screens.
> See: [Mobile Optimization Strategy](mobile_optimization_strategy.md)

*   **Responsiveness**: Main container restricted to phone width on desktop.
*   **Navigation**: Replace Stack navigation with URL-based routing (e.g., `/mixer/[id]`, `/team/[id]`).
*   **State**: Move `Provider` state to React Context or Redux/Zustand. Keep `SharedPreferences` logic in `localStorage`.
*   **Sync Logic**: Implement debounced writes. See [Sync Logic](algorithms/sync_logic.md).
*   **Auth & Settings**: See [Auth & Settings](feature_auth_and_settings.md).
