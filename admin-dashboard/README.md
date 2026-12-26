# GHAZALA Admin Dashboard (read-only preview)

This is a static, browser-only admin dashboard. It uses the existing Supabase project and the existing protected RPCs:

- `ghazala_admin_dashboard_summary()`
- `super_admin_admin_section(section, limit)`

The browser first checks the signed-in user's `profiles.role` and suspension state. The database RPC independently enforces the super-admin role before returning admin section data. The page intentionally exposes no mutation controls and does not use a service-role key.

## Publish requirements

1. Host this directory over HTTPS (for example, as a subpath on the existing GitHub Pages site).
2. Add the exact deployed dashboard URL to Supabase Auth > URL Configuration > Redirect URLs.
3. Keep the existing Site URL as the website's canonical URL; do not replace it with the Android deep link.
4. Test with the designated super-admin account. Ordinary accounts must be rejected.

The dashboard currently uses passwordless email link sign-in. The email link must return to the exact deployed URL. The browser session is stored by Supabase JS in that browser.

## Safety

- Read-only preview only.
- No balance changes, withdrawals, payment actions, staff assignment, role changes, moderation actions, or feature-flag changes.
- Never put a Supabase service-role/secret key in this directory.
- Do not publish until the redirect URL is configured and the super-admin login has been tested.
