-- =====================================================================
-- META CONVERSIONS API (CAPI) - server-side Purchase events
-- =====================================================================
-- When an order is saved, the database itself sends a "Purchase" event to
-- Meta, the same way the Telegram / ntfy / Google Sheets alerts work.
-- Ad blockers and iPhone privacy features can't block it.
--
-- Deduplication: the browser Pixel already sends Purchase with
-- eventID = order id. The server event uses the same event_id, so Meta
-- counts each order ONCE even when both arrive.
--
-- How the browser details get here (no change to place_order):
--   the website adds headers to the place_order request
--   (x-cz-fbp, x-cz-fbc, x-cz-src, x-cz-eid). A trigger on orders saves them,
--   plus the customer's IP address and browser (user agent), into
--   order_capi_meta. Only the database can read that table.
--
-- SAFE TO RUN ANYTIME: nothing is sent until the Meta access token is saved
-- (step 2), and a failure here never blocks an order.
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

-- Pixel ID is public (it is already in the website), the token is secret
insert into public.private_config (key, value)
values ('meta_pixel_id', '28809507428687294')
on conflict (key) do nothing;

insert into public.private_config (key, value)
values ('meta_api_version', 'v23.0')
on conflict (key) do nothing;

-- 1. Browser details per order (database-only table)
create table if not exists public.order_capi_meta (
    order_id    uuid primary key references public.orders(id) on delete cascade,
    fbp         text,
    fbc         text,
    ip          text,
    user_agent  text,
    source_url  text,
    external_id text,
    created_at  timestamptz not null default now()
);
alter table public.order_capi_meta enable row level security;
revoke all on public.order_capi_meta from anon, authenticated;

-- 2. Save request headers when an order row is created
create or replace function public.capture_order_capi_meta()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    h jsonb;
begin
    begin
        h := nullif(current_setting('request.headers', true), '')::jsonb;
        if h is null then
            return null;   -- not a website request (e.g. SQL editor)
        end if;

        insert into public.order_capi_meta (order_id, fbp, fbc, ip, user_agent, source_url, external_id)
        values (
            new.id,
            left(nullif(h->>'x-cz-fbp', ''), 200),
            left(nullif(h->>'x-cz-fbc', ''), 500),
            left(nullif(trim(coalesce(
                h->>'cf-connecting-ip',
                split_part(h->>'x-forwarded-for', ',', 1),
                h->>'x-real-ip', '')), ''), 64),
            left(nullif(h->>'user-agent', ''), 500),
            left(nullif(h->>'x-cz-src', ''), 500),
            left(nullif(h->>'x-cz-eid', ''), 100)
        )
        on conflict (order_id) do nothing;
    exception when others then
        raise warning 'CAPI meta capture failed for order %: %', new.id, sqlerrm;
    end;
    return null;
end;
$$;
revoke all on function public.capture_order_capi_meta() from public, anon, authenticated;

drop trigger if exists orders_capture_capi_meta on public.orders;
create trigger orders_capture_capi_meta
    after insert on public.orders
    for each row execute function public.capture_order_capi_meta();

-- 3. Helpers: Meta wants customer details normalized + SHA-256 hashed
create or replace function public.capi_hash(p text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
    select case when coalesce(trim(p), '') = '' then null
                else encode(extensions.digest(convert_to(trim(p), 'UTF8'), 'sha256'), 'hex') end;
$$;
revoke all on function public.capi_hash(text) from public, anon, authenticated;

create or replace function public.capi_phone(p text)
returns text
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
    d text := regexp_replace(coalesce(p, ''), '\D', '', 'g');
begin
    if d = '' then return null; end if;
    if d like '880%' then return d; end if;
    if d like '01%' and length(d) = 11 then return '88' || d; end if;
    if d like '1%' and length(d) = 10 then return '880' || d; end if;
    return d;
end;
$$;
revoke all on function public.capi_phone(text) from public, anon, authenticated;

-- 4. Build and send the Purchase event for one order.
--    p_test_code: only for testing (shows in Events Manager > Test events).
--    Returns the pg_net request id, or null if the token isn't saved yet.
create or replace function public.send_meta_capi_purchase(p_order_id uuid, p_test_code text default null)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_token    text;
    v_pixel    text;
    v_version  text;
    o          record;
    m          record;
    v_addr     jsonb;
    v_first    text;
    v_last     text;
    v_email    text;
    v_city     text;
    v_ids      jsonb;
    v_qty      int;
    v_user     jsonb;
    v_event    jsonb;
    v_body     jsonb;
begin
    select value into v_token   from public.private_config where key = 'meta_capi_token';
    select value into v_pixel   from public.private_config where key = 'meta_pixel_id';
    select value into v_version from public.private_config where key = 'meta_api_version';
    if coalesce(v_token, '') = '' or coalesce(v_pixel, '') = '' then
        return null;
    end if;

    select * into o from public.orders where id = p_order_id;
    if o.id is null then
        return null;
    end if;
    select * into m from public.order_capi_meta where order_id = o.id;

    v_addr  := coalesce(o.shipping_address, '{}'::jsonb);
    v_first := nullif(v_addr->>'first_name', '');
    v_last  := nullif(v_addr->>'last_name', '');
    if v_first is null and coalesce(v_addr->>'name', '') <> '' then
        v_first := split_part(trim(v_addr->>'name'), ' ', 1);
        v_last  := nullif(trim(substr(trim(v_addr->>'name'), length(v_first) + 1)), '');
    end if;
    v_email := lower(trim(coalesce(v_addr->>'email', '')));
    if v_email not like '%_@_%' then v_email := null; end if;
    v_city  := nullif(regexp_replace(lower(coalesce(nullif(v_addr->>'district', ''), v_addr->>'city', '')), '[^a-z]', '', 'g'), '');

    select coalesce(jsonb_agg(distinct oi.product_id::text) filter (where oi.product_id is not null), '[]'::jsonb),
           coalesce(sum(oi.quantity), 0)
    into v_ids, v_qty
    from public.order_items oi
    where oi.order_id = o.id;

    v_user := jsonb_strip_nulls(jsonb_build_object(
        'em',                case when v_email is null then null else jsonb_build_array(public.capi_hash(v_email)) end,
        'ph',                case when public.capi_phone(v_addr->>'phone') is null then null
                                  else jsonb_build_array(public.capi_hash(public.capi_phone(v_addr->>'phone'))) end,
        'fn',                case when v_first is null then null else jsonb_build_array(public.capi_hash(lower(v_first))) end,
        'ln',                case when v_last  is null then null else jsonb_build_array(public.capi_hash(lower(v_last))) end,
        'ct',                case when v_city  is null then null else jsonb_build_array(public.capi_hash(v_city)) end,
        'country',           jsonb_build_array(public.capi_hash('bd')),
        'external_id',       case when coalesce(m.external_id, o.user_id::text) is null then null
                                  else jsonb_build_array(coalesce(m.external_id, o.user_id::text)) end,
        'client_ip_address', m.ip,
        'client_user_agent', m.user_agent,
        'fbp',               m.fbp,
        'fbc',               m.fbc
    ));

    v_event := jsonb_strip_nulls(jsonb_build_object(
        'event_name',       'Purchase',
        'event_time',       case when p_test_code is null then extract(epoch from o.created_at)::bigint
                                 else extract(epoch from now())::bigint end,
        'event_id',         o.id::text,
        'action_source',    'website',
        'event_source_url', coalesce(m.source_url, 'https://choshmazone.com/checkout'),
        'user_data',        v_user,
        'custom_data',      jsonb_build_object(
                                'currency',     'BDT',
                                'value',        round(o.total_amount, 2),
                                'content_ids',  v_ids,
                                'content_type', 'product',
                                'num_items',    greatest(v_qty, 1),
                                'order_id',     o.id::text
                            )
    ));

    v_body := jsonb_build_object('data', jsonb_build_array(v_event));
    if p_test_code is not null then
        v_body := v_body || jsonb_build_object('test_event_code', p_test_code);
    end if;

    return net.http_post(
        url     := 'https://graph.facebook.com/' || coalesce(v_version, 'v23.0') || '/' || v_pixel || '/events',
        body    := v_body,
        params  := jsonb_build_object('access_token', v_token),
        headers := '{"Content-Type": "application/json"}'::jsonb,
        timeout_milliseconds := 10000
    );
end;
$$;
revoke all on function public.send_meta_capi_purchase(uuid, text) from public, anon, authenticated;

-- 5. Send automatically when an order's items are saved (separate from the
--    Telegram/ntfy/Sheets trigger, so one never affects the other)
create or replace function public.trg_order_items_capi()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_order_id uuid;
begin
    for v_order_id in select distinct order_id from new_items where order_id is not null loop
        begin
            perform public.send_meta_capi_purchase(v_order_id);
        exception when others then
            raise warning 'Meta CAPI failed for order %: %', v_order_id, sqlerrm;
        end;
    end loop;
    return null;
end;
$$;
revoke all on function public.trg_order_items_capi() from public, anon, authenticated;

drop trigger if exists order_items_capi on public.order_items;
create trigger order_items_capi
    after insert on public.order_items
    referencing new table as new_items
    for each statement execute function public.trg_order_items_capi();

-- Check (should return 2 rows: orders_capture_capi_meta, order_items_capi)
select tgname from pg_trigger
where tgname in ('orders_capture_capi_meta', 'order_items_capi') and not tgisinternal;
