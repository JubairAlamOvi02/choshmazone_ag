-- =====================================================================
-- META CAPI - ORDER STATUS EVENTS (real vs fake orders)
-- =====================================================================
-- Run AFTER meta_capi_server_events.sql.
--
-- Meta cannot "un-count" a Purchase, so instead the database sends two
-- extra custom events when an admin changes an order's status:
--
--   OrderConfirmed  -> status becomes confirmed / shipped / delivered / completed
--                      (sent once per order, with the order value in BDT).
--                      In Meta, create a Custom Conversion on this event and
--                      optimize campaigns for it, so fake orders stop
--                      teaching Meta who to show ads to.
--
--   OrderCancelled  -> status becomes cancelled / returned / refunded / fake
--                      (sent once per order). In Meta, build a Custom Audience
--                      of people with this event and exclude it from ads.
--
-- Same customer matching as the Purchase event (hashed phone, email, name,
-- district + IP, browser, fbp/fbc saved at checkout).
-- A failure here never blocks the status change.
-- =====================================================================

-- 1. Log of status events already sent (database-only), so each is sent once
create table if not exists public.order_capi_events (
    order_id    uuid not null references public.orders(id) on delete cascade,
    event_name  text not null,
    request_id  bigint,
    sent_at     timestamptz not null default now(),
    primary key (order_id, event_name)
);
alter table public.order_capi_events enable row level security;
revoke all on public.order_capi_events from anon, authenticated;

-- 2. General sender: any event name for one order.
--    Returns the pg_net request id, or null if the token isn't saved.
create or replace function public.send_meta_capi_event(
    p_order_id   uuid,
    p_event_name text,
    p_event_id   text,
    p_test_code  text default null
)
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
        'event_name',       p_event_name,
        -- Purchase keeps the order time; status events happen "now"
        'event_time',       case when p_event_name = 'Purchase' and p_test_code is null
                                 then extract(epoch from o.created_at)::bigint
                                 else extract(epoch from now())::bigint end,
        'event_id',         p_event_id,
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
revoke all on function public.send_meta_capi_event(uuid, text, text, text) from public, anon, authenticated;

-- 3. Purchase now uses the general sender (same behaviour as before)
create or replace function public.send_meta_capi_purchase(p_order_id uuid, p_test_code text default null)
returns bigint
language sql
security definer
set search_path = public, pg_temp
as $$
    select public.send_meta_capi_event(p_order_id, 'Purchase', p_order_id::text, p_test_code);
$$;
revoke all on function public.send_meta_capi_purchase(uuid, text) from public, anon, authenticated;

-- 4. Which Meta event a status means (null = none)
create or replace function public.capi_status_event(p_status text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
    select case
        when lower(coalesce(p_status, '')) in ('confirmed', 'shipped', 'delivered', 'completed')
            then 'OrderConfirmed'
        when lower(coalesce(p_status, '')) in ('cancelled', 'canceled', 'returned', 'refunded', 'fake', 'fake_order')
            then 'OrderCancelled'
        else null
    end;
$$;
revoke all on function public.capi_status_event(text) from public, anon, authenticated;

-- 5. Send once when an admin changes the status
create or replace function public.trg_orders_capi_status()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_event text;
    v_req   bigint;
begin
    begin
        v_event := public.capi_status_event(new.status);
        if v_event is null then
            return null;
        end if;
        if exists (select 1 from public.order_capi_events
                   where order_id = new.id and event_name = v_event) then
            return null;
        end if;

        v_req := public.send_meta_capi_event(
            new.id, v_event,
            new.id::text || case when v_event = 'OrderConfirmed' then '-confirmed' else '-cancelled' end
        );
        if v_req is not null then
            insert into public.order_capi_events (order_id, event_name, request_id)
            values (new.id, v_event, v_req)
            on conflict do nothing;
        end if;
    exception when others then
        raise warning 'Meta CAPI status event failed for order %: %', new.id, sqlerrm;
    end;
    return null;
end;
$$;
revoke all on function public.trg_orders_capi_status() from public, anon, authenticated;

drop trigger if exists orders_capi_status on public.orders;
create trigger orders_capi_status
    after update of status on public.orders
    for each row
    when (new.status is distinct from old.status)
    execute function public.trg_orders_capi_status();

-- Check (should return 1 row: orders_capi_status)
select tgname from pg_trigger where tgname = 'orders_capi_status' and not tgisinternal;
