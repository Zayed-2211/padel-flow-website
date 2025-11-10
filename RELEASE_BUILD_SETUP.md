# 🚀 Release Build Setup with Gmail Authentication

This guide will help you configure Gmail authentication for **release builds** (production).

---

## 📋 **STEP 1: Create Release Keystore**

### **Option A: Create New Keystore**

Run this command in PowerShell:

```powershell
keytool -genkey -v -keystore $env:USERPROFILE\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

You'll be asked:
- **Password**: Choose a strong password (remember this!)
- **Name**: Your name or company name
- **Organization**: Your organization
- **City/State/Country**: Your location info

**IMPORTANT**: Save the password securely! You'll need it for every release build.

### **Option B: Use Existing Keystore**

If you already have a keystore, note its location and password.

---

## 📋 **STEP 2: Get Release SHA-1 Certificate**

Run this command (replace `YOUR_PASSWORD` with your keystore password):

```powershell
keytool -list -v -keystore $env:USERPROFILE\upload-keystore.jks -alias upload -storepass YOUR_PASSWORD
```

**Copy the SHA-1 certificate** from the output. It looks like:
```
SHA1: XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX
```

---

## 📋 **STEP 3: Add Release SHA-1 to Firebase**

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **padel-manager-47248**
3. Click **⚙️ Settings** → **Project settings**
4. Scroll to **"Your apps"** → Select Android app
5. Click **"Add fingerprint"**
6. Paste your **release SHA-1** certificate
7. Click **Save**

**Note**: Keep the debug SHA-1 too! You need both:
- **Debug SHA-1**: For testing in development
- **Release SHA-1**: For production builds

---

## 📋 **STEP 4: Download Updated google-services.json**

1. In Firebase Console → **Project Settings**
2. Scroll to **"Your apps"** → Android app
3. Click **"Download google-services.json"**
4. Replace the file at: `android/app/google-services.json`

---

## 📋 **STEP 5: Configure Release Signing**

### **Create key.properties file:**

Create a file at: `android/key.properties`

```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=C:/Users/Pc/upload-keystore.jks
```

**Replace**:
- `YOUR_KEYSTORE_PASSWORD`: Your keystore password
- `YOUR_KEY_PASSWORD`: Your key password (usually same as store password)
- Path to your keystore file (use forward slashes `/`)

### **Update android/app/build.gradle.kts:**

I'll update this file for you automatically.

---

## 📋 **STEP 6: Build Release APK**

After completing steps 1-5, build your release APK:

```bash
flutter build apk --release
```

Or build an App Bundle (recommended for Play Store):

```bash
flutter build appbundle --release
```

---

## 🔐 **SECURITY NOTES:**

### **NEVER commit these files to Git:**
- `android/key.properties`
- `upload-keystore.jks`
- Any file with passwords

### **Add to .gitignore:**
```
android/key.properties
*.jks
*.keystore
```

---

## ✅ **VERIFICATION:**

After building, verify:
1. APK/Bundle builds successfully
2. Gmail login works on physical device
3. No certificate errors

---

## 🎯 **QUICK COMMANDS:**

### **Create Keystore:**
```powershell
keytool -genkey -v -keystore $env:USERPROFILE\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

### **Get SHA-1:**
```powershell
keytool -list -v -keystore $env:USERPROFILE\upload-keystore.jks -alias upload
```

### **Build Release:**
```bash
flutter build apk --release
```

### **Build App Bundle:**
```bash
flutter build appbundle --release
```

---

## 📱 **TESTING RELEASE BUILD:**

### **Install on Device:**
```bash
flutter install --release
```

Or manually:
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## 🚨 **TROUBLESHOOTING:**

### **"Failed to load keystore"**
- Check `key.properties` path uses forward slashes `/`
- Verify keystore file exists
- Check password is correct

### **"Certificate fingerprint mismatch"**
- Verify release SHA-1 is added to Firebase
- Wait 5-10 minutes after adding SHA-1
- Download new google-services.json

### **Gmail login fails in release**
- Ensure release SHA-1 is in Firebase (not just debug)
- Verify google-services.json is updated
- Check OAuth consent screen is configured

---

## 📝 **SUMMARY:**

To configure Gmail auth for release:
1. ✅ Create release keystore
2. ✅ Get release SHA-1 certificate
3. ✅ Add release SHA-1 to Firebase
4. ✅ Download updated google-services.json
5. ✅ Configure release signing
6. ✅ Build release APK/Bundle
7. ✅ Test on physical device

**Current Status**: Debug SHA-1 configured ✅
**Next Step**: Follow this guide to add release SHA-1 ✅
