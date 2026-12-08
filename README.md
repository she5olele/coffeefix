# CoffeeFix ☕️🔧

A two-sided marketplace that connects cafés, restaurants and hotels in Egypt with verified
technicians for **commercial coffee equipment** maintenance (espresso machines, grinders,
water filters, ice machines). Arabic-first, fully RTL, English-ready. Currency EGP, timezone
Africa/Cairo. The platform earns a **12% commission on labor only**.

> Status: **Phase 2 (Foundation)** — database, security, auth, public site, dashboards.
> See `docs/` and the Phase 1 architecture doc for the full plan and remaining phases.

## Stack

- **Next.js** (App Router, TypeScript) · **Tailwind CSS v4**
- **Supabase**: PostgreSQL + Row Level Security, Auth, Storage, Realtime
- **Zod** validation shared between client and server
- Deploy: **Vercel** + Supabase

## Getting started

```bash
npm install
cp .env.example .env            # fill in your Supabase values
npm run dev                     # http://localhost:3000
```

### Database

Migrations are plain SQL in `supabase/migrations/`, applied in order, then `supabase/seed.sql`.

- With the Supabase CLI: `supabase db push` then `supabase db execute -f supabase/seed.sql`.
- Or paste each file into the Supabase SQL editor in order (0001 → 0005, then seed).

Create the first super admin (sends an invite e-mail; no password is stored):

```bash
SUPER_ADMIN_EMAIL=you@example.com npm run create-super-admin
```

## Environment variables

See `.env.example`. `SUPABASE_SERVICE_ROLE_KEY` is **server-only** — never expose it to the browser.

| Variable | Where | Purpose |
|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | client+server | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | client+server | Public key; RLS protects data |
| `SUPABASE_SERVICE_ROLE_KEY` | server only | Admin invites & bootstrap script |
| `NEXT_PUBLIC_SITE_URL` | client+server | Base URL for auth e-mail links |
| `SUPER_ADMIN_EMAIL` | script | First super admin |

## Security model

The **database is the security boundary**. Every table has RLS; the UI never relies on hiding
elements. All state changes (status transitions, quotations, invoices, commission) go through
`security definer` Postgres functions that check role and current state before writing. Customers
see only their own data; a technician sees a request only while invited or assigned, and the
customer's address/phone only after being selected; commission is computed in SQL on labor only.

## Scripts

```bash
npm run dev        # dev server
npm run build      # production build
npm run typecheck  # tsc --noEmit
npm run test       # unit tests (money / commission)
npm run test:db    # database RLS + workflow tests (needs local Postgres)
```

## Deploy (Vercel)

1. Import the repo in Vercel. Framework preset: Next.js.
2. Set the environment variables above (production + preview).
3. Apply the migrations and seed to your production Supabase project.
4. Set Supabase Auth → URL config → Site URL and the `…/auth/confirm` redirect.
5. Deploy. Health check at `/api/health`.

## Project layout

```
app/          routes: (public) site, (auth) flows, (portal) customer/technician/admin, api/health
components/   ui primitives, layout, brand, home, portal, auth
lib/          supabase clients, auth guard, i18n (ar/en), validators, money, data loaders
supabase/     migrations/ + seed.sql
tests/        unit/ + db/
```
