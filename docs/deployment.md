# Deployment

## Supabase
1. Create two projects (staging, production).
2. Apply `supabase/migrations/*.sql` in order, then `supabase/seed.sql`.
3. Auth → Email templates: point the confirmation/recovery links at `{{ .SiteURL }}/auth/confirm?token_hash={{ .TokenHash }}&type={{ .Type }}`.
4. Auth → URL configuration: Site URL = your domain; add `/auth/confirm` to redirect allow-list.
5. Storage: buckets are created by migration 0004 (request-media, job-photos, technician-documents, public-assets).
6. Custom SMTP (Resend/Postmark) before launch — the built-in mailer is rate-limited.

## Vercel
- Env vars: NEXT_PUBLIC_SUPABASE_URL, NEXT_PUBLIC_SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY, NEXT_PUBLIC_SITE_URL.
- Build: `next build` (default). Node ≥ 20.

## Super admin
Run `npm run create-super-admin` once with SUPER_ADMIN_EMAIL set. Admins are then created by the super admin in-app (set_user_role) — never via self sign-up.
