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

Discovery/rooms, messaging, voice media, wallet operations, and payments are not enabled by this initial scaffold. Full functional testing remains deferred until the app is deployed to its domain, as requested.
