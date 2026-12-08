-- CoffeeFix — 0005 public read models
-- Homepage testimonials: only real, published reviews that include a written comment.
-- No names or contact details leave the database; the business type gives context.
create or replace function public.public_testimonials(p_limit int default 6)
returns table (review_id uuid, overall smallint, comment text, business_type text, technician_name text, created_at timestamptz)
language sql stable security definer set search_path = public, pg_temp as $$
  select r.id, r.overall, r.comment, cp.business_type,
         split_part(trim(u.full_name), ' ', 1),
         r.created_at
  from public.reviews r
  join public.customer_profiles cp on cp.id = r.customer_profile_id
  join public.technician_profiles tp on tp.id = r.technician_id
  join public.users u on u.id = tp.user_id
  where r.status = 'published' and r.comment is not null and char_length(r.comment) >= 10
  order by r.overall desc, r.created_at desc
  limit least(greatest(coalesce(p_limit, 6), 1), 12)
$$;
revoke execute on function public.public_testimonials(int) from public;
grant execute on function public.public_testimonials(int) to anon, authenticated;
