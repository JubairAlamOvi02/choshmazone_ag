-- =====================================================================
-- SERVER-SIDE PRICING - PART 2 of 2 (LOCKDOWN)
-- =====================================================================
-- Run ONLY AFTER the new frontend (which uses place_order) is deployed.
-- Removes the browser's ability to insert orders / order items directly,
-- so every order must go through place_order() and its price checks.
-- Admins keep full access through "Admins manage orders" / "Admins manage order items".
-- =====================================================================

drop policy if exists "Allow insert orders" on public.orders;
drop policy if exists "Allow insert order items" on public.order_items;

-- Check: no INSERT policy should remain for orders / order_items
-- (only "Admins manage ..." ALL policies and the SELECT policies).
select tablename, policyname, cmd, roles
from pg_policies
where tablename in ('orders', 'order_items')
order by tablename, cmd;
