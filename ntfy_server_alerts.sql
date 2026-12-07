-- =====================================================================
-- NTFY PHONE ALERTS FROM THE DATABASE
-- =====================================================================
-- Before: the website sent ntfy alerts from the visitor's browser, and the
-- topic name was in the website code, so anyone could subscribe to it (and
-- read every order) or send fake order alerts.
-- After: a NEW random topic name is kept in public.private_config (the browser
-- cannot read it); the database sends the alert when an order is saved.
-- Admins see the topic in Admin > Orders > Phone Alerts.
--
-- Safe to run before pushing the website update: the old topic keeps getting
-- alerts from the live site until you push; the new topic gets them from here.
-- =====================================================================

-- 1. New secret topic (only created once; running this file again keeps it)
insert into public.private_config (key, value)
values ('ntfy_topic', 'cz_' || replace(gen_random_uuid()::text, '-', ''))
on conflict (key) do nothing;

-- 2. Low-level sender (sent after the transaction commits)
create or replace function public.send_ntfy(p_payload jsonb)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_topic text;
begin
    select value into v_topic from public.private_config where key = 'ntfy_topic';
    if v_topic is null or v_topic = '' then
        raise warning 'ntfy is not configured in private_config';
        return null;
    end if;
    return net.http_post(
        url  := 'https://ntfy.sh',
        body := p_payload || jsonb_build_object('topic', v_topic)
    );
end;
$$;

-- 3. "New Order" phone alert for one order (same layout as before)
create or replace function public.notify_new_order_ntfy(p_order_id uuid)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    o           record;
    v_addr      jsonb;
    v_name      text;
    v_phone     text;
    v_digits    text;
    v_wa        text;
    v_full_addr text;
    v_items     text;
    v_admin_url text := 'https://choshmazone.com/admin/orders';
    v_actions   jsonb;
begin
    select * into o from public.orders where id = p_order_id;
    if o.id is null then
        return null;
    end if;

    v_addr  := coalesce(o.shipping_address, '{}'::jsonb);
    v_name  := coalesce(nullif(trim(coalesce(v_addr->>'first_name', '') || ' ' || coalesce(v_addr->>'last_name', '')), ''), 'Guest Customer');
    v_phone := coalesce(nullif(v_addr->>'phone', ''), 'N/A');
    v_full_addr := coalesce(nullif(concat_ws(', ',
                        nullif(v_addr->>'address', ''),
                        nullif(v_addr->>'thana', ''),
                        nullif(v_addr->>'district', '')), ''), 'N/A');

    select string_agg(coalesce(p.name, 'Item') || ' (x' || oi.quantity || ')', ', ' order by oi.created_at, oi.id)
    into v_items
    from public.order_items oi
    left join public.products p on p.id = oi.product_id
    where oi.order_id = o.id;

    v_actions := jsonb_build_array(
        jsonb_build_object('action', 'view', 'label', '👁️ View Order', 'url', v_admin_url, 'clear', true)
    );
    v_digits := regexp_replace(v_phone, '\D', '', 'g');
    if v_digits <> '' then
        v_wa := case when v_digits like '880%' then v_digits
                     when v_digits like '0%' then '88' || v_digits
                     else '880' || v_digits end;
        v_actions := v_actions
            || jsonb_build_array(jsonb_build_object('action', 'view', 'label', '📞 Call (' || right(v_digits, 5) || ')', 'url', 'tel:' || v_digits))
            || jsonb_build_array(jsonb_build_object('action', 'view', 'label', '💬 WhatsApp', 'url', 'https://wa.me/' || v_wa));
    end if;

    return public.send_ntfy(jsonb_build_object(
        'title',    '💰 New Order #' || upper(left(o.id::text, 8)) || ' (৳' || tg_money(o.total_amount) || ')',
        'message',  '👤 ' || v_name || E'\n'
                 || '📞 ' || v_phone || E'\n'
                 || '📍 ' || v_full_addr || E'\n'
                 || '📦 ' || coalesce(v_items, '1x Product') || E'\n'
                 || '💳 ' || upper(coalesce(o.payment_method, 'cod')),
        'priority', 4,
        'tags',     jsonb_build_array('moneybag', 'eyeglasses', 'shopping_cart'),
        'click',    v_admin_url,
        'actions',  v_actions
    ));
end;
$$;

-- 4. Admin panel helpers (admins only)
create or replace function public.admin_ntfy_test()
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    if not public.is_admin() then
        raise exception 'Only admins can send test notifications';
    end if;
    return public.send_ntfy(jsonb_build_object(
        'title',    '🔔 Choshma Zone - Phone Alerts Connected!',
        'message',  'You will get an alert like this whenever a customer places an order.' || E'\n'
                 || '🕒 ' || to_char(now() at time zone 'Asia/Dhaka', 'DD/MM/YYYY, HH12:MI AM'),
        'priority', 5,
        'tags',     jsonb_build_array('bell', 'tada', 'eyeglasses'),
        'click',    'https://choshmazone.com/admin/orders'
    ));
end;
$$;

create or replace function public.admin_ntfy_topic()
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    if not public.is_admin() then
        raise exception 'Only admins can see the alert topic';
    end if;
    return (select value from public.private_config where key = 'ntfy_topic');
end;
$$;

-- 5. One trigger for all new-order alerts (replaces the Telegram-only trigger)
create or replace function public.trg_order_items_alerts()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_order_id uuid;
begin
    for v_order_id in select distinct order_id from new_items where order_id is not null loop
        -- Each alert separately: a problem with one never stops the other, or the order
        begin
            perform public.notify_new_order_telegram(v_order_id);
        exception when others then
            raise warning 'Telegram alert failed for order %: %', v_order_id, sqlerrm;
        end;
        begin
            perform public.notify_new_order_ntfy(v_order_id);
        exception when others then
            raise warning 'ntfy alert failed for order %: %', v_order_id, sqlerrm;
        end;
    end loop;
    return null;
end;
$$;

drop trigger if exists order_items_telegram_alert on public.order_items;
drop trigger if exists order_items_alerts on public.order_items;
create trigger order_items_alerts
    after insert on public.order_items
    referencing new table as new_items
    for each statement
    execute function public.trg_order_items_alerts();
drop function if exists public.trg_order_items_telegram();

-- 6. Permissions
revoke all on function public.send_ntfy(jsonb) from public, anon, authenticated;
revoke all on function public.notify_new_order_ntfy(uuid) from public, anon, authenticated;
revoke all on function public.trg_order_items_alerts() from public, anon, authenticated;
revoke all on function public.admin_ntfy_test() from public, anon;
revoke all on function public.admin_ntfy_topic() from public, anon;
grant execute on function public.admin_ntfy_test() to authenticated;
grant execute on function public.admin_ntfy_topic() to authenticated;

-- Check: should return one row, "order_items_alerts"
select tgname from pg_trigger where tgname in ('order_items_alerts', 'order_items_telegram_alert');
