# WasteWise

WasteWise is a desktop-first web app for reducing household food waste. The active app uses Vite and JavaScript.

## Run locally

```powershell
npm install
npm run dev
```

Open the local address printed by Vite (usually `http://localhost:5173`). Create a production bundle with `npm run build` and preview it with `npm run preview`.

## UI

- Desktop workspace navigation for Overview, My pantry, Recipes, Shopping list, and Your impact.
- Persistent dark and light appearance preference.
- Local browser storage for demo inventory and shopping-list entries.
- Add, edit, delete, search, and category/risk filter pantry items.
- Optional package dates, editable explained date suggestions, and an unknown-date state that is not scored as low risk.
- Expiry prioritization, local recipe matching, impact charts, and transparent risk-score explanation.
- Optional Supabase Auth, per-user cloud pantry, and shopping-list persistence.

Without Supabase credentials, the app uses local browser storage. See [Supabase setup](docs/SUPABASE_SETUP.md) to connect your project.

See [How WasteWise suggests dates](docs/EXPIRY_DATES.md) for the date-estimate logic and its limits.
