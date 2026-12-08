-- =====================================================================
-- GOOGLE SHEETS ORDER LOG FROM THE DATABASE - PART 2 of 2 (turns it on)
-- =====================================================================
-- Run this at the same time as you push the website update that removes the
-- browser Google Sheets call (otherwise orders are logged twice for a moment).
-- Adds the sheet log to the same new-order trigger as Telegram and ntfy.
-- Each step is separate: a problem with one never stops the others, or the order.
-- =====================================================================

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
        begin
            perform public.notify_new_order_sheets(v_order_id);
        exception when others then
            raise warning 'Google Sheets log failed for order %: %', v_order_id, sqlerrm;
        end;
    end loop;
    return null;
end;
$$;

revoke all on function public.trg_order_items_alerts() from public, anon, authenticated;

-- Check: the trigger function now mentions the sheet log (should return true)
select position('notify_new_order_sheets' in prosrc) > 0 as sheets_enabled
from pg_proc where proname = 'trg_order_items_alerts';
