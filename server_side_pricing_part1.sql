-- =====================================================================
-- SERVER-SIDE PRICING - PART 1 of 2 (SAFE: only adds a function)
-- =====================================================================
-- Adds public.place_order(). The database looks up real prices and
-- calculates the delivery fee and total itself, then saves the order
-- and its items in ONE step (no more orphaned 0-item orders).
--
-- Price rules (same as the website):
--   unit price = variant price (if the chosen variant has one > 0) else product price
--              + lens package price (site_settings 'lens_packages_settings',
--                falling back to the built-in default packages)
--   delivery   = 0 if 3+ items in total, otherwise by zone:
--                inside Dhaka 70, Dhaka Sub-Urban 100, outside Dhaka 120
--                (zone from the quick checkout, else from the district)
--
-- If the cart's prices or total differ from the database, nothing is saved
-- and the function returns {"error":"price_changed", ...} with the current
-- prices, so the website can update the cart and ask the customer to confirm.
--
-- Running this changes nothing on the live site until the new frontend
-- is deployed. After deploying, run server_side_pricing_part2_lockdown.sql.
-- =====================================================================

create or replace function public.place_order(
    p_order jsonb,
    p_items jsonb,
    p_expected_total numeric
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
    v_lens_packages jsonb;
    v_item          jsonb;
    v_product       record;
    v_variant       jsonb;
    v_variant_price numeric;
    v_lens_id       text;
    v_lens_pkg      jsonb;
    v_lens_price    numeric;
    v_unit          numeric;
    v_client_unit   numeric;
    v_qty           int;
    v_style         text;
    v_lens_text     text;
    v_total_qty     int := 0;
    v_subtotal      numeric := 0;
    v_delivery      numeric;
    v_total         numeric;
    v_zone          text := p_order #>> '{shipping_address,delivery_zone}';
    v_district      text := p_order #>> '{shipping_address,district}';
    v_payment       text := coalesce(nullif(p_order->>'payment_method', ''), 'cod');
    v_lines         jsonb := '[]'::jsonb;
    v_changed       jsonb := '[]'::jsonb;
    v_order_id      uuid := gen_random_uuid();
begin
    if jsonb_typeof(p_items) is distinct from 'array'
       or jsonb_array_length(p_items) = 0
       or jsonb_array_length(p_items) > 50 then
        raise exception 'INVALID_CART';
    end if;

    if v_payment not in ('cod', 'bkash') then
        raise exception 'INVALID_PAYMENT_METHOD';
    end if;

    -- Lens packages: admin settings, else the same defaults as the website
    begin
        select value::jsonb into v_lens_packages
        from public.site_settings where key = 'lens_packages_settings';
    exception when others then
        v_lens_packages := null;
    end;
    if v_lens_packages is null
       or jsonb_typeof(v_lens_packages) <> 'array'
       or jsonb_array_length(v_lens_packages) = 0 then
        v_lens_packages := '[
            {"id":"frame_only","name":"Frame Only / Demo Lens","price":0},
            {"id":"zero_power_blue","name":"Zero Power Blue-Cut","price":500},
            {"id":"single_vision","name":"Single Vision Prescription","price":800},
            {"id":"blue_cut_rx","name":"Blue-Cut Prescription Lens","price":1200},
            {"id":"photochromic_rx","name":"Photochromic Transition + Blue-Cut","price":1800},
            {"id":"progressive_rx","name":"Progressive / Multifocal","price":2500}
        ]'::jsonb;
    end if;

    for v_item in select e.val from jsonb_array_elements(p_items) as e(val)
    loop
        -- Quantity
        if coalesce(v_item->>'quantity', '') !~ '^\d{1,3}$' then
            raise exception 'INVALID_QUANTITY';
        end if;
        v_qty := (v_item->>'quantity')::int;
        if v_qty < 1 or v_qty > 100 then
            raise exception 'INVALID_QUANTITY';
        end if;

        -- Product
        if coalesce(v_item->>'product_id', '') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
            raise exception 'PRODUCT_UNAVAILABLE';
        end if;
        select id, name, price, variants, is_active
        into v_product
        from public.products
        where id = (v_item->>'product_id')::uuid;
        if v_product.id is null or v_product.is_active = false then
            raise exception 'PRODUCT_UNAVAILABLE: %', coalesce(v_product.name, 'unknown product');
        end if;

        -- Variant price (only when the exact variant was chosen, same as the website)
        v_variant := null;
        v_variant_price := null;
        if nullif(v_item->>'variant_id', '') is not null
           and jsonb_typeof(v_product.variants) = 'array' then
            select e.val into v_variant
            from jsonb_array_elements(v_product.variants) as e(val)
            where e.val->>'id' = v_item->>'variant_id'
            limit 1;
            if v_variant is not null and coalesce(v_variant->>'price', '') ~ '^\s*\d+(\.\d+)?\s*$' then
                v_variant_price := trim(v_variant->>'price')::numeric;
            end if;
        end if;

        -- Lens package
        v_lens_id := coalesce(nullif(v_item->>'lens_id', ''), 'frame_only');
        select e.val into v_lens_pkg
        from jsonb_array_elements(v_lens_packages) as e(val)
        where e.val->>'id' = v_lens_id
        limit 1;
        if v_lens_pkg is null then
            if v_lens_id = 'frame_only' then
                v_lens_price := 0;
            else
                raise exception 'LENS_UNAVAILABLE';
            end if;
        elsif coalesce(v_lens_pkg->>'price', '') ~ '^\s*\d+(\.\d+)?\s*$' then
            v_lens_price := trim(v_lens_pkg->>'price')::numeric;
        else
            v_lens_price := 0;
        end if;

        v_unit := case when coalesce(v_variant_price, 0) > 0 then v_variant_price
                       else coalesce(v_product.price, 0) end
                  + v_lens_price;

        -- Compare with the price the customer saw
        v_client_unit := case when coalesce(v_item->>'unit_price', '') ~ '^\s*-?\d+(\.\d+)?\s*$'
                              then (v_item->>'unit_price')::numeric end;
        if v_client_unit is null or abs(v_client_unit - v_unit) > 0.009 then
            v_changed := v_changed || jsonb_build_object(
                'cart_item_id', v_item->>'cart_item_id',
                'unit_price', v_unit
            );
        end if;

        -- Description shown to staff: the lens NAME always comes from the database
        v_style := nullif(trim(coalesce(v_item->>'style_base', '')), '');
        if v_lens_id <> 'frame_only' then
            v_lens_text := 'Lens: ' || coalesce(v_lens_pkg->>'name', v_lens_id)
                           || coalesce(v_item->>'lens_extra', '');
            v_style := case when v_style is null then v_lens_text else v_style || ' | ' || v_lens_text end;
        end if;

        v_total_qty := v_total_qty + v_qty;
        v_subtotal := v_subtotal + v_unit * v_qty;

        v_lines := v_lines || jsonb_build_object(
            'product_id', v_product.id,
            'quantity', v_qty,
            'unit_price', v_unit,
            'style', coalesce(v_style, 'Default'),
            'selected_color', nullif(v_item->>'color', ''),
            'selected_size', nullif(v_item->>'size', ''),
            'variant_info', coalesce(v_item->'variant_info', 'null'::jsonb)
        );
    end loop;

    -- Delivery fee
    v_delivery := case
        when v_total_qty >= 3 then 0
        when v_zone = 'inside' then 70
        when v_zone = 'sub' then 100
        when v_zone = 'outside' then 120
        when v_district = 'Dhaka' then 70
        when v_district = 'Dhaka Sub-Urban' then 100
        else 120
    end;
    v_total := v_subtotal + v_delivery;

    if jsonb_array_length(v_changed) > 0
       or p_expected_total is null
       or abs(p_expected_total - v_total) > 0.009 then
        return jsonb_build_object(
            'error', 'price_changed',
            'items', v_changed,
            'delivery_charge', v_delivery,
            'total', v_total
        );
    end if;

    -- Save order + items together (all or nothing)
    insert into public.orders (id, user_id, total_amount, status, payment_method, shipping_address, payment_details)
    values (
        v_order_id,
        auth.uid(),
        v_total,
        'pending',
        v_payment,
        coalesce(p_order->'shipping_address', '{}'::jsonb),
        coalesce(p_order->'payment_details', '{}'::jsonb)
    );

    insert into public.order_items (order_id, product_id, quantity, unit_price, style, selected_color, selected_size, variant_id, variant_info)
    select v_order_id,
           (e.l->>'product_id')::uuid,
           (e.l->>'quantity')::int,
           (e.l->>'unit_price')::numeric,
           e.l->>'style',
           e.l->>'selected_color',
           e.l->>'selected_size',
           null,
           case when jsonb_typeof(e.l->'variant_info') = 'null' then null else e.l->'variant_info' end
    from jsonb_array_elements(v_lines) as e(l);

    return jsonb_build_object(
        'order_id', v_order_id,
        'total_amount', v_total,
        'delivery_charge', v_delivery
    );
end;
$$;

revoke all on function public.place_order(jsonb, jsonb, numeric) from public;
grant execute on function public.place_order(jsonb, jsonb, numeric) to anon, authenticated;
