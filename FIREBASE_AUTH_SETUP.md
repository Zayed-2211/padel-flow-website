# Firebase Authentication Setup Guide

This guide will help you set up Google Sign-In authentication for the Padel Manager app.

## 📋 Prerequisites

- Firebase project created
- Flutter app already connected to Firebase
- Google account for testing

---

## 🔧 Firebase Console Setup

### Step 1: Enable Google Sign-In in Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Navigate to **Authentication** → **Sign-in method**
4. Click on **Google** provider
5. Click **Enable**
6. Enter a **Project support email** (your email)
7. Click **Save**

### Step 2: Configure OAuth Consent Screen (Required for Production)

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your Firebase project
3. Navigate to **APIs & Services** → **OAuth consent screen**
4. Choose **External** (for public apps) or **Internal** (for organization-only)
5. Fill in required fields:
   - **App name**: Padel Manager
   - **User support email**: Your email
   - **Developer contact information**: Your email
6. Click **Save and Continue**
7. Add scopes (optional for basic auth):
   - `email`
   - `profile`
   - `openid`
8. Click **Save and Continue**
9. Add test users if using External type
10. Click **Save and Continue**

---

## 📱 Android Setup

### Step 1: Get SHA-1 Certificate Fingerprint

#### For Debug Build (Emulator & Testing):

```bash
cd android
./gradlew signingReport
```

Or on Windows:
```bash
cd android
gradlew signingReport
```

Look for the **SHA-1** under `Variant: debug` → `Config: debug`

Example output:
```
SHA1: A1:B2:C3:D4:E5:F6:G7:H8:I9:J0:K1:L2:M3:N4:O5:P6:Q7:R8:S9:T0
```

#### For Release Build (Production):

You'll need the SHA-1 from your release keystore. If you haven't created one yet:

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then get SHA-1:
```bash
keytool -list -v -keystore ~/upload-keystore.jks -alias upload
```

### Step 2: Add SHA-1 to Firebase

1. Go to Firebase Console → **Project Settings**
2. Scroll down to **Your apps** section
3. Select your Android app
4. Click **Add fingerprint**
5. Paste your **SHA-1** certificate
6. Click **Save**

**Important**: Add BOTH debug and release SHA-1 certificates!

### Step 3: Download google-services.json

1. In Firebase Console → **Project Settings** → **Your apps**
2. Click on your Android app
3. Click **Download google-services.json**
4. Place it in: `android/app/google-services.json`

### Step 4: Verify android/build.gradle

Ensure you have:

```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

### Step 5: Verify android/app/build.gradle

Ensure you have at the bottom:

```gradle
apply plugin: 'com.google.gms.google-services'
```

---

## 🍎 iOS Setup

### Step 1: Download GoogleService-Info.plist

1. Go to Firebase Console → **Project Settings**
2. Select your iOS app (or add one if not exists)
3. Click **Download GoogleService-Info.plist**
4. Open Xcode: `open ios/Runner.xcworkspace`
5. Drag `GoogleService-Info.plist` into `Runner/Runner` folder in Xcode
6. Make sure **Copy items if needed** is checked
7. Click **Finish**

### Step 2: Add URL Scheme

1. In Xcode, open `ios/Runner/Info.plist`
2. Add the following (replace `REVERSED_CLIENT_ID` with value from GoogleService-Info.plist):

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.googleusercontent.apps.YOUR-CLIENT-ID</string>
        </array>
    </dict>
</array>
```

To find your `REVERSED_CLIENT_ID`:
- Open `GoogleService-Info.plist`
- Look for `REVERSED_CLIENT_ID` key
- Copy the value (looks like: `com.googleusercontent.apps.123456789-abc`)

---

## 🌐 Web Setup (Optional)

### Step 1: Add Web App to Firebase

1. Go to Firebase Console → **Project Settings**
2. Click **Add app** → **Web** (</> icon)
3. Register your app
4. Copy the Firebase config

### Step 2: Update web/index.html

Add Firebase SDK before `</body>`:

```html
<script src="https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js"></script>
<script src="https://www.gstatic.com/firebasejs/10.7.0/firebase-auth-compat.js"></script>
<script>
  const firebaseConfig = {
    apiKey: "YOUR_API_KEY",
    authDomain: "YOUR_PROJECT_ID.firebaseapp.com",
    projectId: "YOUR_PROJECT_ID",
    storageBucket: "YOUR_PROJECT_ID.appspot.com",
    messagingSenderId: "YOUR_SENDER_ID",
    appId: "YOUR_APP_ID"
  };
  firebase.initializeApp(firebaseConfig);
</script>
```

---

## 🧪 Testing

### Test on Android Emulator

1. Make sure you added **debug SHA-1** to Firebase
2. Run the app:
   ```bash
   flutter run
   ```
3. Click the login icon (top-left)
4. Select a Google account
5. You should see "Signed in as [name/email]"

### Test on Physical Android Device

1. Make sure you added **debug SHA-1** to Firebase
2. Enable USB debugging on your device
3. Connect device via USB
4. Run:
   ```bash
   flutter run
   ```
5. Test login

### Test on iOS Simulator

1. Make sure `GoogleService-Info.plist` is in Xcode project
2. Make sure URL scheme is configured
3. Run:
   ```bash
   flutter run -d ios
   ```
4. Test login

---

## 🐛 Common Issues & Solutions

### Issue 1: "PlatformException(sign_in_failed)"

**Solution**: 
- Verify SHA-1 certificate is added to Firebase
- Make sure you're using the correct SHA-1 (debug for emulator/debug builds)
- Wait 5-10 minutes after adding SHA-1 for changes to propagate

### Issue 2: "Error 10" on Android

**Solution**:
- Check that `google-services.json` is in `android/app/`
- Verify package name matches in Firebase Console and `android/app/build.gradle`
- Clean and rebuild:
  ```bash
  flutter clean
  flutter pub get
  cd android && ./gradlew clean
  cd .. && flutter run
  ```

### Issue 3: "The OAuth client was not found"

**Solution**:
- Add SHA-1 certificate to Firebase Console
- Download new `google-services.json` and replace the old one
- Rebuild the app

### Issue 4: iOS - "No valid client ID found"

**Solution**:
- Verify `GoogleService-Info.plist` is in Xcode project
- Check that `REVERSED_CLIENT_ID` URL scheme is added to `Info.plist`
- Clean build folder in Xcode: Product → Clean Build Folder

### Issue 5: "API key not valid"

**Solution**:
- Go to Google Cloud Console
- Enable **Google Sign-In API**
- Enable **Identity Toolkit API**

---

## 📊 Firestore Security Rules

### Current Rules (Development - Already Applied)

The current `firestore.rules` file allows the app to work **with or without** Gmail authentication:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // User documents - only for authenticated users
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Tournaments - anyone can use (works without auth)
    match /tournaments/{gameCode} {
      allow read, create, update, delete: if true;
    }
    
    match /team_tournaments/{tournamentId} {
      allow read, create, update, delete: if true;
    }
  }
}
```

**✅ This means your app works perfectly even if you haven't set up Gmail authentication yet!**

### Production Rules (Optional - For Better Security)

When you're ready to deploy to production, use `firestore.rules.production` for better security:

```javascript
// Only creators can delete tournaments
// Editors need proper permissions
// See firestore.rules.production for full details
```

To deploy production rules:
```bash
firebase deploy --only firestore:rules
```

---

## ✅ Verification Checklist

Before deploying to production:

- [ ] Google Sign-In enabled in Firebase Console
- [ ] OAuth consent screen configured
- [ ] Debug SHA-1 added to Firebase (for testing)
- [ ] Release SHA-1 added to Firebase (for production)
- [ ] `google-services.json` downloaded and placed in `android/app/`
- [ ] `GoogleService-Info.plist` added to Xcode project (iOS)
- [ ] URL scheme configured in `Info.plist` (iOS)
- [ ] Tested login on emulator
- [ ] Tested login on physical device
- [ ] Firestore security rules updated
- [ ] Google Sign-In API enabled in Google Cloud Console
- [ ] Identity Toolkit API enabled in Google Cloud Console

---

## 📝 Additional Notes

### User Data Structure

When a user signs in, the app creates/updates a document in Firestore:

```
users/{userId}/
  - email: string
  - displayName: string
  - photoURL: string
  - createdAt: timestamp
  - lastSignIn: timestamp
  - tournaments: array of {tournamentId, role, type, joinedAt}
```

### Tournament Data with Auth

When creating an online tournament while logged in:
- `creatorEmail`: User's email
- `creatorName`: User's display name
- `guests`: Array of {email, name, role} for logged-in guests

### Offline Mode

Users can still use the app fully without signing in:
- All offline tournaments work normally
- Can join online tournaments as anonymous users
- Tournament data is not saved to user account

---

## 🚀 Ready to Test!

Your app is now configured for Google Sign-In. Run the app and test the login flow!

```bash
flutter run
```

Click the login icon in the top-left corner of the home screen to sign in with Google.
