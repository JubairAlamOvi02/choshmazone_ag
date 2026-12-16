-- =====================================================================
-- ORDER SPAM PROTECTION
-- =====================================================================
-- 1. Limit per phone number (checked by the database before an order is saved):
--      - at most 3 orders in 24 hours
--      - at most 2 orders in 10 minutes
--    A blocked order is not saved at all: no alerts, no Google Sheet row,
--    no Meta event. The website shows the customer a message to call/WhatsApp.
--    Admins are never limited.
--
-- 2. Past fake orders: if the phone number already has an order marked
--    "fake", the new order still goes through, but a separate warning
--    message is sent to the Telegram group.
--
-- Phone numbers are compared by their last 10 digits, so 017..., +88017...
-- and 88017... count as the same number.
-- =====================================================================

-- Settings (change the numbers here any time, no code change needed)
insert into public.private_config (key, value) values
    ('order_limit_per_day', '3'),
    ('order_limit_per_10min', '2')
on conflict (key) do nothing;

-- Last 10 digits of a phone number (null if fewer than 10 digits)
create or replace function public.phone_key(p text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
    select case when length(regexp_replace(coalesce(p, ''), '\D', '', 'g')) >= 10
                then right(regexp_replace(p, '\D', '', 'g'), 10) end;
$$;
-- Everyone who can change an order must be able to run this: the index below
-- calls it on every order update (e.g. an admin changing the status), and
-- without it the update fails with "permission denied for function phone_key".
-- It only turns a phone number into its last 10 digits, so it is safe to share.
revoke all on function public.phone_key(text) from public;
grant execute on function public.phone_key(text) to anon, authenticated, service_role;

-- Speeds up the per-phone lookups
create index if not exists orders_phone_key_idx
    on public.orders (public.phone_key(shipping_address->>'phone'), created_at desc);

-- 1. Limit check (BEFORE INSERT: raising here cancels the whole order)
create or replace function public.check_order_rate_limit()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_key      text;
    v_per_day  int;
    v_per_10m  int;
    v_day      int;
    v_10m      int;
begin
    if public.is_admin() then
        return new;
    end if;

    v_key := public.phone_key(new.shipping_address->>'phone');
    if v_key is null then
        return new;   -- place_order already requires a phone; nothing to compare
    end if;

    -- Two orders from the same phone at the same moment wait for each other
    perform pg_advisory_xact_lock(hashtext('order_phone_' || v_key));

    select coalesce(nullif(value, '')::int, 3) into v_per_day from public.private_config where key = 'order_limit_per_day';
    select coalesce(nullif(value, '')::int, 2) into v_per_10m from public.private_config where key = 'order_limit_per_10min';
    v_per_day := coalesce(v_per_day, 3);
    v_per_10m := coalesce(v_per_10m, 2);

    select count(*) filter (where created_at > now() - interval '24 hours'),
           count(*) filter (where created_at > now() - interval '10 minutes')
    into v_day, v_10m
    from public.orders
    where public.phone_key(shipping_address->>'phone') = v_key
      and created_at > now() - interval '24 hours';

    if v_10m >= v_per_10m or v_day >= v_per_day then
        raise exception 'TOO_MANY_ORDERS'
            using hint = 'Order limit reached for this phone number';
    end if;

    return new;
end;
$$;
revoke all on function public.check_order_rate_limit() from public, anon, authenticated;

drop trigger if exists orders_rate_limit on public.orders;
create trigger orders_rate_limit
    before insert on public.orders
    for each row execute function public.check_order_rate_limit();

-- 2. Warning to the Telegram group when the phone had a fake order before
create or replace function public.warn_previous_fake_orders()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_key   text;
    v_fakes int;
    v_last  text;
begin
    begin
        v_key := public.phone_key(new.shipping_address->>'phone');
        if v_key is null then
            return null;
        end if;

        select count(*),
               upper(left((array_agg(id::text order by created_at desc))[1], 8))
        into v_fakes, v_last
        from public.orders
        where public.phone_key(shipping_address->>'phone') = v_key
          and lower(status) in ('fake', 'fake_order')
          and id <> new.id;

        if v_fakes > 0 then
            perform public.send_telegram(
                '⚠️ <b>WARNING: possible fake order</b>' || E'\n' ||
                'Order <b>#' || upper(left(new.id::text, 8)) || '</b>' || E'\n' ||
                'Phone <b>' || public.tg_escape(coalesce(new.shipping_address->>'phone', '')) || '</b> has ' ||
                v_fakes || ' order(s) marked <b>Fake</b> before (latest #' || v_last || ').' || E'\n' ||
                'Please verify before confirming.'
            );
        end if;
    exception when others then
        raise warning 'Fake-order warning failed for order %: %', new.id, sqlerrm;
    end;
    return null;
end;
$$;
revoke all on function public.warn_previous_fake_orders() from public, anon, authenticated;

drop trigger if exists orders_warn_previous_fake on public.orders;
create trigger orders_warn_previous_fake
    after insert on public.orders
    for each row execute function public.warn_previous_fake_orders();

-- Check (should return 2 rows: orders_rate_limit, orders_warn_previous_fake)
select tgname from pg_trigger
where tgname in ('orders_rate_limit', 'orders_warn_previous_fake') and not tgisinternal;
