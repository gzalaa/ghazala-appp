# GHAZALA Flutter App

This is the new Flutter application root. The existing web application remains at the repository root.

## Migration status
- New root: `ghazala_app/`
- Previous root: `mobile/` (kept intact during the staged migration)
- Target architecture: modular feature-first structure documented below.
- Do not remove `mobile/` until every source file, native configuration, asset, and platform setting has been copied and verified.

## Target layout

```
ghazala_app/
  lib/
    main.dart
    app/
      theme/
      routes/
    core/
      widgets/
      services/
    features/
      explore/
      room/
      gifts/
      gift_stage_3d/
      feed/
      games/
      wallet/
      profile/
      settings/
  assets/
    brand/
    animations/
    3d/
  android/
  ios/
```

## Important constraints
- Keep the existing web client untouched.
- Reuse the existing Supabase project and current authenticated API/RPC contracts.
- Keep LiveKit credentials server-side; the app must use the existing authenticated token Edge Function.
- No changes to balances, VIP rules, payment activation, or database schema as part of this folder migration.
- Do not add song/document uploads. Room music is live-shared by the room owner or authorized moderators.
- Full device testing and domain deployment remain deferred until the agreed final stage.

The original `mobile/` directory is intentionally retained until the migration is complete.
