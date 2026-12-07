-- =====================================================================
-- TELEGRAM ALERTS FROM THE DATABASE - PART 2 of 2 (turns on automatic alerts)
-- =====================================================================
-- Run this at the same time as you push the website update that removes the
-- browser Telegram call (otherwise each order is announced twice for a moment).
--
-- 1. Message: the lens / prescription details get their own "👓 Lens:" line again
--    (as in the old browser message), instead of being part of the style line.
-- 2. Trigger: when place_order saves an order's items, the alert is queued.
--    If anything about the alert fails, the order is still saved.
-- =====================================================================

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

    -- style is "Black, Medium | Lens: Blue Cut [Rx: ...]", "Lens: ...", "Black, Medium" or "Default"
    select string_agg(
               format(E'  %s. <b>%s</b>%s%s\n     Qty: <b>%s</b> × ৳%s',
                      x.rn,
                      tg_escape(coalesce(x.name, 'Product')),
                      case when x.style_part not in ('', 'Default')
                           then E'\n     <i>' || tg_escape(x.style_part) || '</i>' else '' end,
                      case when x.lens_part is not null
                           then E'\n     👓 <b>Lens:</b> ' || tg_escape(x.lens_part) else '' end,
                      x.quantity,
                      tg_money(x.unit_price)),
               E'\n\n' order by x.rn),
           sum(x.quantity * x.unit_price)
    into v_items, v_subtotal
    from (
        select row_number() over (order by oi.created_at, oi.id) as rn,
               p.name, oi.quantity, oi.unit_price,
               trim(regexp_replace(coalesce(oi.style, ''), '\s*\|?\s*Lens: .*$', '')) as style_part,
               nullif(trim(substring(coalesce(oi.style, '') from 'Lens: (.*)$')), '') as lens_part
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

revoke all on function public.notify_new_order_telegram(uuid) from public, anon, authenticated;

-- Trigger function: one alert per order in the inserted batch of items
create or replace function public.trg_order_items_telegram()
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
            perform public.notify_new_order_telegram(v_order_id);
        exception when others then
            -- Never let a notification problem cancel the order
            raise warning 'Telegram alert failed for order %: %', v_order_id, sqlerrm;
        end;
    end loop;
    return null;
end;
$$;

revoke all on function public.trg_order_items_telegram() from public, anon, authenticated;

drop trigger if exists order_items_telegram_alert on public.order_items;
create trigger order_items_telegram_alert
    after insert on public.order_items
    referencing new table as new_items
    for each statement
    execute function public.trg_order_items_telegram();

-- Check: should return one row, "order_items_telegram_alert"
select tgname from pg_trigger where tgname = 'order_items_telegram_alert';
