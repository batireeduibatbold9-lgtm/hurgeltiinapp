# Crave — Food Delivery

Dark-themed food ordering starter built with React + Vite, Supabase and Leaflet / OpenStreetMap.

## Requirements
- Node.js 20+ (npm is included with Node.js)
- A Supabase project

## Run locally
```bash
npm install
npm run dev
```
Open http://localhost:5173.

## Connect Supabase
1. Create a project at https://supabase.com/dashboard.
2. In SQL Editor, run `supabase/schema.sql`.
3. Copy the Project URL and publishable/anon key from Project Settings → API.
4. Copy `.env.example` to `.env` and fill in the values.
5. Restart `npm run dev`.

Never put the service_role key in frontend code.

## Included
- Responsive dark storefront, search and category filters
- Cart and checkout flow
- Order progress UI
- Leaflet map with OpenStreetMap demo pins in Ulaanbaatar
- Supabase schema with RLS and Realtime setup

## Next production steps
- Add Supabase Auth sign-in/sign-up screens.
- Add admin-only policies and dashboard.
- Add courier GPS tracking and subscribe to Realtime.
- Calculate order totals on a trusted server/Edge Function before payments.
- Replace demo map pins with saved delivery coordinates.