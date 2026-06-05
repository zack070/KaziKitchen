# Kazi Kitchen

Monorepo for the Kazi Kitchen platform.

## Structure

- `apps/student-app` — React Native Expo student app
- `apps/vendor-pwa` — React PWA vendor dashboard
- `apps/admin-web` — React web admin portal
- `packages/supabase` — Supabase migrations and edge functions
- `packages/shared-types` — Shared TypeScript types

## Getting started

1. Copy `.env.example` to `.env.local` or `.env`.
2. Fill in your Supabase and API keys in the local env file.
3. Install dependencies: `npm install` or `npm run bootstrap`.
4. Run the app you need:
   - `npm run dev --workspace apps/admin-web`
   - `npm run dev --workspace apps/vendor-pwa`
   - `npm run dev --workspace apps/student-app`

## Supabase

- `packages/supabase/migrations/001_create_tables.sql` defines the Phase 1 schema.
- `packages/supabase/migrations/002_rls_policies.sql` defines row-level security.
- `packages/supabase/functions` contains edge function stubs for M-Pesa and notifications.

## Notes

- Do not commit `.env` files.
- Secrets must live in your local env file or deployment environment.
