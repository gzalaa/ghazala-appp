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


## Room moderator management
- Flutter room UI now lets the room owner appoint up to 10 moderators from members currently seated in the room, edit the supported permissions (kick, room password, clear chat), and remove moderators.
- Client mutations call the existing `ghazala_assign_room_moderator` overload with the explicit `can_clear_chat` argument and `ghazala_remove_room_moderator`; the database remains authoritative for owner-only access, active-member eligibility, and the 10-moderator limit.
- `admin_audit_events` is a general staff audit table, not a room-kick history. The current `ghazala_room_moderator_kick` function does not write a room-specific audit event, so the app does not display a fabricated kick log. No new audit table or database function was added.
- Moderator management and room actions have not been runtime-tested with multiple accounts. Defer practical tests until the domain deployment stage.

## Security notes
- RLS is enabled on the public tables inspected.
- The critical-severity Supabase security issue check returned no findings at the last check.
- Warning-level findings remain: some RLS policies can be optimized, and security-definer RPC exposure needs a careful permission-by-permission review. Do not mass-revoke RPC execution because authenticated app flows depend on selected functions.
- Never place the Supabase service-role or secret key in frontend code. Only the publishable key may be used by a public client.

## Mobile status — 2026-12-19
- Flutter includes Supabase Auth login and account registration. Registration sends `display_name` and `preferred_language` metadata; the existing Auth trigger creates the profile and wallet. Real sign-up/login confirmation remains deferred to the domain-stage end-to-end test.
- Flutter uses `livekit_client: 2.15.0` and calls the existing `ghazala-media-token` Edge Function for native voice-room connections. Microphone starts muted; explicit user action is required to unmute.
- Android playback capture and PCM-to-Dart bridge are source-controlled, but a dedicated native WebRTC audio source and LiveKit music-track publication are not implemented. iOS ReplayKit broadcast extension and native publishing path are also outstanding.
- Android Gradle and iOS Xcode project scaffolds are incomplete; no Flutter build/analyze result is claimed because the required toolchain is not available in the current environment.
- Practical multi-account, audio/video, and full end-to-end tests remain deferred until after domain deployment.
- Native push notifications, payment provider credentials and verified webhooks, production gift animation integration, and broader admin workflows remain outstanding.

The current HTML files are previews. They must not imply that payments, balances, broadcasting, or user sessions are live until those services are implemented and tested.

## Additional verified migration
Migration: `ghazala_auth_profile_wallet_bootstrap`

- A private-schema trigger now runs after a new Supabase Auth user is created.
- It creates the matching `public.profiles` record and initial `public.wallets` record.
- User-selected display name and Arabic/English preference are copied from sign-up metadata with safe defaults.
- The trigger function is not executable by public client roles directly.
- Trigger definition was verified after migration. A real sign-up test still requires using an actual test account through the app.

## Latest critical security check
The Supabase critical-severity security check returned no findings after the migration. Warning-level items remain and still need careful review.


## Live media integration — 2026-12-17

- Deployed Supabase Edge Function `ghazala-media-token` (JWT verification enabled).
- The function authenticates the Supabase user, checks suspension status, verifies the room is live and matches the requested mode, requires owner/seat membership, and only issues video tokens when `video_rooms_enabled` is enabled.
- The browser video page now uses LiveKit Client SDK, requests a short-lived room token from the Edge Function, and provides participant video/audio tracks, microphone mute, camera toggle, and leave controls. Viewers receive subscribe-only tokens; seated users/owners can publish.
- Voice rooms now use the same authenticated LiveKit token service for live audio, with join/listen, microphone mute, and leave controls. The seat mute indicator is synchronized through a self-only database RPC.
- The room directory routes video rooms to `video-room.html?id=...`; voice rooms continue to `room.html?id=...`.
- The platform video feature flag is currently **disabled**. No video session can start until Super Admin enables it.
- LiveKit credentials are not yet configured. Set these Edge Function secrets in Supabase before testing: `LIVEKIT_URL`, `LIVEKIT_API_KEY`, and `LIVEKIT_API_SECRET`. Keep them server-side only. The Supabase Edge Function runtime provides `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY`.
- Until those secrets are set and a two-device test succeeds, multi-user media is **implemented in code but not operationally verified**. Do not announce video broadcasting as launched.

## Video-room access and code audit — 2026-12-17

- Confirmed the media-token Edge Function issues subscribe-capable tokens to authenticated users for public video rooms even when they do not own or occupy a seat. Publishing remains limited to the room owner or a seated member.
- Private/password-protected rooms still require owner/seat membership; the token service rejects other users.
- Audited the video page and fixed missing JavaScript state declarations for `canPublish` and `audioEls`, which previously caused runtime errors during audio-track handling and permission setup.
- Added cleanup of participant video tiles when a participant's video track is unpublished.
- Confirmed the database flag `video_rooms_enabled` is currently `false`. It was deliberately not enabled; video-room creation and joining remain blocked until the platform administrator activates it.
- LiveKit server credentials and a two-device end-to-end test remain outstanding. Therefore viewer permissions are implemented in the token logic, but live video is not yet operationally verified.
- Note: room chat RLS currently limits reading messages to the room owner or seated users; a public video viewer may not be able to read room chat until the chat access model is deliberately updated.

## Public room viewers, chat, and video routing audit — 2026-12-17

- Applied Supabase migration `ghazala_public_room_viewer_chat_access`.
- Added `private.can_participate_room_chat(uuid)`: authenticated users can read/send chat in live public rooms that have no password; private or password-protected rooms still require the owner or a seated member. Suspended accounts are blocked from reading and sending chat.
- Updated `ghazala_send_room_message` to use the same room-access rule and preserve the per-room chat mute check and 1,000-character limit.
- Updated the room-message SELECT policy to match that access rule, enabling Realtime chat updates for eligible viewers.
- Added a chat panel to `video-room.html`, including message history, send action, mute handling, and Realtime refresh. Voice-room chat copy now clarifies that public-room viewers can participate.
- Fixed `room-create.html`: newly created video rooms now route to `video-room.html`; voice rooms continue to route to `room.html`.
- Updated `ghazala-media-token` to version 4. LiveKit data-channel publishing is now limited to users who can publish media; viewer tokens remain subscribe-only.
- Re-verified the video page's chat initialization and Realtime subscriptions, the create-page video route, and the room-message RLS policy.
- Supabase critical-severity checks returned no findings after the migration. Warning-level performance/security findings remain and need a deliberate, function-by-function review; no broad permission revocations were made.
- Video feature flag remains disabled, and LiveKit secrets are still not configured. No real broadcast or two-device test has been claimed.

## Admin dashboard read-only integration — 2026-12-17

- Added `ghazala_admin_dashboard_summary()`, a read-only SECURITY DEFINER RPC that requires the existing `audit.read` staff permission (Super Admin is authorized through the existing permission helper).
- The summary returns aggregate counts only: profiles, live rooms, pending withdrawals, open/reviewing reports, pending payment orders, active agencies, and the video feature-flag state. It does not expose user records or financial destinations.
- The `admin.html` page now checks Supabase Auth and `get_my_staff_session_context()`, blocks non-authorized accounts, and loads live summary values from the RPC.
- The dashboard is read-only. No financial approvals, payouts, account suspensions, or feature-flag changes are exposed from this page.
- The report count uses the actual `report_status` enum values `open` and `reviewing`.
- This UI and RPC have been deployed, but an authenticated Super Admin/admin test session has not yet been used to verify the rendered dashboard.

## Wallet read-only integration — 2026-12-17

- Replaced the hard-coded sample coin balance in `wallet.html` with the signed-in user's own `wallets` row.
- Added the host earnings balance in EGP and the latest 20 entries from the user's own `wallet_ledger`, using existing row-level security.
- Logged-out users are asked to sign in; the page no longer presents a fake sample balance.
- Top-up and withdrawal buttons remain non-operational notices. No payment provider, cash-out execution, or external money movement has been enabled.

## Room gifts UI integration — 2026-12-17

- Added gift selection, recipient selection (room owner or occupied seat), and quantity controls to both voice and video room pages.
- Both pages call the existing `ghazala_send_gift` SECURITY DEFINER RPC with a fresh idempotency key. The RPC checks room/recipient membership, blocks self-gifting and blocked relationships, checks active catalog items and sender balance, and records the immutable gift event and sender ledger debit.
- Verified existing database triggers: every gift creates a recipient notification, applies the configured 70/30 creator/platform revenue allocation, credits the creator's EGP earnings ledger, and contributes to an active PK round when the recipient is one of its hosts and the gift timestamp falls inside the round.
- Confirmed the catalog includes the premium `غزالة` gift at 1,000,000 coins.
- Gift sending is wired but has not been tested with real authenticated accounts and funded wallets. Production gift animation assets/effects are still pending; no fake animation is shown as completed.

## Public profile and follow integration — 2026-12-17

- `profile.html` now supports viewing the signed-in user's own profile or another member through `profile.html?id=<user-uuid>`.
- Visitor mode is derived from the target account; visitors cannot reveal the owner's wallet or edit controls.
- Added follow/unfollow buttons using the existing block-aware `ghazala_follow_user` and `ghazala_unfollow_user` RPCs.
- Added `ghazala_public_profile_summary(uuid)` as an authenticated, read-only RPC exposing only public counts (followers, following, gifts received), follow state for the current viewer, and active public achievements. It rejects suspended targets and blocked user relationships.
- Owner-only wallet values remain loaded directly from the owner's RLS-protected wallet row.
- The profile's own gift history and active achievements are now rendered from database records. The frame inventory is not yet represented by a database table, so the frame tab remains explicitly marked as not connected.
- Visitor-profile and follow flows are wired but still need testing with two real accounts.

- Added a Super Admin-only control in `admin.html` to enable/disable `video_rooms_enabled`. The browser update is protected by the existing database RLS policy, records `updated_by`, and writes an audit event through `write_admin_audit_event`. The control is not shown to other staff roles.
- The video feature remains disabled in the database until a Super Admin deliberately presses the control and confirms the change.

## Initial Super Admin account setup — 2026-12-17

- At the last live database check, the project had zero Auth users and zero profile rows; `ahmedtonny88@gmail.com` was not registered yet.
- The one-time database routine `public.bootstrap_first_super_admin()` verifies `auth.uid()`, the confirmed email, and the absence of an existing active Super Admin; it then promotes only that user, creates a global `staff_assignments` row, and writes an audit event under an advisory transaction lock.
- The routine is called by the ACTIVE `bootstrap-first-super-admin` Edge Function (version 2, JWT verification enabled). The function independently checks the authenticated user's confirmed email and returns idempotent success if that same account is already the active Super Admin, avoiding a misleading error on later logins.
- `auth.html` now invokes that Edge Function automatically after the requested email signs in, and displays the admin link only after the response user ID and role match the signed-in user.
- The account still must be registered and email-confirmed by its owner. Never insert directly into `auth.users`, request a password in chat, or manually grant the role to an unverified identity.
- The `video_rooms_enabled` feature flag remains false. The auth flow and bootstrap have not yet been exercised with a real account.


## Room UI and Realtime audit — 2026-12-17

- Audited `auth.html`, `index.html`, `room-create.html`, `room.html`, and `supabase.js` against the live Supabase schema.
- Confirmed the create-room page calls the existing `ghazala_create_room_with_mode` RPC with the correct arguments. The database enforces the allowed seat counts and keeps video-room creation blocked while `video_rooms_enabled` is false.
- Fixed a literal backslash-n sequence in `room.html` that appeared between JavaScript function declarations and could prevent the module script from parsing. GitHub commit: `ef99650b37be5440f362ba8dd8e1c602e4fae5dc`.
- Found that `room.html` subscribed to Realtime changes for `room_moderators`, but that table was missing from the `supabase_realtime` publication. Applied migration `add_room_moderators_to_realtime` and verified the table is now included.
- Confirmed authenticated-only execution grants for the room creation, seat claim, room chat, and microphone-state RPCs; no anonymous execution grant was found for these functions.
- Confirmed room seats and room messages are in Realtime. Real sign-in, room creation, multi-user chat, and audio behavior still require authenticated test accounts; LiveKit secrets and two-device testing remain outstanding.


## Video-room script and chat permission audit — 2026-12-17

- Fixed two literal backslash-n sequences before async function declarations in `video-room.html`; they are now real line breaks. GitHub commit: `299b816dc65affede00f160f2ba82b39f0b12dd6`.
- Verified the video page calls the existing room chat and gift RPCs with their current argument names.
- Reviewed the database chat RPC: it requires an authenticated, non-suspended user, checks the shared public/private room participation rule, enforces the per-room mute record, and limits messages to 1,000 characters.
- Reviewed room chat mute and moderator kick RPCs: only the room owner or a moderator with the corresponding permission can perform those actions; the owner cannot be muted/kicked through these functions.
- Confirmed the password-aware seat-claim RPC exists separately from the ordinary seat-claim RPC. The room page uses the password-aware flow for joining; the create page uses the ordinary claim only to auto-claim the creator's own seat.
- Remaining validation is runtime testing with real authenticated accounts. No live media, video feature activation, or payments are claimed as operational.


## Follow-up audit — 2026-12-18

- The deployed GitHub Pages workflow for the latest admin-screen change completed successfully (upload and deploy jobs both succeeded).
- The user confirmed that the voice/audio feature works in their current test on the deployed app. This confirms a successful user-side test, but does not by itself certify multi-device concurrency, long-session stability, or all microphone permission combinations.
- Supabase confirms `ghazala-media-token` is ACTIVE at version 7. The previous 503 log referenced version 5 and is not evidence of a current version-7 failure.
- Added the missing Reports entry point to the Super Admin dashboard and added the missing Arabic label for the agency-control section.
- Removed one verified duplicate partial unique index on `agencies.agency_code`; the remaining unique index preserves the same uniqueness rule.
- Optimized 19 RLS policy expressions by wrapping direct `auth.uid()` calls in scalar SELECTs. Post-change Supabase performance checks no longer report Auth RLS Initialization Plan warnings.
- Consolidated the two multiple-permissive SELECT policy pairs without changing their effective access rules: the gift-event audience policy already included sender/recipient access, and the withdrawal policy now combines owner access with the existing `wallet.payout.manage` permission. Post-change Supabase performance checks report no findings.
- The latest critical-severity Supabase security check returned no findings. Warning-level security findings remain, including SECURITY DEFINER RPC execution exposure and disabled leaked-password protection. These require function-by-function authorization review; no broad EXECUTE revocations were applied.
- Payment processing and withdrawals remain disabled. Video rooms remain disabled. Do not treat the HTML web preview as a native Android/iOS release.
- Remaining release validation: two-account voice/chat/friend tests, gift and PK accounting with funded test wallets, profile and inventory rendering, admin/CS/BD workflows, VIP catalog artwork, and device-specific mobile testing.

## Gift revenue allocation correction — 2026-12-18

- Found a backend accounting mismatch: the gift revenue trigger was allocating only 70% to the host and the remaining 30% to the platform, while the current financial-settings row is configured for creator 70%, agency 11.5%, BD 1.5%, and platform net 17%.
- Replaced `private.allocate_gift_revenue_shares()` in the live database. The trigger now reads the approved percentages and withdrawal conversion rate from `platform_financial_settings`, records all split fields in `gift_revenue_allocations`, and credits eligible agency-owner and assigned-BD earnings to their EGP wallet balances with separate idempotent commission ledger entries.
- Agency/BD shares are only assigned when the creator belongs to an active, non-platform-owned agency with commissions enabled. If there is no eligible agency or no assigned BD, the unassigned share remains with platform net. Platform-owned agencies do not receive a private agency commission.
- The creator's 70% remains unchanged. Gift sending, coin debit, PK support, EXP, and gift notifications continue through the existing gift-event trigger chain; the gift-revenue trigger is still attached.
- Verification: the live function contains agency-credit, BD-credit, platform-net, and configured-rate logic; the gift trigger remains installed. A 1,000,000-coin accounting check yields 700,000 creator coins / EGP 3,500, 115,000 agency coins / EGP 575, 15,000 BD coins / EGP 75, and 170,000 platform-net coins / EGP 850, using the current EGP 5,000 per million withdrawal valuation.
- The allocation table had zero existing rows when corrected, so no historical gift allocations or balances were rewritten. This was a database function update; no real-money payout or external payment processing was activated.
- Still required: end-to-end test with separate funded sender, host, agency-owner, and BD test accounts before declaring the distribution flow fully runtime-tested.

- PK award gap is now addressed in the live database: `ghazala_finalize_pk_battle` grants the winner a dedicated frame and the `بطل PK` achievement, both expiring one month after the battle is finalized. Ties grant no winner reward. The award frame is excluded from store sales (`is_active=false`) and is added directly to the winner's inventory.
- Currency note: the current wallet and gift-allocation schema stores creator/commission earnings in EGP. The separately confirmed USD exchange-rate setting (55 EGP/USD, changeable) is not yet represented as a historical rate snapshot in the allocation schema. Treat the EGP balances as the current implementation, not as a completed USD-ledger design; do not activate withdrawals until the currency ledger and rate-history design is reconciled.

## PK winner rewards — 2026-12-18

- Added original SVG frame asset `assets/frames/frame-pk-champion.svg` and confirmed it is readable from the GitHub repository.
- Added the non-sale catalog record `pk_champion_monthly` (frame, inactive for purchase) and the active achievement `pk_champion_monthly` titled `بطل PK`.
- Updated the live `public.ghazala_finalize_pk_battle(uuid)` function. After a valid battle ends, it records the winner and grants that winner the PK frame in `user_inventory` plus the PK title in `user_achievements`, each expiring one month after finalization. A tie grants no award. Existing participant/super-admin authorization and end-time checks remain in place.
- The current profile UI already loads inventory and achievements, and the inventory RPC resolves the frame asset by item code. The new frame is not equipped automatically; the winner can equip it from the bag.
- Verification: achievement and frame catalog records exist; the finalization function contains both awards; `authenticated` can execute it while `anon` cannot. GitHub Pages deployment for the new frame asset completed successfully (workflow run 50221738031).
- No real PK battle was finalized as a test and no existing user received a reward during this change. End-to-end award behavior still needs a controlled test battle with test accounts.

- Updated `profile.html` to display the latest active achievement title as a compact badge under the account name. It uses the existing `ghazala_public_profile_summary` response and therefore automatically displays the monthly `بطل PK` title while it is active. Commit `2ec7bc44323b4aae666f4708c57a733e0265d653`; GitHub Pages deploy run `50221903191` completed successfully.


## Messaging and notification access review — 2026-12-18

- Reviewed the live RLS policies for `friendships`, `conversations`, `conversation_members`, `messages`, `notifications`, and `user_blocks`. All six tables have RLS enabled; their current participant/owner predicates remain in place.
- Found that authenticated clients had a direct `INSERT` grant on `messages`. Although the table policy checked membership and sender identity, direct inserts bypassed the `ghazala_send_message` RPC's message-length and block checks. Revoked direct INSERT from `authenticated`; message sending remains available through the authenticated-only SECURITY DEFINER RPC, which checks membership, blocks, non-empty body, and the 4,000-character limit.
- Found the notification UI's “تمت القراءة” action had an UPDATE policy but no UPDATE table/column grant. Granted authenticated users UPDATE on `notifications.read_at` only, preserving their inability to edit notification content or ownership.
- Verification query confirmed: direct message INSERT = false; notification read_at UPDATE = true; notification title UPDATE = false; authenticated RPC execute = true; anon RPC execute = false.
- No friend-request or hide-request behavior was changed. Hiding a request still only hides it in the current UI and does not reject/delete it. No live message, friendship, or notification data was created or altered for testing.


## Public profile equipped-frame correction — 2026-12-18

- Found that profile initialization called the current-user cosmetics RPC even when viewing another account. The profile renderer also suppressed frames for visitors, so other users' equipped frames were not shown.
- Added `ghazala_get_public_equipped_frame(uuid)`, which returns only one currently equipped, unexpired frame for the requested profile. It requires authentication, rejects suspended/missing profiles and either-direction blocks, and does not expose the target user's inventory.
- Granted EXECUTE to `authenticated` only; revoked PUBLIC and anon. Verification confirmed authenticated=true, anon=false, and both suspension/block checks are present.
- Updated `profile.html` to load the requested profile owner's public frame and render it on visitor profiles as well as the owner's own profile. Existing owner-only bag/equip/unequip paths remain unchanged.
- No inventory records or equipped items were modified.


## Gift transaction safeguards and premium artwork — 2026-12-18

- Hardened `ghazala_send_gift`: both sender and recipient must have an existing, non-suspended profile before any wallet debit or gift event is created.
- Preserved the existing gift price lookup, quantity bounds, two-way block check, live-room recipient check, wallet row lock, balance check, idempotency key, gift event insert, and wallet ledger insert.
- Re-verified authenticated EXECUTE = true, anon EXECUTE = false, sender/recipient active-account checks present, idempotency preserved, and wallet locking preserved.
- Added original vector artwork at `assets/gifts/ghazala-premium.svg` and wired it into the room gift picker and premium gift event. The gift remains priced at 1,000,000 coins; no coin prices or payment settings were changed.
- No live wallets, gift events, or user balances were changed during verification. Full end-to-end gifting with separate test accounts remains pending.


## Inventory equip hardening — 2026-12-18

- Hardened `ghazala_equip_inventory_item` to require the authenticated owner's profile to exist and not be suspended before equipping cosmetics.
- Expired or invalid-duration inventory items are now marked expired and unequipped, and the function returns a structured `ok:false` result rather than raising after the update (which would roll back the expiry update).
- Updated `profile.html` to handle that result and refresh the inventory instead of falsely treating an expired item as equipped.
- Verified authenticated EXECUTE remains enabled and anon EXECUTE remains disabled; verified the active-account check and structured expired-item response are present.
- The existing unequip handler was confirmed present and calls the owner-scoped `ghazala_unequip_cosmetic` RPC. No inventory rows or user cosmetics were changed during this check.


## Room-seat and PK active-account checks — 2026-12-18

- Hardened `ghazala_claim_room_seat` to require an existing, non-suspended profile; the prior check only rejected a profile explicitly marked suspended, which could let an authenticated account with no profile pass that one gate.
- Hardened `ghazala_create_pk_battle` to require both hosts to have existing, non-suspended profiles before a PK can be started.
- Preserved public/private room checks, owner-only PK initiation, opponent seat requirement, block checks, 5-minute PK duration, active-PK prevention, and seat locking/occupancy behavior.
- Verified authenticated EXECUTE remains enabled and anon EXECUTE disabled for both RPCs; verified the new active-profile checks are present.
- No seats or PK battles were created or changed during verification.


## Admin and agency RPC authorization review — 2026-12-18

- Reviewed the live definitions, execution grants, and fixed search paths for `bootstrap_first_super_admin`, `agency_manage_host`, `cs_apply_action`, `ghazala_admin_dashboard_summary`, `ghazala_claim_room_seat`, and `ghazala_create_pk_battle`.
- All six functions are SECURITY DEFINER with an explicit `search_path` (`pg_catalog, public, auth, pg_temp`); authenticated EXECUTE is enabled and anon EXECUTE is false.
- `bootstrap_first_super_admin` remains a guarded one-time bootstrap: it requires an authenticated user, a confirmed exact allowlisted email, a transaction advisory lock, and no existing active Super Admin. No bootstrap was invoked and no roles were changed.
- `ghazala_admin_dashboard_summary` checks the existing `audit.read` staff permission before returning aggregate counts only.
- Rechecked the room-seat and PK functions: both require active profiles, and the PK function remains restricted to the live room owner, an unlocked opponent seat, no block, and exactly five minutes.
- Found that `cs_apply_action` previously allowed a CS-authorized staff member to target privileged staff/agency roles. Updated it to lock the target profile row and reject moderation actions against `super_admin`, `admin`, `bd`, `vip_staff`, `cs`, `agency_owner`, `agency_staff`, and `moderator`. Ordinary user/host moderation actions and permanent-ban requests still follow the existing workflow; permanent bans remain pending Super Admin approval.
- Updated `agency_manage_host` to lock the target profile row before checking agency membership and applying add/remove changes, serializing concurrent membership changes for the same account. The existing unique index `agency_members_one_agency_per_user_uidx` continues to enforce one agency membership per user.
- Post-change verification confirmed both modified functions retain authenticated EXECUTE, deny anon EXECUTE, and use the fixed search path; row locking is present in both, and the CS protected-role guard is present.
- No user accounts, agency memberships, balances, staff assignments, or moderation records were changed during verification. No end-to-end workflow was run with real staff/agency accounts.
- The Supabase security advisor still reports warning-level SECURITY DEFINER exposure for 84 authenticated-callable functions, plus disabled leaked-password protection. These are not equivalent to anonymous access: each function needs an individual decision about whether authenticated invocation is intentional and whether its internal authorization is sufficient. No mass revocation was performed.


## Room gift artwork completion — 2026-12-18

- Created ten original, matching SVG gift illustrations: rose, heart, crown, diamond, car, rocket, castle, lion, yacht, and galaxy under `assets/gifts/`.
- Kept the existing premium `ghazala-premium.svg` artwork for the 1,000,000-coin Ghazala gift.
- Updated `room.html` so both the gift picker and the animated gift-event overlay use the corresponding artwork for every active catalog gift. Emoji fallbacks remain only for unknown future gift codes.
- Verified the live catalog still contains the same 11 active gift codes and the same coin prices (100 through 1,000,000); no catalog price, active state, or gift accounting rule was changed.
- Verified the artwork files are present in the repository and the GitHub Pages deploy workflow for the integration commit completed successfully (run 50223725747).
- Visual rendering and real-time multi-user gift delivery still require a signed-in, funded test session on devices; no end-to-end gift transfer was performed.


## Agency activation approval safeguards — 2026-12-18

- Reviewed the CS report/search/ban-request RPCs and agency-scope permission helper. CS report listing, user search, and report status changes require `cs.moderate`; pending permanent-ban requests are visible only to an active Super Admin; permanent-ban review locks the request, prevents self-approval, and requires an active Super Admin.
- Reviewed `has_agency_scope_permission`: it checks active account state, active agency state, the exact `agency.manage` permission, and the relevant Super Admin/admin-scope/BD-assignment/agency-owner/agency-staff relationship.
- Hardened `super_admin_approve_agency_activation`: it now locks the applicant profile, allows only a regular `user` or `host` to become an agency owner, rejects any existing agency or agency-membership assignment, and verifies an optional assigned BD is an active account with the `bd` role.
- Standardized its fixed search path to `pg_catalog, public, auth, pg_temp`. Verification confirmed authenticated EXECUTE=true, anon EXECUTE=false, owner-role and BD checks present, and row locking present.
- No activation request was approved or rejected, and no agency, profile, or membership data was changed during verification.
- Note for future review: `cs_search_users` currently clears expired temporary-suspension flags as part of its search RPC. This behavior is retained for now; confirm whether the expiration should instead be exclusively handled by the dedicated expiry routine before changing it.


## PK finalization and agency transfer hardening — 2026-12-18

- Hardened `ghazala_finalize_pk_battle` to require the caller's profile to exist and be active before allowing a participant or Super Admin to finalize. The battle row remains locked during finalization; only a live battle whose end time has passed can be finalized, and the frame/title reward remains one month. Verification confirmed authenticated EXECUTE=true, anon EXECUTE=false, active-caller guard and row lock present.
- Hardened `super_admin_transfer_user_agency`: only active regular users, hosts, or agency staff can be transferred; agency owners and all privileged staff roles are rejected. The target profile and destination agency are locked, the source membership is checked for consistency, and role/member_type mismatches are rejected. Regular users become hosts when assigned to an agency; existing host and agency staff roles/member types are preserved.
- Standardized `super_admin_reject_agency_activation` to the fixed search path `pg_catalog, public, auth, pg_temp`; it continues to lock the pending request and require an active Super Admin.
- Verification confirmed all three functions retain authenticated EXECUTE, deny anon EXECUTE, and use the expected guards/row locks. No PK battle was finalized and no agency membership/profile was transferred or changed during verification.
- PK rewards are still granted only when a participant or active Super Admin invokes the finalization RPC after the battle end time. No automatic scheduler/cron finalization is configured, and no multi-account end-to-end PK test has been run.


## Audio version 7 and bootstrap review — 2026-12-18

- Confirmed Supabase Edge Function `ghazala-media-token` is ACTIVE at deployed version 7 with JWT verification enabled. No redeploy or downgrade was performed.
- Confirmed `room.html` invokes the token function with `mode: "audio"` and imports `livekit-client@2.15.6`; the room flow connects to LiveKit, subscribes to remote audio tracks, exposes microphone controls to publishers, and supports leaving/reconnecting.
- Reviewed `ghazala_set_my_room_mic_state`: authenticated-only, requires the user's room seat (or live room ownership), locks the seat row, and prevents unmuting when moderation mute is active.
- Confirmed `video_rooms_enabled=false`; video remains disabled.
- Reviewed first Super Admin bootstrap: Edge Function version 4 is ACTIVE with JWT verification; it requires a verified email matching the single configured bootstrap account. The database RPC uses an advisory transaction lock, rejects a second active Super Admin bootstrap, verifies the same email, and writes an audit event. No bootstrap was invoked.
- No LiveKit secrets were read, printed, or changed. Runtime audio quality and multi-user behavior still need an authenticated multi-device test; deployment version alone does not prove that live audio is functioning end to end.


## Withdrawal readiness audit — 2026-12-18

- Reviewed `ghazala_request_withdrawal(text,text,text)`: authenticated-only, rejects anon, requires a tokenized destination reference and idempotency key, applies the 10-day activity gate, and creates a request record only; no payout provider execution occurs in this function.
- Direct client INSERT/UPDATE/DELETE is not granted on `host_activity_sessions`, `withdrawal_requests`, `gift_revenue_allocations`, `wallets`, or `wallet_ledger`; RLS is enabled on all five tables.
- Current active host targets are 250k, 500k, 1M, 1.5M, 2M, 2.5M, 3M, 4M, 5M, and 6M coins. Configured withdrawal conversion is 5,000 EGP per 1M coins.
- At audit time, `host_activity_sessions`, `withdrawal_requests`, and `gift_revenue_allocations` each contained zero rows. No activity-ingestion Edge Function is currently deployed; therefore verified 10-day activation cannot yet be exercised end-to-end.
- Two business-rule items remain unresolved before enabling withdrawals: the current request function calculates payout from the highest reached tier rather than clearly paying the full eligible balance, and `verified_minutes >= 120` does not itself prove two continuous hours unless the trusted ingestion pipeline guarantees that invariant. Do not change payout math or enable withdrawals until the owner confirms the deferred additional-target rule and trusted activity verification is implemented.
- No wallet balances, payout requests, or financial settings were changed during this audit.


## Automatic PK finalization — 2026-12-19

- Added private scheduler function `private.finalize_expired_pk_battles()`. It locks eligible live battles with `FOR UPDATE SKIP LOCKED`, finalizes each expired battle once, selects the winner by higher gift support, and leaves ties without a winner.
- Winning hosts receive the existing non-sale `pk_champion_monthly` frame and the active `pk_champion_monthly` achievement, each expiring one month after finalization. The existing authenticated participant/Super Admin finalization RPC remains unchanged.
- Scheduled the private function through Supabase Cron every minute as the postgres job owner. Execution is revoked from PUBLIC, anon, authenticated, and service_role; only the database scheduler owner can invoke it.
- Migration `20261219024616_ghazala_auto_finalize_pk_battles` applied successfully. A manual no-op invocation returned 0 because there were no expired live PK battles at test time; no user inventory, achievements, or PK rows were changed.
- The cron job is active. Its first scheduled execution succeeded at `2026-12-19 02:47:00+00` and returned `1 row` (the scheduled SELECT completed). No expired PK battle existed to finalize at that time. A controlled end-to-end battle with two test hosts is still required.


## Profile visitors — 2026-12-19

- Added `public.profile_visits` with daily deduplication per visitor/profile pair, UTC visit-day key, and recent-visitor index.
- Enabled RLS. Authenticated users can insert only visits where they are the visitor and cannot self-record; only the owner of a profile can read that profile's visitor rows. No public visitor data access was granted.
- Updated `profile.html` to record a visit when a signed-in user opens another member's profile (at most once per UTC day).
- Updated `messages.html` visitor shortcut to show the count and list recent visitors with avatar, display name, account code, and visit time. The list subscribes to Realtime inserts while open.
- Schema and RLS policies were verified through catalog queries. Security advisor did not report the new table as missing RLS policies. End-to-end browser test with a second account remains outstanding.
- The Events shortcut remains a placeholder; an events product workflow and its business rules have not yet been specified, so no event tables or assumptions were added.

## Notifications and room UI audit — 2026-12-19

- Updated `messages.html` to subscribe to the signed-in user's `notifications` rows through Supabase Realtime. New notifications and read-state changes now refresh the unread badge, and the open notification list refreshes while visible.
- Verified that `notifications` is already in the `supabase_realtime` publication and has owner-scoped SELECT and UPDATE RLS policies. No database migration was needed.
- Parsed the updated messages module script successfully. GitHub Pages deployment is running for commit `5507ec5dad5bfa0d80699747863776440c915aad`; do not treat the change as live until Actions succeeds.
- Audited `room.html`: it already displays Cairo-local current date and a seconds-updating clock (not room creation time), tracks live room-page presence, receives room-status changes through Realtime, and renders seat numbers with translucent/glass styling. The existing background selector and banner readers are present.
- The `ghazala_banners` table currently has no configured banner rows, so the room/full-screen banner UI has no content to display. No room redesign was made in this pass because the requested clock, seat glass, seat numbers, backgrounds, and banner rendering hooks are already present. A real multi-user browser check remains necessary to verify presence and live room behavior.


## Room capacity, LIVE status, and access review — 2026-12-19

- Confirmed GitHub Pages deployment for the room-capacity selector (workflow run `50435083941`) completed successfully. The create-room page offers 2, 4, 6, 10, and 20 seats; it reveals 30 seats only to a profile whose role is `super_admin`. The database creation RPC independently enforces the same capacity rule.
- Rechecked `room.html`: the visible date/time is generated from the Cairo timezone and the clock updates every second. No room-creation timestamp is rendered in the room UI. The room join RPC verifies a protected-room password with the stored hash before claiming a seat; the hash is not returned to the browser.
- Reviewed `ghazala_get_room_for_entry`: it returns room display metadata for a live room before seat-password entry, but does not return `password_hash`. Actual seat reservation still passes through the password-checking RPC. The UI/RLS model for private-room discovery remains a deliberate access-design item; no access policy was loosened or changed during this review.
- Confirmed `live.html` is explicitly a preparation page, not a functioning broadcast feature. Independent LIVE session creation, host publishing, viewer subscriptions, chat, gifts, moderation, and end-to-end media tests are not complete. No nonfunctional broadcast button was added and no video feature flag was enabled.
- Room and LIVE banner rendering code exists, but `ghazala_banners` currently has no configured content rows. No placeholder media or invented banner records were inserted.
- Rechecked `ghazala_vip_authorized()`: banner administration is limited to an active Super Admin or a non-suspended VIP staff member with exactly one active VIP department assignment. VIP policy/pricing work remains deferred; no role or banner permissions were changed.
- These are code/database inspection findings. No two-account browser test, real broadcast, banner display test, or private-room end-to-end test was performed in this pass.


## Independent LIVE foundation — 2026-12-19

- Added `public.ghazala_live_sessions` as a separate data model, independent from voice/video rooms. Sessions have host ownership, title/description/cover, scheduled/live/ended states, timestamps, and a nonnegative viewer-count field.
- Enabled RLS. Authenticated users can read live sessions and their own scheduled/ended sessions; direct client writes are revoked. Session creation and state transitions use authenticated SECURITY DEFINER RPCs with active-account and host-ownership checks. A host cannot have two simultaneous live sessions.
- Added the session table to the `supabase_realtime` publication for the independent LIVE directory.
- Deployed Edge Function `ghazala-live-token` version 1 with JWT verification. It issues a separate LiveKit room namespace (`ghazala-live-<session-id>`), host publish permissions, and viewer subscribe-only permissions. It rejects suspended accounts and non-live viewer sessions.
- Rebuilt `live.html` with an independent LIVE list, session creation, host start/end controls, viewer join, LiveKit audio/video playback, microphone/camera controls, and Realtime session updates.
- Database checks confirmed RLS is enabled and RPC EXECUTE is granted to authenticated only (anon denied). No session rows were created during implementation.
- Operational limitation: LiveKit server secrets have not been verified as configured. The UI and token endpoint are deployed, but actual broadcasting remains unverified until `LIVEKIT_URL`, `LIVEKIT_API_KEY`, and `LIVEKIT_API_SECRET` are configured and a host/viewer two-device test succeeds. No payments or gift flows were connected to LIVE in this stage.


## LIVE interaction and safety — 2026-12-19

- Added persistent LIVE participant presence in `ghazala_live_viewers`. Authenticated RPCs join/leave a session, refresh presence every 45 seconds in the page, and update the session participant count. Ending a broadcast clears its viewer rows and resets the count.
- Added `ghazala_live_messages` with participant-only SELECT through RLS, realtime publication, authenticated send RPC, 500-character limit, and a 2-second per-sender throttle.
- Added host-only soft-delete moderation for LIVE chat messages. Clients cannot directly insert/update/delete chat rows.
- Added LIVE reporting through the existing `reports` workflow using a new nullable `live_session_id` reference. The report RPC validates category, prevents self-reporting, and rate-limits repeat reports for the same session.
- Updated `live.html` with realtime chat, host comment removal, Arabic report reasons, participant count, and host-end behavior on exit.
- Verification: JavaScript module syntax parsed successfully; RLS is enabled on LIVE sessions/viewers/messages and reports; all seven LIVE RPCs grant EXECUTE to authenticated and deny anon; report linkage column exists. No live sessions or test reports/messages were inserted.
- Remaining LIVE work: actual media connection still needs LiveKit secrets and a two-device host/viewer test. Gift sending is intentionally not wired to LIVE yet; it needs a dedicated wallet-safe transaction path rather than reusing room gifts with a fake room ID. Abrupt network disconnect cleanup and admin moderation dashboard integration remain to be tested/built.


## LIVE follow-up — 2026-12-19

- Corrected host chat participation after excluding the host from viewer presence/count: `ghazala_live_send_message` now allows the live session host to post without creating a viewer row; viewers still require a heartbeat within the last 3 minutes.
- Applied and verified migration `20261219035533_ghazala_live_chat_allow_host_without_viewer_row`.
- Verified function execution: authenticated=true, anon=false; host authorization condition is present.
- Verified RLS is enabled on `ghazala_live_sessions`, `ghazala_live_viewers`, `ghazala_live_messages`, and `gift_events`. Session/message/gift tables are in `supabase_realtime`; viewer presence is maintained by the session/presence flow and the cleanup cron.
- Verified live message reads allow the host or a session viewer; gift-event reads allow sender, recipient/host, or an active session viewer.
- LIVE chat UI already joins the sender profile and displays `display_name` (fallback to a short member identifier).
- No live session, message, or gift was created for testing. No coins were deducted. Full audio/video and two-account functional testing remains deferred until after domain deployment, as requested.
- Latest GitHub Pages workflow for this follow-up is pending at time of this note; do not treat this specific repository deployment as complete until Actions reports success.


## VIP XP and 30-day renewal engine — 2026-12-19

- Applied Supabase migration `20261219041829_ghazala_vip_xp_renewal_engine` and added its SQL source under `supabase/migrations/`.
- Confirmed top-up XP is awarded only when a Paymob `coin_topup` order transitions to `paid`. The order ID is the idempotency reference; repeated payment status updates cannot award XP twice.
- Automatic upgrades process every threshold reached by one confirmed top-up. The final level reached starts one fresh 30-day cycle, not a separate timer per intermediate level.
- Added `user_vip_cosmetics` for the current VIP badge, nickname effect, and title. These values are replaced exactly on level changes; titles are not inserted into the inventory item-type column.
- VIP inventory is reconciled to the current level: only that level's reward items remain active; excess VIP items are revoked and unequipped. Store/event items are not modified.
- Added an automatic renewal batch every five minutes using `pg_cron`. At expiry, users who meet `keep_xp_req` retain their level and pay the keep-XP requirement; otherwise they drop exactly one level, their XP resets to zero, and only the lower level's rewards remain. A new 30-day cycle starts at the resulting level; VIP level 0 clears VIP-only rewards and cosmetics.
- Security: the reward-sync helper and trigger function are not executable by anon/authenticated. The renewal worker is not executable by authenticated users; only `service_role` and the database cron owner can run it. The cosmetics table uses owner-only SELECT RLS.
- Verification: the payment trigger exists; the cron job is active (`*/5 * * * *`); all 20 VIP levels have configured reward arrays; the helper/renewal grants were checked; a dry run processed 0 due cycles because there are currently no VIP state rows to renew. No payment or user balance was created or modified during verification.
- Remaining integration: payment provider credentials/webhook operation are still not live-verified. Refund-driven VIP XP reversal/downgrade is not implemented yet. The existing client UI still needs to read and display `user_vip_state` and `user_vip_cosmetics`, and the inventory equip flow needs to support the additional VIP cosmetic types. Final app testing remains deferred until domain deployment.



## Member profile VIP status card — 2026-12-19

- Updated `profile.html` to read the signed-in owner's `user_vip_state` under the existing owner-only RLS policy.
- Added a compact VIP membership panel showing current VIP level, remaining VIP XP, cycle expiry in Cairo time, and progress toward the next level's `upgrade_xp_req`.
- The profile VIP badge now prefers the authoritative `user_vip_state.current_level` for the account owner and falls back to the public profile's existing `vip_level` field for visitors.
- Verified the committed file contains the new panel, loader, owner-scoped query, and authoritative badge binding. No user state or balances were modified.
- Browser rendering and signed-in account testing remain deferred until after domain deployment, as requested.



## Inventory and VIP bag integration — 2026-12-19

- Added `ghazala_get_my_inventory_v3()`, an authenticated owner-scoped inventory RPC that returns inventory item source (`vip`, `store`, or `event`) alongside the existing item metadata. It expires stale active rows and clears their equipped state before returning the signed-in user's inventory.
- Execution is granted to `authenticated` only; `anon` and `PUBLIC` are revoked. Verified the function return schema and grants after migration `ghazala_inventory_v3_source_aware`.
- Expanded the profile's Bag tab with category filters and live per-category counts for frames, bubbles, entrance effects/vehicles, room backgrounds, profile backgrounds, titles, and thrones. Cards identify VIP versus store source and show expiry.
- Existing equip/unequip RPCs remain the authority for activation. The current equip RPC explicitly permits only `frame` and `entrance_effect`; other categories are displayed but are not given an unsafe generic equip action. Vehicle/entrance assets are entrance-only, consistent with the product rule that vehicles appear on room entry, not beside the member name.
- The repository is a static HTML + Supabase client project; it has no Express server/package structure. Therefore the supplied Express router was not inserted as a fake server endpoint. The bag uses the existing authenticated Supabase RPC pattern instead.
- Verified the profile file calls inventory v3 and includes all configured category filters. No account inventory, balances, or payment data were modified. Full browser/account tests remain deferred until domain deployment.


## VIP catalog and profile payload merge — 2026-12-19

- Reconciled `vip_levels.rewards_json` for all 20 levels with the approved entitlement map.
- VIP inventory reward types now use `entrance_effect` (not `entrance`); VIP titles remain in `user_vip_cosmetics`, not `user_inventory`.
- Levels 13–16 no longer receive room/profile backgrounds or VIP titles. Room backgrounds begin at level 17; profile backgrounds begin at level 18; thrones begin at level 17. Nickname effects begin at level 5; vehicles begin at level 10.
- Added the migration files `20261219080000_align_vip_reward_catalog_with_approved_levels.sql` and `20261219080100_expose_vip_cosmetics_in_profile_summary.sql`.
- Extended `ghazala_public_profile_summary` to return the active VIP level, badge/nickname/title codes, VIP expiry, and host flag while preserving authentication, suspension, and block checks.
- Updated `profile.html` to display the authoritative VIP level and host badge for profile visitors.
- Flutter `AccountScreen` now loads the signed-in user's profile, VIP cycle, equipped frame, wallet balances, follower count, and recent received-gift records from Supabase. The Flutter Discover tab is connected to `DiscoverScreen`.
- Fields without an approved/current data source are intentionally not fabricated: age, gender, Noble level, profile background selection, relationship state, exchange tickets, and game balances remain pending their matching schema/rules.
- No live account-pair, audio/video, payment, or production deployment test was performed. Flutter/Dart build remains unverified in this environment.


## Wallet menu and account balance merge — 2026-12-19

- Added Flutter `WalletMenuPayload` and `WalletScreen`.
- Wallet screen reads the authenticated user's `wallets.coin_balance`, `wallets.earnings_balance_egp`, VIP state, and latest 10 `wallet_ledger` entries using existing owner-scoped RLS.
- Added wallet/menu entry point in the Flutter app bar; bag shortcut returns to the existing Bag tab.
- Did not map unconfirmed `diamonds` or `xcoins` aliases onto database balances. The existing schema only establishes coin balance and EGP host earnings.
- VIP data is shown as a read-only summary; the full VIP center and VIP policy UI remain in the deferred VIP phase.
- Recharge packages and payment initiation are intentionally not exposed here because the recharge gateway was deferred to the final phase.
- Currency exchange, Noble, relationship, group, and user level shortcuts remain unavailable until their tables and business rules are confirmed.
- Regulated game catalog currently lists games as disabled and license-required; Flutter does not expose a playable game or wagering action.
- No payment was created and no balance was changed.


## Flutter profile header UI merge — 2026-12-19

- Extracted the profile header into reusable `ProfileHeaderCard` and integrated it into `AccountScreen`.
- Header renders only values currently backed by the profile and profile-summary queries: display name, account ID, country, followers, bio, avatar, equipped frame image, VIP level, verified/host/VIP badge labels, and available title label.
- Deliberately omitted the sample's cover image, age, Noble level, and badge image URLs because no confirmed source/data mapping exists for them yet.
- Kept the existing read-only wallet integration. Did not add sample-only Diamonds/Xcoins aliases, an assumed VIP XP multiplier, or hardcoded security/privacy/notification settings.
- Edit/share actions are not shown because no verified profile-edit or share workflow is connected in this app screen.

## Room UI integration — 2026-12-19
- Added a reusable room gift banner overlay with safe empty-image fallbacks.
- Added a room tools bottom sheet exposing the agreed action identifiers through a callback. The sheet is presentation only; unsupported tools remain delegated and are not claimed as operational.
- Added a reusable microphone/seat control bar. Its callbacks must be connected by the room controller to the existing authenticated RPCs:
  - `ghazala_set_my_room_mic_state`
  - `ghazala_set_room_seat_controls`
  - `ghazala_leave_room_seat`
- Room IDs and user IDs are UUIDs, not integer IDs.
- Gift event source schema confirmed: `gift_events` has UUID sender/recipient/gift/room IDs, quantity, total_coins, created_at; `gifts` has name_ar/name_en/code/coin_price/animation_key. Gift icon asset URL and sender VIP join are not established by these tables, so the banner currently accepts resolved display data from its caller rather than fabricating a realtime event feed.
- Realtime publication currently includes `gift_events`, `room_messages`, and `room_seats`; `rooms` is not currently published.
- No audio transport, gift-send flow, PK, lottery, music playback, room invitation, or kick-log screen was activated by this UI-only integration.
- Flutter/Dart toolchain is unavailable in this environment; no Flutter build or runtime test is claimed. Full live room testing remains deferred until domain deployment.
- GitHub commit: `6d2976d080453e5242adb73f3c05896f81b5f6d1`.


## Modular architecture foundation — 2026-12-19- Completed the profile feature extraction by moving `AccountScreen` and its private account-info card into `features/profile/presentation/account_screen.dart`, importing the extracted profile header/model. Profile data queries and display rules were moved unchanged.

- Extracted the sign-in screen into `features/auth/presentation/sign_in_screen.dart`; `main.dart` now imports it.
- Extracted the existing wallet payload and wallet screen into `features/wallet/presentation/wallet_screen.dart` without changing its Supabase queries or wallet/VIP business rules.
- Extracted the existing profile cosmetics payload and profile header widget into `features/profile/presentation/profile_header_card.dart`; the existing profile data-loading screen remains in `main.dart` for a later dedicated extraction.
- Read-back verification confirms all three extracted declarations are absent from `main.dart`, their imports are present, and the new files exist. This is source-level verification only.

- Extracted the existing dark brand theme into `mobile/lib/app/app_theme.dart` and switched `main.dart` to use `GhazalaAppTheme.dark`. This is a behavior-preserving first Flutter extraction; authentication and screens remain in place for subsequent feature-by-feature moves.
- Verified through GitHub read-back that the new theme file exists, the import resolves textually, and the inline theme was removed from `main.dart`. This is source-level verification only, not a Flutter compile.


- Started a dedicated branch `architecture/modular-foundation`; existing `main` was not changed.
- Added `ARCHITECTURE.md` defining the target modular architecture and incremental migration rules.
- Added backend module boundaries and documentation under `backend/` for trusted services, shared infrastructure, realtime and background jobs.
- Added a Flutter feature-first target layout in `mobile/lib/README.md`; the existing `main.dart` remains intact for now.
- Added `docs/DATABASE_MODULE_MAP.md` mapping the live Supabase public tables to product domains.
- Live catalog verification found all 64 public base tables have RLS enabled. Ten tables with zero policies are granted only to `postgres` and `service_role`, consistent with intentional service-only access. Other policy correctness still needs domain-by-domain review.
- No database schema, user balance, inventory, payment, VIP rule, or production deployment was changed.
- Next implementation step: inspect and extract Flutter app bootstrap/shared theme, then split one existing feature at a time without changing runtime behavior.
- Flutter/Dart toolchain remains unavailable here; no build or runtime test is claimed. Full live testing remains deferred until domain deployment.


## Flutter feature extraction — rooms, discovery, inventory — 2026-12-19

- Extracted the existing room presentation code into `mobile/lib/features/rooms/presentation/room_screens.dart`: `RoomInfoScreen`, `RoomSeatBoard`, `GiftBannerOverlay`, `RoomToolsBottomSheet`, and `RoomMicControlBar`.
- Extracted public voice-room discovery and its room cards into `mobile/lib/features/discovery/presentation/discover_screen.dart`; the screen now imports the room presentation module for navigation.
- Extracted the existing bag screen into `mobile/lib/features/inventory/presentation/bag_screen.dart`.
- Reduced `mobile/lib/main.dart` to the app bootstrap, auth gate, home shell, and navigation wiring; it imports the extracted features.
- Preserved existing Supabase queries, RPC references, and UI behavior while moving declarations. This was a source-level refactor only; no database migrations, RLS changes, wallet changes, VIP changes, payment changes, or production deployments were performed.
- Read-back verification confirmed the moved class declarations are absent from `main.dart`, present in their feature files, and the app root imports the discovery and inventory screens. The discovery-to-room relative import was corrected and verified.
- Room tools and gift banner remain presentation components unless connected by a trusted controller to the approved Supabase RPCs and gift transaction path. No new room actions, audio transport, gift sending, PK, or music playback were enabled.
- Flutter/Dart tooling is unavailable in this environment; no Flutter build, analyzer, or runtime test is claimed. Full live testing remains deferred until after domain deployment.


## Flutter app shell extraction — 2026-12-19

- Extracted the root `GhazalaApp` MaterialApp configuration to `mobile/lib/app/ghazala_app.dart`.
- Extracted the authentication/session gate and setup notice to `mobile/lib/app/app_gate.dart`.
- Extracted the authenticated tab shell and navigation to `mobile/lib/app/home_shell.dart`.
- Reduced `mobile/lib/main.dart` to Flutter binding initialization, optional Supabase initialization from compile-time URL/anon-key defines, and `runApp(const GhazalaApp())`.
- Preserved the existing Arabic locale, supported Arabic/English locales, localization delegates, theme, session stream, sign-in routing, home tabs, wallet navigation, and sign-out action.
- Updated `mobile/lib/README.md` to reflect the actual extracted structure.
- Read-back/source checks are required for import paths and class placement. No Supabase schema or auth policy was changed; no production deployment occurred.
- Flutter/Dart tooling is unavailable in this environment; no build, analyzer, or runtime test is claimed. Full functional testing remains deferred until after domain deployment.


## Room data layer extraction — 2026-12-19

- Added `mobile/lib/features/rooms/data/room_repository.dart` as a read-only Supabase data-access layer.
- Moved the existing public voice-room query from `DiscoverScreen` into `fetchPublicVoiceRooms()`, preserving selected columns, live/public/voice filters, newest-first ordering, and the 50-room limit.
- Moved the existing `room_seats` Realtime stream into `watchRoomSeats()`, preserving the composite primary key `(room_id, seat_no)` and room filter.
- Moved the existing owner/profile lookup into `fetchSeatProfiles()`, preserving the selected profile fields and ID filter.
- Confirmed schema columns and primary keys against the live Supabase catalog before extraction. The repository uses the existing authenticated Supabase client; RLS remains authoritative.
- No write methods, RPC calls, database migrations, RLS changes, VIP changes, wallet/payment changes, or production deployments were added.
- Source-level read-back verification is pending. Flutter/Dart tooling is unavailable, so no build/analyzer/runtime test is claimed; final functional testing remains deferred until after domain deployment.


## Audited room command layer — 2026-12-19

- Added typed repository wrappers for the existing seat-claim (public and password), leave-seat, own-mic, owner seat-controls, send-message, clear-chat, moderator kick, room-password, and seat-capacity RPCs.
- RPC names and parameter keys were checked against the live PostgreSQL function signatures. Function bodies were inspected for their server-side authorization and validation behavior.
- Confirmed policy intent: room seat controls are owner-only; clear-chat and kick enforce their own moderator permission flags; password changes enforce owner or `can_lock_room`; seat-capacity changes enforce owner and Super Admin for 30 seats.
- These methods are data-layer primitives only. They are not yet connected to room UI controls, and no new privilege is granted by the Flutter code.
- Deliberately did not add wrappers for ambiguous overloaded moderator-assignment RPCs or VIP-gated background functions. Those require a separate exact-signature and final-phase review.
- No database schema, RPC definitions, RLS policies, grants, VIP logic, payment flow, or production deployment were changed.
- Flutter/Dart build and runtime verification remain unavailable in this environment; final practical testing stays deferred until after domain deployment.


## Room seat interaction wiring — 2026-12-19

- Room seat tiles now allow a signed-in user to claim an available, unlocked seat or leave their own seat.
- Seat claiming uses the password-aware RPC for every attempt, so public/private/password rules are evaluated by the database. If the server reports that a password is required, the UI prompts for it and retries through the same RPC.
- Occupied seats belonging to other users are not actionable. Locked seats show a user-facing notice. A per-seat busy guard prevents duplicate taps while a request is in flight.
- The server remains authoritative for seat availability, room membership, account status, blocks, and password verification.
- This wires seat occupancy only; it does not activate audio transport, microphone publishing, invitation, or moderation controls.
- Read-back source checks passed. No Flutter/Dart compiler or runtime test was available; do not treat this as a completed live test.


## Room chat realtime integration — 2026-12-19

- Added `RoomRepository.watchRoomMessages(roomId)` using the verified `room_messages.id` primary key and a room-scoped Realtime stream.
- Connected a chat panel to `RoomInfoScreen`: it renders recent non-deleted messages, distinguishes the signed-in sender, and provides an Arabic message composer with a 1,000-character client limit.
- Sending uses the existing `ghazala_send_room_message` RPC; the database remains responsible for authentication, active-account, room-membership, chat-mute, and message-length validation. The UI does not insert messages directly or optimistically fabricate a sent message.
- Verified the `room_messages` table is already in the `supabase_realtime` publication, has primary key `id`, and has a SELECT RLS policy requiring room-chat participation and a non-suspended profile. No database schema, RLS, publication, or RPC changes were made.
- Source read-back checks passed for the stream, send RPC, mounted chat panel, deleted-message filtering, and in-flight send guard.
- Flutter/Dart tooling is unavailable, so compilation and runtime behavior are not claimed. Account-pair and live realtime tests remain deferred until after domain deployment.


## Room owner and moderator controls — 2026-12-19

- Added caller-scoped management context lookup using the room owner ID and the caller's own `room_moderators` permission row. The existing RLS policies permit owners to inspect room moderators and moderators to inspect their own assignment.
- Connected owner-only seat mute/lock controls and room capacity changes. The 30-seat option is shown only to a caller whose own profile role is `super_admin`; the database RPC independently enforces the same restriction.
- Connected moderator permission-gated actions: kick members (`can_kick_users`), change room password (`can_lock_room`), and clear room chat (`can_clear_chat`). Owners retain these actions.
- Kick selection excludes the current user; the server RPC also rejects invalid targets and protects the room owner.
- All mutations use the existing SECURITY DEFINER RPCs. No direct client table updates, new RPCs, schema changes, RLS changes, or grants were made. Database authorization remains authoritative even if the UI is bypassed.
- The mic-state RPC exists, but it only changes the room seat mute flag; it does not publish or control a real microphone stream. It was deliberately not presented as a working audio control while LiveKit room integration remains separate.
- Source read-back checks passed for owner/moderator gating, RPC wrappers, seat-state reads, and the super-admin-only 30-seat option. Flutter/Dart compilation and runtime tests remain unavailable/deferred until after domain deployment.

## Room gift flow
- The Flutter room now reads active gifts from `public.gifts`, displays their coin prices, lets a signed-in sender choose an eligible room recipient and quantity, and calls the existing `public.ghazala_send_gift` RPC with an idempotency key. The client never edits wallet balances or inserts gift events directly.
- The RPC validates the sender, recipient, live room membership, block relationship, active gift, quantity, wallet balance, and idempotency key before deducting coins and inserting one immutable `gift_events` row.
- Existing `gift_events` triggers were inspected: gift notifications are created, the configured creator/platform/agency/BD revenue allocation is recorded, sender EXP is updated, and `private.apply_pk_gift_support()` adds `total_coins` to the correct host's active PK support when the gift recipient is one of the two hosts and the event timestamp falls inside the PK window.
- The room displays a realtime gift history using the existing `gift_events` publication and room-audience RLS. Only the latest 30 events are rendered. Gift catalog imagery/animation playback is not connected because the current `gifts` schema exposes an `animation_key`, not a verified image/asset URL.
- No SQL, schema, RPC, trigger, RLS, or Realtime publication changes were made in this step. Multi-account runtime testing remains deferred until after domain deployment.


## PK battle UI integration — 2026-12-19

- Audited the existing PK schema, RPCs, gift-support trigger, RLS, grants, Realtime publication, and scheduled finalization job.
- Confirmed the server enforces exactly five minutes, room-owner initiation, an active seated unlocked opponent, active host accounts, and block checks.
- Confirmed gift events increment the correct host's support only within the active battle time window. Highest support wins; ties produce no winner.
- Confirmed the minute-scheduled finalizer awards the winner an inventory frame and the active pk_champion_monthly achievement, both expiring after one month. The profile summary excludes expired achievements.
- Added room repository wrappers for PK candidate lookup, battle Realtime stream, start RPC, and participant finalization RPC.
- Added a room PK panel with live support totals, countdown, owner-only start controls, participant finalization action, and next-round entry after completion.
- Updated the signed-in profile title selection so the active “بطل PK” achievement takes precedence over the VIP title label during its one-month validity.
- No database changes were needed: pk_battles was already in supabase_realtime, its SELECT RLS policy and authenticated table access were present, and the cron job was active every minute.
- No VIP policy or payment behavior was changed. No multi-account/live/audio test was performed. Flutter/Dart toolchain is unavailable, so no compile/analyzer/runtime success is claimed.


## Mobile auth and toolchain corrections — 2026-12-19
- Added Supabase Auth account registration to the Flutter sign-in screen, including display name and Arabic language metadata consumed by the existing profile bootstrap trigger.
- Added an in-app Flutter notifications inbox backed by the existing `notifications` table and owner-scoped SELECT/UPDATE RLS policies; opening an unread item updates only its `read_at` timestamp. Push delivery/device registration remains outstanding.
- Corrected the Flutter/Dart minimum versions in `mobile/README.md` to match the pinned LiveKit Flutter client.
- Corrected the post-join voice status so the UI accurately states that the microphone is muted until the user explicitly enables it.
- These changes are committed to `architecture/modular-foundation` only. No Supabase migration, Edge Function deployment, merge, or domain deployment was performed.
