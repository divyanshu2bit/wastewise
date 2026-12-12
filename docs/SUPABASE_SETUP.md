# Supabase setup

WasteWise uses Supabase Auth and Postgres for signed-in users. Guests continue to use local browser storage.

## Connect a project

1. Create a project in the [Supabase dashboard](https://supabase.com/dashboard).
2. In **SQL Editor**, run [`supabase/schema.sql`](../supabase/schema.sql). It creates the inventory and shopping tables with per-user Row Level Security policies.
   If your project already has the original WasteWise schema, run [`supabase/migrations/20261212_optional_expiry_dates.sql`](../supabase/migrations/20261212_optional_expiry_dates.sql) to add optional dates and suggestion details.
3. In **Project Settings → API**, copy the Project URL and the project's publishable key. Never put a `service_role` or secret key in a browser app.
4. Copy `.env.example` to `.env.local` and set `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` to your project values.
5. Restart the Vite server with `npm run dev`, then open the profile menu and choose **Create an account** or **Sign in**.

The app uses Supabase Auth for email/password sign-in, registration, and password resets. Inventory and shopping list queries include the signed-in user's ID, while database RLS policies enforce the same ownership boundary. When no credentials are configured, the app stays in local demo mode. Existing guest data is not automatically copied into a new account.

Keep `.env.local` private; it is excluded by `.gitignore`. Publishable keys are intended for browser apps, and the RLS policies remain essential.

For how package dates, suggested dates, and unknown dates work, see [How WasteWise suggests dates](EXPIRY_DATES.md).
