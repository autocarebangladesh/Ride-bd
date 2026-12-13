# Ride BD Admin Web

The standalone Admin dashboard is built by `.github/workflows/deploy-web.yml` with `RIDE_BD_APP_ROLE=admin` and published under the GitHub Pages `/admin/` path.

URL: https://autocarebangladesh.github.io/Ride-bd/admin/

Admin access is restricted by the authenticated Supabase role checks in the app. An account without Admin permission must not see the Admin workspace.
