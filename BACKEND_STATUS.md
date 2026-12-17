# GHAZALA backend status

Last checked: 2026-12-17

## Existing Supabase project
- Project: `غزالة`
- Region: `eu-west-1`
- Status at last check: `ACTIVE_HEALTHY`
- Project ref: `febcaompqtklccrkfmrp`

## Existing database modules
The existing database already includes profiles and role hierarchy, agencies and memberships, rooms and seats, follows and friendships, conversations and messages, gift catalog and gift events, gift revenue allocations, wallets and immutable ledger entries, top-up orders and webhook event records, withdrawal requests, host activation and target tiers, PK battles, VIP entitlements, achievements, notifications, reports and moderation blocks, staff assignments and admin audit events.

## New backend change applied on 2026-12-17
Migration: `ghazala_video_rooms_and_fixed_pk_duration`

- Added `rooms.room_mode` with `voice` and `video` values. Existing rooms default to `voice`.
- Expanded the database room capacity ceiling to 30. The room creation RPC still limits ordinary room sizes to 2, 4, 6, 10, and 20. A 30-seat room remains restricted to Super Admin.
- Added `platform_feature_flags.video_rooms_enabled`, initially false.
- Added `ghazala_create_room_with_mode`; video rooms cannot be created until Super Admin enables the platform feature.
- Tightened `ghazala_create_pk_battle` so every PK battle is exactly five minutes.

The migration was applied and verified through database inspection. The feature flag remains disabled until explicit Super Admin activation.

## Security notes
- RLS is enabled on the public tables inspected.
- The critical-severity Supabase security issue check returned no findings at the last check.
- Warning-level findings remain: some RLS policies can be optimized, and security-definer RPC exposure needs a careful permission-by-permission review. Do not mass-revoke RPC execution because authenticated app flows depend on selected functions.
- Never place the Supabase service-role or secret key in frontend code. Only the publishable key may be used by a public client.

## Not connected yet
- WebRTC/SFU live audio and multi-user video transport.
- Real user login screens wired to Supabase Auth.
- Mobile app shell and native push notifications.
- Payment provider credentials and verified webhooks.
- Actual camera/microphone participant signaling.
- Production gift animations and media assets.
- Production admin UI authorization and workflows.

The current HTML files are previews. They must not imply that payments, balances, broadcasting, or user sessions are live until those services are implemented and tested.
