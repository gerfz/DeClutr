# Building DeClutr for Google Play Store

## 🚀 Complete Build & Upload Guide

---

## Step 1: Create App Signing Key

You need to create a keystore to sign your app (only do this once):

```bash
keytool -genkey -v -keystore C:\Users\marko\declutr-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias declutr
```

**Answer the prompts:**
- Password: (create a strong password and SAVE IT!)
- First and Last Name: Your name
- Organization: Your company/name
- City, State, Country: Your location
- Confirm: yes

**IMPORTANT**: Save this file and password! You'll need it for every app update.

---

## Step 2: Create Key Properties File

Create a new file: `android/key.properties`

```bash
# Navigate to android folder
cd android
```

Create `key.properties` with this content (replace with your values):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=declutr
storeFile=C:\\Users\\marko\\declutr-keystore.jks
```

**Note**: Use double backslashes `\\` in the path!

---

## Step 3: Configure Gradle for Signing

The `android/app/build.gradle.kts` should already be configured, but verify:

1. Open `android/app/build.gradle.kts`
2. Add this BEFORE the `android {` block:

```kotlin
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

3. Inside `android {` block, add `signingConfigs` BEFORE `buildTypes`:

```kotlin
android {
    // ... other config ...
    
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            // ... rest of config ...
        }
    }
}
```

---

## Step 4: Build Release APK

### Option A: App Bundle (RECOMMENDED for Play Store)

```bash
flutter build appbundle --release
```

**Output location:**
```
build\app\outputs\bundle\release\app-release.aab
```

**Why App Bundle?**
- ✅ Smaller download size for users
- ✅ Google Play optimizes for each device
- ✅ Required for apps over 150MB
- ✅ Recommended by Google

### Option B: APK (for direct distribution)

```bash
flutter build apk --release
```

**Output location:**
```
build\app\outputs\flutter-apk\app-release.apk
```

### Option C: Split APKs by Architecture (smallest size)

```bash
flutter build apk --release --split-per-abi
```

**Creates 3 APKs:**
- `app-armeabi-v7a-release.apk` (older 32-bit devices)
- `app-arm64-v8a-release.apk` (modern 64-bit devices)
- `app-x86_64-release.apk` (emulators, Chromebooks)

---

## Step 5: Upload to Google Play Console

### A. Create App in Play Console

1. Go to [https://play.google.com/console](https://play.google.com/console)
2. Click **"Create app"**
3. Fill in details:
   - **App name**: DeClutr
   - **Default language**: English
   - **App or game**: App
   - **Free or paid**: Free
4. Accept declarations and create

### B. Set Up Store Listing

**Required assets to create:**

1. **App icon** (512x512 PNG)
2. **Feature graphic** (1024x500 PNG)
3. **Screenshots** (at least 2):
   - Phone: 1080x1920 to 1920x1080
   - Take screenshots while app is running
4. **Short description** (max 80 chars):
   ```
   Swipe to declutter your photos - delete or keep with simple gestures
   ```
5. **Full description** (max 4000 chars):
   ```
   DeClutr helps you quickly clean up your photo gallery with intuitive swipe gestures.
   
   ✨ Features:
   • Swipe left to delete unwanted photos
   • Swipe right to keep your favorites
   • Track your progress with statistics
   • Sort photos by date or randomly
   • Undo your last action
   • Ad-free option available
   
   Simple, fast, and effective photo management for your Android device!
   ```

### C. Create In-App Product (IMPORTANT!)

1. Go to **Monetize** → **In-app products**
2. Click **Create product**
3. Fill in:
   - **Product ID**: `remove_ads` (MUST match exactly!)
   - **Name**: Remove Ads
   - **Description**: Remove all ads and enjoy uninterrupted photo decluttering!
   - **Status**: Active
   - **Price**: $1.99 USD
4. Click **Save** and **Activate**

### D. Upload Your Build

1. Go to **Release** → **Production** → **Create new release**
2. Upload your `.aab` file (recommended) or `.apk`
3. Add release notes:
   ```
   Initial release of DeClutr
   • Swipe to delete or keep photos
   • Track deletion statistics
   • Photo sorting options
   • Remove ads option
   ```
4. Click **Save** and **Review release**
5. Click **Start rollout to Production**

### E. Content Rating

1. Go to **Policy** → **App content**
2. Complete the questionnaire
3. Select appropriate ratings

### F. Target Audience & Content

1. Set target age group
2. Complete privacy policy (if you collect data)
3. Set up ads declaration (yes, you show ads)

---

## Step 6: Testing Before Production

### Internal Testing (Recommended First)

1. Go to **Release** → **Testing** → **Internal testing**
2. Upload your build
3. Add test users (your email)
4. Share test link with testers
5. Get feedback and fix issues

### Closed Testing (Optional)

- Invite up to 100 testers
- Get feedback before public release

### Open Testing (Beta)

- Anyone can join
- Great for finding bugs
- Build community before launch

---

## 📋 Complete Build Checklist

Before uploading to Play Store:

- [ ] ✅ BILLING permission added to AndroidManifest.xml
- [ ] ✅ Real AdMob App ID and Ad Unit ID configured
- [ ] ✅ `remove_ads` product created in Play Console
- [ ] ✅ Keystore created and saved safely
- [ ] ✅ `key.properties` file created
- [ ] ✅ Signing configuration added to build.gradle.kts
- [ ] ✅ App icon and screenshots prepared
- [ ] ✅ Store listing completed
- [ ] ✅ Content rating completed
- [ ] ✅ Built with `flutter build appbundle --release`
- [ ] ✅ Tested on real device
- [ ] ✅ Privacy policy created (if needed)

---

## 🐛 Common Build Issues

### "Signing config not found"
**Fix**: Make sure `key.properties` exists and paths are correct with `\\`

### "Keystore file not found"
**Fix**: Check the path in `key.properties` - use absolute path with `\\`

### "Invalid key password"
**Fix**: Check password in `key.properties` matches keystore password

### "In-app product not found"
**Fix**: 
1. Make sure product ID is exactly `remove_ads`
2. Product must be Active in Play Console
3. App must be uploaded to Play Console first (even as draft)

### "Ad failed to load"
**Fix**: 
1. New ad units take 1 hour to activate
2. Check AdMob IDs are correct
3. Make sure you're using release build, not debug

---

## 📱 Quick Commands Reference

```bash
# Clean build
flutter clean

# Get dependencies
flutter pub get

# Build app bundle (RECOMMENDED)
flutter build appbundle --release

# Build APK
flutter build apk --release

# Build split APKs (smallest)
flutter build apk --release --split-per-abi

# Install on connected device
flutter install
```

---

## 💡 Tips for Success

1. **Start with Internal Testing**: Upload to internal track first to test purchases
2. **Test In-App Purchases**: Add your account to license testing
3. **Monitor Crash Reports**: Check Play Console for crashes after launch
4. **Update Regularly**: Keep dependencies and Flutter SDK updated
5. **Backup Keystore**: Store `declutr-keystore.jks` in a safe place!

---

## 🔐 Security Reminder

**NEVER commit these files to Git:**
- `key.properties`
- `declutr-keystore.jks`
- Any file with passwords

They're already in `.gitignore` - keep them safe!

---

## 📊 After Launch

Monitor in Play Console:
- **Statistics**: Downloads, active users
- **Ratings**: User feedback
- **Crashes**: Fix bugs quickly
- **Revenue**: Ad earnings and purchases

Monitor in AdMob:
- **Earnings**: Daily ad revenue
- **Impressions**: How many ads shown
- **eCPM**: Earnings per 1000 impressions

---

Good luck with your launch! 🚀
