-- =====================================================================
-- TELEGRAM ALERTS FROM THE DATABASE - PART 1 of 2 (SAFE: only adds functions)
-- =====================================================================
-- The bot token moves out of the website (where every visitor could read it)
-- into public.private_config, which the browser cannot read.
-- The message has the same layout as before, built from the saved order
-- (so it always shows the real, database-checked prices).
--
-- Nothing is sent automatically yet. Part 2 adds the trigger that sends the
-- alert when place_order saves an order.
-- =====================================================================

-- Escape customer text for Telegram HTML (a "<" in an address would otherwise break the message)
create or replace function public.tg_escape(t text)
returns text
language sql
immutable
as $$
    select replace(replace(replace(coalesce(t, ''), '&', '&amp;'), '<', '&lt;'), '>', '&gt;');
$$;

-- 1,020 style number formatting (like toLocaleString)
create or replace function public.tg_money(n numeric)
returns text
language sql
immutable
as $$
    select case when n = trunc(n) then to_char(n, 'FM999,999,990')
                else to_char(n, 'FM999,999,990.00') end;
$$;

-- Low-level sender: queues the HTTP request with pg_net (sent after the transaction commits)
create or replace function public.send_telegram(p_text text, p_buttons jsonb default null)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_token text;
    v_chat  text;
    v_body  jsonb;
begin
    select value into v_token from public.private_config where key = 'telegram_bot_token';
    select value into v_chat  from public.private_config where key = 'telegram_chat_id';
    if v_token is null or v_chat is null then
        raise warning 'Telegram is not configured in private_config';
        return null;
    end if;

    v_body := jsonb_build_object(
        'chat_id', v_chat,
        'text', p_text,
        'parse_mode', 'HTML',
        'disable_web_page_preview', true,
        'disable_notification', false
    );
    if p_buttons is not null then
        v_body := v_body || jsonb_build_object('reply_markup', jsonb_build_object('inline_keyboard', p_buttons));
    end if;

    return net.http_post(
        url  := 'https://api.telegram.org/bot' || v_token || '/sendMessage',
        body := v_body
    );
end;
$$;

-- Builds and sends the "NEW ORDER RECEIVED" message for one order
create or replace function public.notify_new_order_telegram(p_order_id uuid)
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
    v_email     text;
    v_notes     text;
    v_full_addr text;
    v_items     text;
    v_subtotal  numeric;
    v_delivery  numeric;
    v_is_bkash  boolean;
    v_payment   text;
    v_text      text;
    v_buttons   jsonb;
begin
    select * into o from public.orders where id = p_order_id;
    if o.id is null then
        return null;
    end if;

    v_addr  := coalesce(o.shipping_address, '{}'::jsonb);
    v_name  := nullif(trim(coalesce(v_addr->>'first_name', '') || ' ' || coalesce(v_addr->>'last_name', '')), '');
    v_phone := coalesce(nullif(v_addr->>'phone', ''), 'N/A');
    v_email := nullif(v_addr->>'email', '');
    v_notes := nullif(v_addr->>'notes', '');
    v_full_addr := coalesce(nullif(concat_ws(', ',
                        nullif(v_addr->>'address', ''),
                        nullif(v_addr->>'thana', ''),
                        nullif(v_addr->>'district', '')), ''), 'N/A');

    select string_agg(
               format(E'  %s. <b>%s</b>%s\n     Qty: <b>%s</b> × ৳%s',
                      x.rn,
                      tg_escape(coalesce(x.name, 'Product')),
                      case when coalesce(x.style, 'Default') <> 'Default'
                           then E'\n     <i>' || tg_escape(x.style) || '</i>' else '' end,
                      x.quantity,
                      tg_money(x.unit_price)),
               E'\n\n' order by x.rn),
           sum(x.quantity * x.unit_price)
    into v_items, v_subtotal
    from (
        select row_number() over (order by oi.created_at, oi.id) as rn,
               p.name, oi.style, oi.quantity, oi.unit_price
        from public.order_items oi
        left join public.products p on p.id = oi.product_id
        where oi.order_id = o.id
    ) x;

    v_delivery := o.total_amount - coalesce(v_subtotal, 0);
    v_is_bkash := lower(coalesce(o.payment_method, '')) = 'bkash';
    v_payment  := case when v_is_bkash then '⚡ <b>bKash (Online)</b>' else '💵 <b>Cash on Delivery (COD)</b>' end;
    if v_is_bkash then
        v_payment := v_payment
            || E'\n📱 <b>Sender No:</b> <code>' || tg_escape(coalesce(nullif(o.payment_details->>'bkash_number', ''), 'N/A')) || '</code>'
            || E'\n🔑 <b>Trx ID:</b> <code>' || tg_escape(coalesce(nullif(o.payment_details->>'transaction_id', ''), 'N/A')) || '</code>';
    end if;

    v_text := '🛒 <b>NEW ORDER RECEIVED!</b>' || E'\n'
        || '━━━━━━━━━━━━━━━━━━━━' || E'\n'
        || '🆔 <b>Order ID:</b> <code>#' || upper(left(o.id::text, 8)) || '</code>' || E'\n'
        || '🕒 <b>Time:</b> ' || to_char(o.created_at at time zone 'Asia/Dhaka', 'DD/MM/YYYY "at" HH12:MI AM') || E'\n\n'
        || '👤 <b>CUSTOMER DETAILS</b>' || E'\n'
        || '• <b>Name:</b> ' || tg_escape(coalesce(v_name, 'Guest Customer')) || E'\n'
        || '• <b>Phone:</b> <a href="tel:' || tg_escape(v_phone) || '">' || tg_escape(v_phone) || '</a>' || E'\n'
        || case when v_email is not null then '• <b>Email:</b> ' || tg_escape(v_email) || E'\n' else '' end
        || '• <b>Delivery Address:</b> ' || tg_escape(v_full_addr) || E'\n'
        || case when v_notes is not null then '• <b>Order Note:</b> <i>' || tg_escape(v_notes) || E'</i>\n' else '' end
        || E'\n📦 <b>ORDERED ITEMS</b>\n'
        || coalesce(v_items, '  <i>No items listed</i>') || E'\n\n'
        || '💳 <b>PAYMENT & TOTAL</b>' || E'\n'
        || '• <b>Payment Method:</b> ' || v_payment || E'\n'
        || '• <b>Delivery Charge:</b> ৳' || tg_money(v_delivery) || E'\n'
        || '• <b>Total Payable:</b> <b>৳' || tg_money(o.total_amount) || '</b>' || E'\n'
        || '━━━━━━━━━━━━━━━━━━━━' || E'\n'
        || '<i>Choshma Zone Store Notification</i>';

    v_buttons := jsonb_build_array(jsonb_build_array(
        jsonb_build_object('text', '👁️ View in Admin', 'url', 'https://choshmazone.com/admin/orders')
    ));
    v_digits := regexp_replace(v_phone, '\D', '', 'g');
    if v_digits <> '' then
        v_wa := case when v_digits like '880%' then v_digits
                     when v_digits like '0%' then '88' || v_digits
                     else '880' || v_digits end;
        v_buttons := jsonb_set(v_buttons, '{0}',
            (v_buttons->0) || jsonb_build_array(jsonb_build_object('text', '💬 WhatsApp Customer', 'url', 'https://wa.me/' || v_wa)));
    end if;

    return public.send_telegram(v_text, v_buttons);
end;
$$;

-- Admin panel "Test Telegram" button: send a test message (admins only)
create or replace function public.admin_telegram_test()
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
    if not public.is_admin() then
        raise exception 'Only admins can send test notifications';
    end if;
    return public.send_telegram(
        '🎉 <b>Choshma Zone - Telegram Alerts Connected!</b>' || E'\n'
        || '━━━━━━━━━━━━━━━━━━━━' || E'\n'
        || 'Your order notification system is now working. You will receive real-time push alerts on your phone whenever a customer places an order.' || E'\n'
        || '🕒 Time: ' || to_char(now() at time zone 'Asia/Dhaka', 'DD/MM/YYYY, HH12:MI AM') || E'\n'
        || '━━━━━━━━━━━━━━━━━━━━'
    );
end;
$$;

-- Admin panel: read the result of a sent request (admins only)
create or replace function public.admin_http_result(p_request_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    r record;
begin
    if not public.is_admin() then
        raise exception 'Only admins can read notification results';
    end if;
    select status_code, content into r from net._http_response where id = p_request_id;
    if not found then
        return jsonb_build_object('status', 'pending');
    end if;
    return jsonb_build_object('status', 'done', 'status_code', r.status_code, 'content', left(r.content, 500));
end;
$$;

-- Permissions: senders are never callable from the browser; only the admin helpers are
revoke all on function public.send_telegram(text, jsonb) from public, anon, authenticated;
revoke all on function public.notify_new_order_telegram(uuid) from public, anon, authenticated;
revoke all on function public.admin_telegram_test() from public, anon;
revoke all on function public.admin_http_result(bigint) from public, anon;
grant execute on function public.admin_telegram_test() to authenticated;
grant execute on function public.admin_http_result(bigint) to authenticated;

-- =====================================================================
-- STEP 2 (run separately): save your bot token and chat ID.
-- Use the values of VITE_TELEGRAM_BOT_TOKEN and VITE_TELEGRAM_CHAT_ID from your .env.
-- (Later we replace the token with a new one, because the current one is public.)
-- =====================================================================
-- insert into public.private_config (key, value) values
--     ('telegram_bot_token', 'PASTE_BOT_TOKEN_HERE'),
--     ('telegram_chat_id',   'PASTE_CHAT_ID_HERE')
-- on conflict (key) do update set value = excluded.value;

-- =====================================================================
-- STEP 3 (run separately): send the alert for your latest order as a test.
-- =====================================================================
-- select public.notify_new_order_telegram(id) from public.orders order by created_at desc limit 1;
