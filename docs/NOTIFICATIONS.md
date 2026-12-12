# Browser alerts

The current desktop web UI does not include native notification plugins. Browsers can show notifications only after the user grants permission, and they do not provide reliable scheduled delivery while the site is closed. A hosted version that needs dependable expiry reminders should schedule them server-side, for example with a scheduled Supabase Edge Function and a push provider.
