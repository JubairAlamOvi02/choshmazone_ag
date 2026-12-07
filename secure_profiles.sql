-- =====================================================================
-- SECURE PROFILES
-- =====================================================================
-- Before this script:
--   * "Users can update own profile." and "Profiles - Self and Admin Access"
--     let any logged-in user UPDATE their own row, including role -> 'admin'.
--   * "Public profiles are viewable by everyone." exposed every profile row.
--
-- After this script:
--   * Only admins can change profiles (incl. role). Customers can read their own.
--   * New profiles can only be created with role 'customer' (unless by an admin).
--   * Review names come from an RPC that returns only id + full_name.
--
-- Deploy order: safe either way. Run this NOW (it closes admin takeover).
-- Until the new src/lib/api/reviews.js is deployed, review names on the
-- live site show "Verified Customer" instead of the reviewer's name.
-- =====================================================================

-- 1. Remove the dangerous policies
drop policy if exists "Users can update own profile." on public.profiles;
drop policy if exists "Profiles - Self and Admin Access" on public.profiles;
drop policy if exists "Public profiles are viewable by everyone." on public.profiles;

-- 2. Admins manage all profiles
drop policy if exists "Admins manage profiles" on public.profiles;
create policy "Admins manage profiles"
on public.profiles for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- 3. Self-insert only as a customer (signup trigger runs as owner and is unaffected)
drop policy if exists "Users can insert their own profile." on public.profiles;
create policy "Users can insert their own profile."
on public.profiles for insert
to authenticated
with check (auth.uid() = id and role = 'customer');

-- ("Users can view own profile" is kept as is.)

-- 4. Extra safety net: nobody but an admin can change a role, whatever policies exist later.
--    (auth.uid() is null for SQL Editor / service role, so you can still fix roles there.)
create or replace function public.prevent_role_self_escalation()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    if auth.uid() is not null and not public.is_admin() then
        if tg_op = 'INSERT' and new.role is distinct from 'customer' then
            raise exception 'Only admins can assign roles';
        elsif tg_op = 'UPDATE' and new.role is distinct from old.role then
            raise exception 'Only admins can change roles';
        end if;
    end if;
    return new;
end;
$$;

drop trigger if exists prevent_role_self_escalation on public.profiles;
create trigger prevent_role_self_escalation
before insert or update on public.profiles
for each row execute function public.prevent_role_self_escalation();

-- 5. Reviewer names for the public review section (names only)
create or replace function public.get_reviewer_names(p_ids uuid[])
returns table (id uuid, full_name text)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
    select p.id, p.full_name
    from public.profiles p
    where p.id = any(p_ids[1:200]);
$$;

revoke all on function public.get_reviewer_names(uuid[]) from public;
grant execute on function public.get_reviewer_names(uuid[]) to anon, authenticated;

-- 6. Check: expected policies are
--    "Admins manage profiles" (ALL), "Users can insert their own profile." (INSERT),
--    "Users can view own profile" (SELECT). Nothing with qual = true.
select policyname, cmd, roles, qual, with_check
from pg_policies
where tablename = 'profiles';

-- Also confirm your own account is admin in the database (not only in the app):
select id, full_name, role from public.profiles where role = 'admin';
