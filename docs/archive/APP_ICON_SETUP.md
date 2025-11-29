# App Icon Setup Guide

## 📱 Setting Up Your Custom App Icon

### Step 1: Prepare Your Icon

1. **Locate your logo file** - You mentioned you have `logo_v5.png`
2. **Create the assets directory**:
   ```
   padel_manager/
   └── assets/
       └── icons/
           └── logo_v5.png
   ```

3. **Icon Requirements**:
   - **Minimum size**: 1024x1024 pixels (recommended)
   - **Format**: PNG with transparency
   - **Design**: Should work well on both light and dark backgrounds

### Step 2: Place Your Icon

Move your `logo_v5.png` file to:
```
s:/Flutter/padel_manager/assets/icons/logo_v5.png
```

### Step 3: Install Dependencies

Run this command in the terminal:
```bash
cd s:/Flutter/padel_manager
flutter pub get
```

### Step 4: Generate App Icons

Run the flutter_launcher_icons package:
```bash
flutter pub run flutter_launcher_icons
```

This will automatically generate icons for:
- ✅ Android (all densities: mdpi, hdpi, xhdpi, xxhdpi, xxxhdpi)
- ✅ Android Adaptive Icons (with background color #0F172A)
- ✅ iOS (all required sizes)
- ✅ Web (favicon)

### Step 5: Verify

Check that icons were generated in:
- `android/app/src/main/res/mipmap-*/`
- `ios/Runner/Assets.xcassets/AppIcon.appiconset/`
- `web/icons/`

### Alternative: Manual Icon Setup

If you don't have flutter_launcher_icons or want to do it manually:

#### Android
1. Create icons in different resolutions:
   - `mipmap-mdpi/ic_launcher.png` (48x48)
   - `mipmap-hdpi/ic_launcher.png` (72x72)
   - `mipmap-xhdpi/ic_launcher.png` (96x96)
   - `mipmap-xxhdpi/ic_launcher.png` (144x144)
   - `mipmap-xxxhdpi/ic_launcher.png` (192x192)

2. Place them in `android/app/src/main/res/`

#### iOS
1. Create icons in required sizes (see iOS Human Interface Guidelines)
2. Add them to `ios/Runner/Assets.xcassets/AppIcon.appiconset/`
3. Update `Contents.json` accordingly

#### Web
1. Create `favicon.png` (16x16, 32x32, 48x48)
2. Create `Icon-192.png` and `Icon-512.png`
3. Place in `web/icons/` directory

### Troubleshooting

**Issue**: Icons not showing after generation
- **Solution**: Run `flutter clean` then `flutter pub get` and rebuild

**Issue**: Can't find logo_v5.png
- **Solution**: Make sure the file is in the exact path: `assets/icons/logo_v5.png`

**Issue**: flutter_launcher_icons command not found
- **Solution**: Make sure you ran `flutter pub get` first

## ✨ Current Configuration

The `pubspec.yaml` is already configured with:

```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icons/logo_v5.png"
  adaptive_icon_background: "#0F172A"  # Matches app background
  adaptive_icon_foreground: "assets/icons/logo_v5.png"
```

**Just add your logo to the assets/icons/ folder and run the generate command!**
