# GHAZALA Mobile (Flutter)

This folder contains the separate Flutter client. The existing HTML web client remains at the repository root and is not replaced.

## Requirements
- Flutter stable with Dart 3.3+
- Supabase project credentials supplied at build/run time

## Run
```sh
cd mobile
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://febcaompqtklccrkfmrp.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

Never use a Supabase service-role or secret key in the mobile application.

## Current implementation
- Arabic RTL app shell and dark GHAZALA theme
- Supabase email/password sign-in and sign-out
- Bottom navigation shell
- Bag screen reads the signed-in user's inventory through `ghazala_get_my_inventory_v3`
- Equip/unequip actions call the existing inventory RPC contracts

Room audio uses the existing authenticated `ghazala-media-token` Edge Function and LiveKit Cloud. The mobile client never receives LiveKit API credentials. The room seat RPC remains authoritative for microphone publishing. The Android/iOS platform runner folders are not yet present in this repository; generate them with `flutter create --platforms=android,ios .` from this folder before native builds, then apply the permissions below. Full functional audio, camera and media-upload testing remains deferred until the app is deployed to its domain, as requested.

## Native permissions: microphone, camera, photos, videos and audio files

The app should request sensitive permissions only when the user opens the feature that needs them. Use the system Photo Picker / document picker for selecting photos, videos, songs and other files. This avoids requesting broad access to the entire device library or Android's all-files permission.

### Android

Add the following permissions as direct children of the generated `<manifest>` in `mobile/android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
<uses-permission android:name="android.permission.CHANGE_NETWORK_STATE" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
```

For media selection, use Android Photo Picker for images/videos and Storage Access Framework (system document picker) for songs/audio and other files. These user-selected picker flows do not require `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_AUDIO`, or `MANAGE_EXTERNAL_STORAGE`. Do not add all-files access just to upload a file. If a future feature genuinely needs direct, continuous access to the whole media library, review the current Android version-specific permission rules before adding those permissions.

### iOS

Add these keys inside the generated `<dict>` in `mobile/ios/Runner/Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>تحتاج غزالة إلى الميكروفون للمشاركة في الغرف الصوتية.</string>
<key>NSCameraUsageDescription</key>
<string>تحتاج غزالة إلى الكاميرا لالتقاط الصور أو تسجيل الفيديو عند اختيارك ذلك.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>تحتاج غزالة إلى الوصول إلى الصور لاختيار صورة أو فيديو ومشاركته داخل التطبيق.</string>
<key>NSPhotoLibraryAddUsageDescription</key>
<string>تحتاج غزالة إلى حفظ الصور أو الفيديوهات على جهازك عندما تطلب ذلك.</string>
```

The add-to-library key is needed only for a feature that saves media into Photos; remove it if the app will never save media there. Use the iOS document picker for songs/audio and other files rather than requesting full Apple Music library access. Do not add `NSAppleMusicUsageDescription` unless a dedicated Apple Music library integration is actually implemented.

### Permission behavior
- Ask for camera and microphone permission only when starting capture or joining a publish-enabled audio/video experience.
- Ask for photo access only when the user chooses to select media; prefer the operating system's limited-selection picker.
- Open the system file picker for songs, audio recordings and documents.
- Handle denied/restricted permissions gracefully and let the user continue using unrelated app features.
- Do not request camera, microphone or media permissions at first app launch.

## LiveKit audio integration
- Flutter client dependency: `livekit_client: 2.15.0`.
- `GhazalaLiveKitRoomService` obtains short-lived room tokens from the existing `ghazala-media-token` Edge Function using the signed-in Supabase session.
- LiveKit API key/secret and the server URL remain server-side; no credentials are embedded in Flutter.
- Public listeners connect with subscribe-only grants. The Edge Function grants publishing only to the room owner or an eligible, non-moderation-muted seated member.
- Before enabling the local microphone, Flutter calls `ghazala_set_my_room_mic_state`; mute/unmute and disconnect synchronize the existing room-seat mic state.
- Remote audio is handled by the LiveKit Flutter SDK after connection/subscription.
- Native platform folders are not yet generated. After `flutter create --platforms=android,ios .`, apply the Android and iOS entries above. Background audio mode is not enabled yet.
- Do not run a practical multi-device audio, camera or media-upload test before domain deployment.
