# Tech Migration Map

Replicating the app EXACTLY requires matching these libraries to Web equivalents.

## 1. Core Framework
| Flutter | Web (React/Next.js) | Notes |
| :--- | :--- | :--- |
| `flutter` | `Next.js 14+` | Recommend App Router. |
| `provider` | `React Context` / `Zustand` | Global state management. |
| `go_router` (or Navigator) | `next/router` | URL-based routing is native. |

## 2. Backend & Data
| Flutter | Web (React) | Notes |
| :--- | :--- | :--- |
| `firebase_core` | `firebase/app` | Standard JS SDK. |
| `cloud_firestore` | `firebase/firestore` | |
| `firebase_auth` | `firebase/auth` | |
| `shared_preferences` | `localStorage` | For theme, cached state. |

## 3. Specialized Features
| Flutter Package | Web Solution | Implementation Detail |
| :--- | :--- | :--- |
| `purchases_flutter` | **Manual / Webhook** | RevenueCat has a Web SDK (Stripe), but we are using **Instapay/Manual** flow. |
| `url_launcher` | `window.open()` | For opening Whatsapp/Telegram. |
| `share_plus` | `navigator.share()` | Native sharing API. Fallback to "Copy to Clipboard". |
| `intl` | `date-fns` / `Intl` | For date formatting. |
| `uuid` | `crypto.randomUUID()` | Native Browser API. |
| `flutter_launcher_icons` | `manifest.json` | Web App Manifest (PWA). |
| `font_awesome_flutter` | `react-icons` | `fa` library. |

## 4. Styling & Assets
| Flutter | Web | Notes |
| :--- | :--- | :--- |
| `app_theme.dart` | `Tailwind CSS` | **Recommendation**: Define `colors` in `tailwind.config.js` to match `app_theme.dart` hex codes EXACTLY. |
| `CupertinoIcons` | `react-icons/io5` | IonIcons often match iOS style. |
| `MaterialIcons` | `react-icons/md` | Material Design icons. |

## 5. Deployment
*   **Hosting**: Firebase Hosting (Recommended for seamless integration) or Vercel.
*   **PWA**: Configure `next-pwa` to allow "Install to Home Screen" - critical for "App-like" feel.
