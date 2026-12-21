-- Turns every "completed" order into "delivered", so there is only one status.
-- The Meta trigger is off during the change, so no events are sent for old orders.
-- If anything fails, nothing is changed.
begin;

alter table public.orders disable trigger orders_capi_status;

update public.orders
set status = 'delivered'
where lower(trim(status)) = 'completed';

alter table public.orders enable trigger orders_capi_status;

commit;

-- Check: no "completed" row, and meta_trigger is "O" (on) in every row
select status,
       count(*) as orders,
       (select tgenabled from pg_trigger where tgname = 'orders_capi_status') as meta_trigger
from public.orders
group by status
order by orders desc;
