-- =====================================================================
-- GOOGLE SHEETS ORDER LOG FROM THE DATABASE - PART 1 of 2 (SAFE: adds functions)
-- =====================================================================
-- Before: the website sent each order to the Apps Script from the visitor's
-- browser, and the script URL was in the website code. Anyone could use it to
-- add fake rows to the sheet, or to send emails from the store's Gmail.
-- After: the database calls the Apps Script with a secret key; the script
-- (updated in Step 2) ignores every request without that key.
--
-- This part does not write any sheet rows by itself. Part 2 adds the order
-- log to the new-order trigger (run it when you push the website update).
-- =====================================================================

-- 1. Secret key shared with the Apps Script (only created once)
insert into public.private_config (key, value)
values ('google_script_secret', replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', ''))
on conflict (key) do nothing;

-- 2. Low-level sender: POST to the Apps Script with the secret added
create or replace function public.send_apps_script(p_payload jsonb)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_url    text;
    v_secret text;
begin
    select value into v_url    from public.private_config where key = 'google_script_url';
    select value into v_secret from public.private_config where key = 'google_script_secret';
    if v_url is null then
        raise exception 'google_script_url is not set in private_config';
    end if;
    return net.http_post(
        url  := v_url,
        body := p_payload || jsonb_build_object('secret', coalesce(v_secret, ''))
    );
end;
$$;

-- 3. Track Order code email: same as before, but sent through send_apps_script (adds the secret)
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

    perform public.send_apps_script(
        jsonb_build_object('action', 'sendOTP', 'email', v_email, 'otp', v_otp, 'phone', '+880' || v_phone)
    );

    v_local := split_part(v_email, '@', 1);
    return jsonb_build_object(
        'masked_email', left(v_local, 1) || '***' || right(v_local, 1) || '@' || split_part(v_email, '@', 2)
    );
end;
$$;

-- 4. Order log row (+ the script's confirmation email) for one order.
--    Same fields the website used to send, with database-checked prices.
create or replace function public.notify_new_order_sheets(p_order_id uuid)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    o          record;
    v_addr     jsonb;
    v_first    text;
    v_last     text;
    v_items    jsonb;
    v_subtotal numeric;
    v_local_ts timestamp;
begin
    select * into o from public.orders where id = p_order_id;
    if o.id is null then
        return null;
    end if;

    v_addr     := coalesce(o.shipping_address, '{}'::jsonb);
    v_first    := coalesce(v_addr->>'first_name', '');
    v_last     := coalesce(v_addr->>'last_name', '');
    v_local_ts := o.created_at at time zone 'Asia/Dhaka';

    select coalesce(jsonb_agg(jsonb_build_object(
               'title',    coalesce(p.name, 'Product'),
               'quantity', oi.quantity,
               'price',    oi.unit_price,
               'style',    coalesce(nullif(oi.style, ''), 'Default')
           ) order by oi.created_at, oi.id), '[]'::jsonb),
           coalesce(sum(oi.quantity * oi.unit_price), 0)
    into v_items, v_subtotal
    from public.order_items oi
    left join public.products p on p.id = oi.product_id
    where oi.order_id = o.id;

    return public.send_apps_script(jsonb_build_object(
        'orderId',        upper(left(o.id::text, 8)),
        'orderDate',      to_char(v_local_ts, 'FMMM/FMDD/YYYY'),
        'orderTime',      to_char(v_local_ts, 'FMHH12:MI:SS AM'),
        'name',           trim(v_first || ' ' || v_last),
        'firstName',      v_first,
        'lastName',       v_last,
        'email',          coalesce(v_addr->>'email', ''),
        -- Leading ' keeps it as text in Google Sheets, so the 0 is not dropped (01XXXXXXXXX)
        'phone',          case when coalesce(v_addr->>'phone', '') = '' then '' else '''' || (v_addr->>'phone') end,
        'address',        concat_ws(', ', nullif(v_addr->>'address', ''), nullif(v_addr->>'thana', '')),
        'district',       coalesce(v_addr->>'district', ''),
        'thana',          coalesce(v_addr->>'thana', ''),
        'city',           coalesce(nullif(v_addr->>'city', ''), v_addr->>'district', ''),
        'zip',            coalesce(v_addr->>'zip', ''),
        'notes',          coalesce(v_addr->>'notes', ''),
        'paymentMethod',  lower(coalesce(o.payment_method, 'cod')),
        'bkashNumber',    coalesce(o.payment_details->>'bkash_number', ''),
        'bkashTrxId',     coalesce(o.payment_details->>'transaction_id', ''),
        'items',          v_items,
        'deliveryCharge', to_char(o.total_amount - v_subtotal, 'FM999999990.00'),
        'totalAmount',    to_char(o.total_amount, 'FM999999990.00')
    ));
end;
$$;

-- 5. Permissions: none of these are callable from the browser
--    (request_tracking_otp keeps its existing grant to anon/authenticated)
revoke all on function public.send_apps_script(jsonb) from public, anon, authenticated;
revoke all on function public.notify_new_order_sheets(uuid) from public, anon, authenticated;

-- Check: should return 2 rows (send_apps_script, notify_new_order_sheets)
select proname from pg_proc where proname in ('send_apps_script', 'notify_new_order_sheets');
