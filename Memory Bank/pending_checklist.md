# Pending Checklist

Things still to do or confirm. An item is ticked `[x]` only after the owner confirms it is done.
Last updated: 2026-12-13

## 1. Meta fake-order tracking (follow-up on 2026-12-09, Windows reminder "CZ Meta events check" at 10:00 AM)

Background: when an admin changes an order's status, the database sends a custom event to Meta
(`meta_capi_order_status_events.sql`):
- **Confirmed / Shipped / Delivered / Completed** send `OrderConfirmed` (once per order).
- **Cancelled / Returned / Refunded / Fake** send `OrderCancelled` (once per order).
- **Pending** orders send nothing and are never changed automatically.

- [x] **Check the events appear in Meta** (confirmed 2026-12-10: OrderConfirmed 7, OrderCancelled 8, both Active via Conversions API, match quality 7.8/10)
  1. Events Manager > pixel `28809507428687294` > **Overview**.
  2. Set the date range to include Dec 8; search `Order`.
  3. Expected: `OrderConfirmed` and `OrderCancelled` listed (Meta can take up to 24 hours).
- [x] **Create the "Confirmed Order" Custom Conversion** (created 2026-12-10: event `OrderConfirmed`, rule URL contains `choshmazone`, optimization category Purchase, value from the event).
- [x] **Create the "Fake / cancelled buyers" Custom Audience** (created 2026-12-10: website custom audience, event `OrderCancelled`, pixel Choshma Zone, past 180 days, ad account CZ 1392391016296933).
- [ ] **Exclude "Fake / cancelled buyers" from every active ad set** (Ad set > Audience > Exclude).
- [ ] **Switch campaign optimization** to the "Confirmed Order" conversion (owner's decision, after enough confirmed orders per week).

## 2. Meta Conversions API (server-side Purchase)

- [ ] **Confirm customer details are saved on the first real order after the update** (run in Supabase SQL Editor):
  ```sql
  select order_id, fbp is not null as has_fbp, fbc is not null as has_fbc,
         ip is not null as has_ip, user_agent is not null as has_browser
  from public.order_capi_meta order by created_at desc limit 3;
  ```
  Expected: `has_fbp`, `has_ip`, `has_browser` = true (`has_fbc` is true only for visitors from an ad click).

## 3. Order spam protection (live since 2026-12-10)

Per phone number: max 3 orders in 24 hours and 2 in 10 minutes (admins exempt); a phone with a past
**Fake** order can still order, but the Telegram group gets a "possible fake order" warning.
Limits are adjustable in `private_config` (`order_limit_per_day`, `order_limit_per_10min`).

- [x] **Run `order_spam_protection.sql`** in Supabase SQL Editor (installed 2026-12-10 in two parts; both triggers confirmed).
- [x] **Push the website update** (pushed 2026-12-10, commit 3a157eb) (`src/lib/api/orders.js`, `CheckoutModal.jsx`, `Checkout.jsx`): shows blocked customers a Bangla "please call/WhatsApp us" message instead of an error code. Can be pushed before or after the SQL.
- [x] Confirm it's live (verified 2026-12-10).

## 4. Housekeeping

- [ ] Remove `VITE_GOOGLE_SCRIPT_URL` from Vercel environment variables (if still there).
- [ ] Delete test orders `96CD1700` and `BA61636E`.
- [x] Commit and push the Memory Bank updates (2026-12-10, commit 3a157eb).

## 5. Speed and photos (2026-12-13)

- [ ] **Delete the photo backup tables around 2026-12-20**, once all photos still look fine (run in Supabase SQL Editor):
  ```sql
  drop table public.backup_products_20261213;
  drop table public.backup_site_settings_20261213;
  ```
  Expected: "Success. No rows returned". (Made before the "Optimize old photos" run; the old photo files are also still in storage.)

## Done
- [x] Product save RLS error fixed by logging in again; 3 open products policies removed, only admins can change products (2026-12-13).
- [x] Faster site: one database request instead of several, no page jumping, small icons, photos 33.9 MB -> 4.5 MB, full photos in product cards (2026-12-13, live).
- [x] Meta CAPI Purchase events live and tested (2026-12-08).
- [x] `OrderConfirmed` / `OrderCancelled` test events accepted by Meta (2026-12-08).
- [x] "Fake" order status added in Admin > Orders > Order Statuses (2026-12-08).
- [x] Last-7-days events sent for existing Delivered / Fake / Returned orders (2026-12-08).
