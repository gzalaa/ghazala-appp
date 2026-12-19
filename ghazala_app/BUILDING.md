# Android and iOS project setup

The Flutter application source is in this directory. The native folders already
contain Ghazala-specific integration code (Android audio capture bridge,
Android manifest, iOS AppDelegate and privacy descriptions).

## Generate the standard platform project files

Install Flutter 3.38.5 (stable), Android Studio/Android SDK for Android builds,
and Xcode plus CocoaPods for iOS builds. Then run:

```bash
bash tool/bootstrap_platforms.sh
```

This invokes Flutter's own project generator and adds an explicit AndroidX Core dependency for the native playback-capture foreground service. It uses:

- Android package / iOS bundle identifier: `com.ghazala.app`
- Flutter project name: `app`
- Platforms: Android and iOS

The generator supplies version-matched Gradle wrapper/build files and the
Runner Xcode project/workspace. Existing Ghazala-specific Dart and native
integration files are retained; review the generated diff before accepting
any platform-file changes.

## Build outputs

Android debug APK:

```bash
flutter build apk --debug \
  --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

iOS Simulator build (does not require distribution signing):

```bash
flutter build ios --simulator --no-codesign
```

A GitHub Actions workflow at `.github/workflows/mobile-build.yml` performs
these scaffold, dependency-resolution, analysis and build steps and uploads
the Android debug APK and iOS Simulator app as short-lived build artifacts.
The CI builds intentionally omit Supabase credentials; the app displays its setup notice until runtime build defines are supplied. Never put service-role keys or LiveKit API secrets in Flutter defines, source files, or app assets.

## Still separate from a simulator build

- A signed Android release / Play Store bundle requires a separately managed
  Android signing key and release configuration.
- An iPhone installable distribution IPA requires Apple signing credentials,
  provisioning profiles and the intended Apple Developer team.
- The iOS ReplayKit broadcast extension for room music capture is not yet
  implemented. The current iOS target is the Flutter app and its existing
  LiveKit microphone/room integration.
- The Android playback-capture bridge is present in source but still needs
  an actual Android build and device validation before it can be connected
  to LiveKit as a separate published audio track.
- No store submission, public deployment, or paid service activation is
  performed by this workflow.
