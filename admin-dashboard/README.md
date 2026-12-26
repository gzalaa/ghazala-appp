# GHAZALA Admin Dashboard (read-only preview)

Static Arabic dashboard hosted under the repository's GitHub Pages site.

## Authentication and authorization

- Passwordless email-link sign-in; account creation is disabled.
- The browser does not grant admin access based on client-side profile data.
- Before showing any dashboard data, it calls `super_admin_admin_section('rooms', 1)`. The database function independently requires an authenticated, active `super_admin`.
- Every displayed section is fetched through the same protected database function.
- Summary metrics are read through `ghazala_admin_dashboard_summary()`, which independently checks `audit.read`.
- Uses only the project's public publishable key. No service-role or secret key is included.

## First-time setup

1. In Supabase Dashboard → Authentication → URL Configuration → Redirect URLs, add the exact URL:
   `https://gzalaa.github.io/ghazala-appp/admin-dashboard/`
2. Keep the existing Site URL as the website's canonical URL. Do not replace it with the Android deep link.
3. Sign in with the email address belonging to the designated active super-admin account.
4. Test that an ordinary account is rejected.

## Safety limits

- Read-only preview only.
- No balance changes, withdrawals, payment actions, staff assignment, role changes, moderation actions, or feature-flag changes.
- No account is created by this page.
