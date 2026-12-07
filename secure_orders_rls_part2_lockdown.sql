-- =====================================================================
-- SECURE ORDERS - PART 2 of 2 (LOCKDOWN)
-- =====================================================================
-- Run ONLY AFTER the new frontend is deployed and Part 1 is in place.
-- The old live checkout reads the order back after inserting it, so
-- running this before deploying would break guest checkout.
--
-- Before this script, "Allow select orders" and "Allow select order items"
-- used USING (true): anyone with the public anon key could read every
-- customer's name, phone, address and prescription details.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Remove the public read policies
-- ---------------------------------------------------------------------
drop policy if exists "Allow select orders" on public.orders;
drop policy if exists "Allow select order items" on public.order_items;

-- ---------------------------------------------------------------------
-- 2. An order may only be attached to the person placing it (or to nobody, for guests)
-- ---------------------------------------------------------------------
drop policy if exists "Allow insert orders" on public.orders;
create policy "Allow insert orders"
on public.orders for insert
with check (user_id is null or user_id = auth.uid());

-- ---------------------------------------------------------------------
-- Check: no SELECT policy on orders / order_items should show qual = true
-- or "user_id IS NULL". Expected SELECT policies: "Admins can view ..."
-- and "Customers read own ..." (plus any old "Users can view their own ...").
-- ---------------------------------------------------------------------
select tablename, policyname, cmd, roles, qual, with_check
from pg_policies
where tablename in ('orders', 'order_items')
order by tablename, cmd;
