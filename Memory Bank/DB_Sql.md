-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.categories (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  name text NOT NULL,
  slug text,
  description text,
  image_url text,
  is_active boolean DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT categories_pkey PRIMARY KEY (id),
  CONSTRAINT categories_name_key UNIQUE (name)
);

-- Migration for is_active column:
-- alter table public.categories add column if not exists is_active boolean default true;
-- update public.categories set is_active = true where is_active is null;

CREATE TABLE public.order_items (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  order_id uuid NOT NULL,
  product_id uuid,
  quantity integer NOT NULL,
  unit_price numeric NOT NULL,
  style text,
  selected_color text,
  selected_size text,
  variant_id uuid, -- legacy relational variant ID (set to null for dynamic JSON variants)
  variant_info jsonb, -- snapshot of dynamic product variant payload (color, size, etc.)
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT order_items_pkey PRIMARY KEY (id),
  CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id),
  CONSTRAINT order_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL
);

CREATE TABLE public.orders (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  user_id uuid,
  status text DEFAULT 'pending'::text CHECK (status = ANY (ARRAY['pending'::text, 'processing'::text, 'shipped'::text, 'cancelled'::text, 'completed'::text])),
  total_amount numeric NOT NULL,
  shipping_address jsonb,
  payment_method text,
  payment_details jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT orders_pkey PRIMARY KEY (id),
  CONSTRAINT orders_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);
CREATE TABLE public.products (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  name text NOT NULL,
  description text,
  price numeric NOT NULL,
  stock_quantity integer DEFAULT 0,
  category text,
  image_url text,
  is_active boolean DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  style text,
  images text[],
  brand text,
  frame_material text,
  lens_material text,
  lens_technology text,
  lens_color text,
  frame_color text,
  color text,
  frame_width text,
  lens_width text,
  bridge_width text,
  temple_length text,
  face_shape text,
  spec_frame text,
  spec_lens text,
  spec_hardware text,
  spec_weight text,
  shipping_info text,
  variants jsonb DEFAULT '[]'::jsonb,
  CONSTRAINT products_pkey PRIMARY KEY (id)
);
CREATE TABLE public.profiles (
  id uuid NOT NULL,
  full_name text,
  role text DEFAULT 'customer'::text CHECK (role = ANY (ARRAY['admin'::text, 'customer'::text])),
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT profiles_pkey PRIMARY KEY (id),
  CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id)
);
CREATE TABLE public.reviews (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL,
  user_id uuid NOT NULL,
  rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment text,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  user_name text,
  CONSTRAINT reviews_pkey PRIMARY KEY (id),
  CONSTRAINT reviews_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id),
  CONSTRAINT reviews_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id)
);
CREATE TABLE public.wishlist (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL,
  product_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT wishlist_pkey PRIMARY KEY (id),
  CONSTRAINT wishlist_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id),
  CONSTRAINT wishlist_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id),
  CONSTRAINT wishlist_unique_item UNIQUE (user_id, product_id)
);

CREATE TABLE public.site_settings (
  key text NOT NULL,
  value text NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT site_settings_pkey PRIMARY KEY (key)
);

-- Web Logs & Conversion Funnel Analytics Tables
CREATE TABLE public.visitor_sessions (
  id text NOT NULL, -- session UUID (sessionStorage)
  visitor_id text NOT NULL, -- persistent client identifier (localStorage UUID)
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  first_page text,
  last_page text,
  referrer text,
  device_type text, -- 'mobile', 'tablet', 'desktop'
  browser text,
  operating_system text,
  ip_address text,
  city text,
  region text,
  country text,
  isp text,
  page_views_count integer DEFAULT 1,
  has_viewed_product boolean DEFAULT false,
  has_added_to_cart boolean DEFAULT false,
  has_initiated_checkout boolean DEFAULT false,
  has_purchased boolean DEFAULT false,
  total_purchased_amount numeric(10,2) DEFAULT 0,
  order_id uuid,
  started_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  last_active_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT visitor_sessions_pkey PRIMARY KEY (id)
);

CREATE TABLE public.web_events (
  id uuid NOT NULL DEFAULT uuid_generate_v4(),
  session_id text NOT NULL,
  visitor_id text NOT NULL,
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  event_type text NOT NULL, -- 'page_view', 'view_product', 'add_to_cart', 'remove_from_cart', 'initiate_checkout', 'purchase', 'wishlist_add'
  path text NOT NULL,
  page_title text,
  metadata jsonb DEFAULT '{}'::jsonb, -- product info, cart value, order details, etc.
  device_type text,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT web_events_pkey PRIMARY KEY (id)
);

-- Common site_settings keys:
-- 'checkout_field_settings': JSON object mapping field IDs ('name', 'phone', 'email', 'address', 'district', 'thana', 'city', 'zip', 'notes') to their required, enabled, label, and placeholder settings.
-- 'lens_packages_settings': JSON array of optical lens packages (id, name, price, subtitle, features, isPrescription, is_active, order)
-- 'hero_banner_*': Homepage hero configuration (image, badge, title, highlight, description, btn_text, btn_link, btn_style, btn_shape, btn_size, btn_icon)
-- 'collections_hero_*': Collections page header banner (bg, badge, title, description)
-- 'promo_banner_*': Promotional highlight banner configuration (image, badge, title, description, button, link)
-- 'contact_title', 'contact_description': Main headline and intro paragraph for the Contact Us page
-- 'contact_showroom_title', 'contact_showroom_address': Showroom physical location title and multi-line address
-- 'contact_email_title', 'contact_email': Support email label and recipient address
-- 'contact_phone_title', 'contact_phone': Hotline section label and telephone number
-- 'spotlight_settings': JSON object containing spotlight items array (id, title, subtitle, media_type ['video'|'image'], media_url, thumbnail_url, product_id, product_name, is_active, order)
-- 'product_showcase_sections': JSON array of curated showcase sections (id, title, subtitle, enabled, currency, columns, show_badge, show_title, show_quick_actions, order, items: [{id, product_id, title, image, price, original_price, badge, show_badge, custom_link}])

-- Realtime Publication (enable live order alerts without polling):
-- ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;
-- ALTER TABLE public.orders REPLICA IDENTITY FULL;
-- =====================================================================
-- Security hardening (December 2026)
-- Source files in the project root: secure_orders_rls_part1_safe.sql, secure_orders_rls_part2_lockdown.sql,
-- secure_profiles.sql, server_side_pricing_part1.sql, server_side_pricing_part2_lockdown.sql,
-- telegram_server_alerts_part1.sql, telegram_server_alerts_part2_trigger.sql, ntfy_server_alerts.sql,
-- sheets_server_log_part1.sql, sheets_server_log_part2_trigger.sql, meta_capi_server_events.sql
-- =====================================================================

-- Secrets, readable only by database functions (RLS on, no policies)
CREATE TABLE public.private_config (
  key text PRIMARY KEY,   -- 'telegram_bot_token', 'telegram_chat_id', 'ntfy_topic', 'google_script_url', 'google_script_secret',
                          -- 'meta_capi_token', 'meta_pixel_id', 'meta_api_version'
  value text NOT NULL
);

-- Track Order one-time codes (RLS on, no policies)
CREATE TABLE public.tracking_otps (
  phone text PRIMARY KEY,           -- 10 digits, e.g. 17XXXXXXXX
  otp_hash text NOT NULL,           -- sha256 of the 6-digit code
  attempts int NOT NULL DEFAULT 0,  -- max 5
  expires_at timestamptz NOT NULL,  -- 10 minutes
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Browser details for the Meta Conversions API (RLS on, no policies)
CREATE TABLE public.order_capi_meta (
  order_id uuid PRIMARY KEY REFERENCES public.orders(id) ON DELETE CASCADE,
  fbp text, fbc text,               -- Meta cookies (_fbp, _fbc)
  ip text, user_agent text,         -- from request headers
  source_url text, external_id text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- RLS policies (current)
-- orders:       "Admins manage orders" (ALL, is_admin()); customers SELECT own (user_id = auth.uid()). No INSERT for customers/anon.
-- order_items:  "Admins manage order items" (ALL, is_admin()); customers SELECT items of own orders. No INSERT for customers/anon.
-- profiles:     "Users can view own profile" (SELECT), "Users can insert their own profile" (role must be 'customer'),
--               "Admins manage profiles" (ALL, is_admin()). Trigger prevent_role_self_escalation blocks role changes by non-admins.

-- Database functions (SECURITY DEFINER, search_path = public, pg_temp)
-- is_admin()                                   -> profiles.role = 'admin' for auth.uid()
-- place_order(p_order jsonb, p_items jsonb, p_expected_total numeric) returns jsonb
--     Recalculates prices (variant price if variant_id matches, lens package from site_settings.lens_packages_settings),
--     delivery (0 for 3+ items; Dhaka 70, Dhaka Sub-Urban 100, else 120) and total. Mismatch -> {error:'price_changed', items, total, delivery_charge}.
--     Otherwise inserts orders + order_items in one transaction -> {order_id, total_amount, delivery_charge}.
--     Errors: INVALID_CART, INVALID_QUANTITY, PRODUCT_UNAVAILABLE, LENS_UNAVAILABLE, INVALID_PAYMENT_METHOD.
-- request_tracking_otp(p_phone) / verify_tracking_otp(p_phone, p_otp)   -> Track Order email OTP (via Apps Script sendOTP, pg_net)
-- get_recent_purchased_products(p_limit)       -> product IDs only
-- get_reviewer_names(p_ids uuid[])             -> reviewer display names
-- tg_escape(text), tg_money(numeric)           -> Telegram HTML helpers
-- send_telegram(p_text, p_buttons), notify_new_order_telegram(p_order_id)   -> not callable from the browser
-- send_ntfy(p_payload), notify_new_order_ntfy(p_order_id)                   -> not callable from the browser
-- admin_telegram_test(), admin_ntfy_test(), admin_ntfy_topic(), admin_http_result(p_request_id)   -> admins only

-- Trigger: one alert per new order (Telegram group + ntfy), each in its own exception block
-- CREATE TRIGGER order_items_alerts AFTER INSERT ON public.order_items
--   REFERENCING NEW TABLE AS new_items FOR EACH STATEMENT EXECUTE FUNCTION public.trg_order_items_alerts();
-- send_apps_script(p_payload jsonb)             -> POST to private_config.google_script_url with 'secret' = google_script_secret (not callable from the browser)
-- notify_new_order_sheets(p_order_id uuid)      -> Google Sheets order row + confirmation email via the Apps Script (not callable from the browser)
-- trg_order_items_alerts() now runs: notify_new_order_telegram, notify_new_order_ntfy, notify_new_order_sheets

-- Meta Conversions API (meta_capi_server_events.sql)
-- capture_order_capi_meta()  -> trigger orders_capture_capi_meta (AFTER INSERT ON orders, per row): saves x-cz-fbp/fbc/src/eid
--                               request headers + IP + user agent into order_capi_meta
-- capi_hash(text), capi_phone(text)             -> SHA-256 hex / 8801... phone normalization
-- send_meta_capi_purchase(p_order_id uuid, p_test_code text default null) returns bigint (pg_net request id)
--     POST graph.facebook.com/<meta_api_version>/<meta_pixel_id>/events, event_id = order id (dedup with browser Pixel)
-- Status events (meta_capi_order_status_events.sql)
-- order_capi_events (order_id, event_name, request_id, sent_at), PK (order_id, event_name), RLS on, no policies
-- send_meta_capi_event(p_order_id, p_event_name, p_event_id, p_test_code) -> general sender; send_meta_capi_purchase wraps it
-- capi_status_event(status) -> 'OrderConfirmed' | 'OrderCancelled' | null
-- CREATE TRIGGER orders_capi_status AFTER UPDATE OF status ON public.orders FOR EACH ROW
--   WHEN (new.status IS DISTINCT FROM old.status) EXECUTE FUNCTION public.trg_orders_capi_status();
-- Spam protection (order_spam_protection.sql, pending install)
-- phone_key(text) -> last 10 digits; index orders_phone_key_idx
-- private_config: 'order_limit_per_day' (3), 'order_limit_per_10min' (2)
-- CREATE TRIGGER orders_rate_limit BEFORE INSERT ON public.orders -> raises TOO_MANY_ORDERS (admins exempt)
-- CREATE TRIGGER orders_warn_previous_fake AFTER INSERT ON public.orders -> Telegram warning if phone has a 'fake' order
-- CREATE TRIGGER order_items_capi AFTER INSERT ON public.order_items
--   REFERENCING NEW TABLE AS new_items FOR EACH STATEMENT EXECUTE FUNCTION public.trg_order_items_capi();
