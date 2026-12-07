-- =====================================================================
-- SECURE ORDERS - PART 1 of 2 (SAFE: only adds things)
-- =====================================================================
-- Running this changes nothing for the live site. It adds:
--   * "Customers read own orders" policies (logged-in users -> own orders)
--   * Recently Purchased RPC (product IDs only)
--   * Track Order OTP RPCs (code generated, stored and checked in the DB)
--
-- After this, test locally with `npm run dev`, then deploy the new
-- frontend, then run secure_orders_rls_part2_lockdown.sql.
--
-- Also run STEP 0 at the bottom with your Google Apps Script URL.
-- =====================================================================

-- Needed so the database can call the Google Apps Script that emails the OTP.
create extension if not exists pg_net with schema extensions;

-- ---------------------------------------------------------------------
-- 1. Logged-in customers can read their own orders
-- ---------------------------------------------------------------------
drop policy if exists "Customers read own orders" on public.orders;
create policy "Customers read own orders"
on public.orders for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "Customers read own order items" on public.order_items;
create policy "Customers read own order items"
on public.order_items for select
to authenticated
using (
    exists (
        select 1 from public.orders o
        where o.id = order_items.order_id
          and o.user_id = auth.uid()
    )
);

-- ---------------------------------------------------------------------
-- 2. Private config + OTP storage (RLS on, no policies = unreadable from the browser)
-- ---------------------------------------------------------------------
create table if not exists public.private_config (
    key   text primary key,
    value text not null
);
alter table public.private_config enable row level security;

create table if not exists public.tracking_otps (
    phone      text primary key,          -- 10 digits, e.g. 17XXXXXXXX
    otp_hash   text not null,
    attempts   int  not null default 0,
    expires_at timestamptz not null,
    created_at timestamptz not null default now()
);
alter table public.tracking_otps enable row level security;

-- ---------------------------------------------------------------------
-- 3. Recently Purchased widget: product IDs only, no customer data
-- ---------------------------------------------------------------------
create or replace function public.get_recent_purchased_products(p_limit int default 16)
returns table (product_id uuid, purchased_at timestamptz)
language sql
security definer
set search_path = public, pg_temp
as $$
    select oi.product_id, max(oi.created_at) as purchased_at
    from public.order_items oi
    join public.orders o on o.id = oi.order_id
    where oi.product_id is not null
      and coalesce(o.status, '') <> 'cancelled'
    group by oi.product_id
    order by purchased_at desc
    limit least(greatest(coalesce(p_limit, 16), 1), 50);
$$;

-- ---------------------------------------------------------------------
-- 4. Track Order: step 1 - send OTP to the email on the latest order
-- ---------------------------------------------------------------------
create or replace function public.request_tracking_otp(p_phone text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_phone      text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
    v_email      text;
    v_found      boolean;
    v_otp        text;
    v_url        text;
    v_last       timestamptz;
    v_local      text;
begin
    if v_phone !~ '^1\d{9}$' then
        return jsonb_build_object('error', 'invalid_phone');
    end if;

    select exists (
        select 1 from public.orders
        where shipping_address->>'phone' in ('0' || v_phone, '+880' || v_phone, '880' || v_phone, v_phone)
    ) into v_found;

    if not v_found then
        return jsonb_build_object('error', 'not_found');
    end if;

    select shipping_address->>'email' into v_email
    from public.orders
    where shipping_address->>'phone' in ('0' || v_phone, '+880' || v_phone, '880' || v_phone, v_phone)
      and coalesce(shipping_address->>'email', '') like '%_@_%'
    order by created_at desc
    limit 1;

    if v_email is null then
        return jsonb_build_object('error', 'no_email');
    end if;

    -- Rate limit: one code per phone per 60 seconds
    select created_at into v_last from public.tracking_otps where phone = v_phone;
    if v_last is not null and v_last > now() - interval '60 seconds' then
        return jsonb_build_object('error', 'too_soon');
    end if;

    -- Cryptographically random 6-digit code
    v_otp := lpad(((('x' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 8))::bit(32)::bigint) % 1000000)::text, 6, '0');

    insert into public.tracking_otps (phone, otp_hash, attempts, expires_at, created_at)
    values (v_phone, encode(sha256(convert_to(v_otp, 'UTF8')), 'hex'), 0, now() + interval '10 minutes', now())
    on conflict (phone) do update
        set otp_hash = excluded.otp_hash,
            attempts = 0,
            expires_at = excluded.expires_at,
            created_at = excluded.created_at;

    select value into v_url from public.private_config where key = 'google_script_url';
    if v_url is null then
        raise exception 'google_script_url is not set in private_config';
    end if;

    perform net.http_post(
        url  := v_url,
        body := jsonb_build_object('action', 'sendOTP', 'email', v_email, 'otp', v_otp, 'phone', '+880' || v_phone)
    );

    v_local := split_part(v_email, '@', 1);
    return jsonb_build_object(
        'masked_email', left(v_local, 1) || '***' || right(v_local, 1) || '@' || split_part(v_email, '@', 2)
    );
end;
$$;

-- ---------------------------------------------------------------------
-- 5. Track Order: step 2 - check the OTP and return that phone's orders
-- ---------------------------------------------------------------------
create or replace function public.verify_tracking_otp(p_phone text, p_otp text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_phone  text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
    v_row    public.tracking_otps%rowtype;
    v_orders jsonb;
begin
    select * into v_row from public.tracking_otps where phone = v_phone;

    if v_row.phone is null or v_row.expires_at < now() then
        return jsonb_build_object('error', 'expired');
    end if;

    if v_row.attempts >= 5 then
        return jsonb_build_object('error', 'too_many_attempts');
    end if;

    if v_row.otp_hash <> encode(sha256(convert_to(coalesce(p_otp, ''), 'UTF8')), 'hex') then
        update public.tracking_otps set attempts = attempts + 1 where phone = v_phone;
        return jsonb_build_object('error', 'invalid');
    end if;

    delete from public.tracking_otps where phone = v_phone;

    select coalesce(jsonb_agg(x.order_json order by x.created_at desc), '[]'::jsonb)
    into v_orders
    from (
        select o.created_at,
               to_jsonb(o) || jsonb_build_object(
                   'order_items',
                   (
                       select coalesce(jsonb_agg(to_jsonb(oi) || jsonb_build_object('products', to_jsonb(p))), '[]'::jsonb)
                       from public.order_items oi
                       left join public.products p on p.id = oi.product_id
                       where oi.order_id = o.id
                   )
               ) as order_json
        from public.orders o
        where o.shipping_address->>'phone' in ('0' || v_phone, '+880' || v_phone, '880' || v_phone, v_phone)
    ) x;

    return jsonb_build_object('orders', v_orders);
end;
$$;

revoke all on function public.get_recent_purchased_products(int) from public;
revoke all on function public.request_tracking_otp(text) from public;
revoke all on function public.verify_tracking_otp(text, text) from public;
grant execute on function public.get_recent_purchased_products(int) to anon, authenticated;
grant execute on function public.request_tracking_otp(text) to anon, authenticated;
grant execute on function public.verify_tracking_otp(text, text) to anon, authenticated;

-- =====================================================================
-- STEP 0 (run once, after everything above): store your Google Apps Script URL.
-- Use the same value as VITE_GOOGLE_SCRIPT_URL in your .env file.
-- The database uses it to email the Track Order code.
-- =====================================================================
-- insert into public.private_config (key, value)
-- values ('google_script_url', 'PASTE_YOUR_URL_HERE')
-- on conflict (key) do update set value = excluded.value;
