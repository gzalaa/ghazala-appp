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

The app should request sensitive permissions only when the user opens the feature that needs them. Use the system Photo Picker for selecting photos and videos. Do not add a document manager, document upload, or song-file upload feature. Room music is intended to be shared live from the room owner's or an authorized moderator's phone, not uploaded into GHAZALA.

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

For images/videos, use Android Photo Picker. Do not add Storage Access Framework, document upload, `READ_MEDIA_AUDIO`, or `MANAGE_EXTERNAL_STORAGE` for a file-upload workflow. Live room music capture on Android requires a separate, explicit system playback-capture consent flow (MediaProjection) and is subject to Android's playback-capture policy; some apps/audio streams cannot be captured. Do not start capture without the user's explicit OS consent.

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

The add-to-library key is needed only for a feature that saves media into Photos; remove it if the app will never save media there. Do not add a document picker, song-file upload, or Apple Music library integration. Live room music capture on iOS requires a ReplayKit broadcast extension and explicit user action; capture availability and other-app audio restrictions must be verified before implementation.

### Permission behavior
- Ask for camera and microphone permission only when starting capture or joining a publish-enabled audio/video experience.
- Ask for photo access only when the user chooses to select media; prefer the operating system's limited-selection picker.
- Do not provide a document or song-file picker.
- Live room music is shared only by the room owner or an authorized moderator, using a platform-approved live audio-capture flow with explicit operating-system consent.
- Handle denied/restricted permissions gracefully and let the user continue using unrelated app features.
- Do not request camera, microphone or media permissions at first app launch.

## LiveKit audio integration
- Flutter client dependency: `livekit_client: 2.15.0`.
- `GhazalaLiveKitRoomService` obtains short-lived room tokens from the existing `ghazala-media-token` Edge Function using the signed-in Supabase session.
- LiveKit API key/secret and the server URL remain server-side; no credentials are embedded in Flutter.
- Public listeners connect with subscribe-only grants. The Edge Function grants publishing only to the room owner or an eligible, non-moderation-muted seated member.
- Before enabling the local microphone, Flutter calls `ghazala_set_my_room_mic_state`; mute/unmute and disconnect synchronize the existing room-seat mic state.
- Remote audio is handled by the LiveKit Flutter SDK after connection/subscription.
- Live room music sharing is a separate, not-yet-implemented capability: the owner/moderator starts an OS-approved live playback-capture session, and the captured audio must be published as a separate LiveKit audio source. Do not promise capture of protected or non-capturable third-party audio. Other room members are listeners only.
- Native platform folders are not yet generated. After `flutter create --platforms=android,ios .`, apply the Android and iOS entries above. Background audio mode is not enabled yet.
- Do not run a practical multi-device audio, camera or media-upload test before domain deployment.
