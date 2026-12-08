# Technology Stack: Choshmazone

This document outlines the core technologies and tools used in the Choshmazone e-commerce project.

## Project Overview Summary
Choshmazone is a modern e-commerce platform built with a robust and scalable technology stack:
*   **Frontend**: React 19, Vite, and Tailwind CSS v4.
*   **Backend**: Supabase (PostgreSQL, Auth, Storage, and RLS).
*   **Integrations**: Google Sheets for order tracking and bKash/COD for payments.
*   **Architecture**: Role-based access and Tailwind-powered responsive design.

---

## 1. Frontend
*   **Framework**: [React 19](https://react.dev/) - A JavaScript library for building user interfaces.
*   **Build Tool**: [Vite](https://vitejs.dev/) - A fast development environment and bundler.
*   **Routing**: [React Router 7](https://reactrouter.com/) - For client-side navigation and protected admin/user routes.
*   **State Management**: **React Context API** - Used for managing the Shopping Cart and Authentication state.
*   **Styling**: **Tailwind CSS v4** - A utility-first CSS framework for rapid UI development and high-performance designs.
*   **Icons**: [Lucide React](https://lucide.dev/) - A library of beautiful, consistent icons.

## 2. Backend & Database (Supabase)
The project utilizes [Supabase](https://supabase.com/) as a Comprehensive Backend-as-a-Service (BaaS).
*   **Database**: **PostgreSQL** - Relational database for storing Products, Orders, User Profiles, and Categories.
*   **Authentication**: **Supabase Auth** - Secure, production-ready authentication (Email/Password).
*   **Row Level Security (RLS)**: PostgreSQL policies ensuring that users can only access their own data and only admins can manage inventory. Visitors cannot read orders or profiles, and nobody can insert orders directly.
*   **Database Functions (RPCs)**: `SECURITY DEFINER` functions for logic the browser must not control: `place_order` (server-side pricing), Track Order OTP, Recently Purchased, reviewer names, and order alerts.
*   **pg_net**: outgoing HTTP from the database (Telegram, ntfy, Apps Script OTP email).
*   **Storage**: **Supabase Storage** - Hosting and serving product images.

## 3. External Integrations
*   **Real-Time Mobile Notifications**: **Telegram Bot API** (team group "CZ Order Zone") and **ntfy.sh** (secret topic) - instant sound alerts on new orders with full customer, item and payment breakdown. Sent by the database (trigger `order_items_alerts`); the bot token and topic are stored in `private_config`, not in the website code.
*   **Order Management & Backup**: **Google Sheets API** - Orders are automatically synced to a Google Sheet via a custom **Google Apps Script** for business tracking.
*   **Payments**: 
    *   **bKash**: Digital payment integration for mobile banking.
    *   **Cash on Delivery (COD)**: Support for offline payments.
*   **Transactional Email**: Google Apps Script acting as a lightweight mail gateway for OTP verification and automated order confirmations.
*   **Analytics**: **Facebook Pixel / Meta Pixel** with standard event tracking (PageView, ViewContent, AddToCart, InitiateCheckout, Purchase), plus **Meta Conversions API**: server-side Purchase sent by the database (pg_net), deduplicated by order ID.
*   **WordPress & WooCommerce Integration**: Standardized CSV export engine adhering to native WooCommerce product importer specifications for bulk catalog migration and automated media library downloading.

## 4. Key Architectural Features
*   **Role-Based Access Control (RBAC)**: Distinct permissions for 'Admin' and 'Customer' users.
*   **Responsive Design**: Mobile-first approach ensuring compatibility across all device sizes.
*   **SEO Optimized**: Semantic HTML structure and meta-tag management.
## 5. Mobile Design System
The application utilizes a **Mobile-First Responsive Strategy**:
- **Dynamic Drawers**: Custom-built side-drawer navigation for both public and admin interfaces.
- **Responsive Flex/Grid**: Intelligent layout stacking (e.g., PD gallery and Checkout flows).
- **Narrow-Device Optimization**: Explicit `flex-shrink` and `min-width` management for high-density, narrow mobile displays (e.g., OnePlus, iPhone Pro models).
- **Touch-First Elements**: Optimized tap targets (min 40x40px).
- **Premium Filter System**: Modern "Premium Tag" filtering with pulsing active indicators and dynamic chips for a fluid mobile-first and desktop exploration experience.
- **Glassmorphism Navigation**: Semi-transparent navbar (50% opacity) with backdrop blur for a modern, layered visual effect.
- **Enhanced Product Details**: Premium PDP featuring breadcrumbs, quantity selectors, star ratings, collapsible information sections, trust badges, and interactive image galleries with zoom indicators.
- **Premium CTAs**: Redesigned action buttons with icons, shadow effects, and smooth hover transitions for improved conversion rates.
- **Smart Delivery System & Nationwide Coverage**: Complete geographic geocoding database (`src/data/bangladeshLocations.js`) covering all 64 districts + Dhaka Sub-Urban and 500+ thanas/upazilas matching Steadfast Courier parcel delivery standards. Includes dual-spelling aliases (`Chattogram` ↔ `Chittagong`, etc.), dependent location dropdowns (District → Thana), an `Other / অন্যান্য` fallback option, and tiered delivery charges (৳70 inside Dhaka, ৳100 Dhaka Sub-Urban: Gazipur, Narayanganj, Savar, Keraniganj, ৳120 outside Dhaka, or ৳0 Free Delivery on 3+ items).
- **Quick Checkout Modal Architecture**: High-converting, mobile-first checkout modal (`CheckoutModal.jsx`) triggered on 'Buy Now' buttons across all storefront pages (PDP, ProductCard, ProductShowcaseCard, CartDrawer), featuring an optional email field, in-modal quantity steppers with clean icon-only delete buttons `[ 🗑️ ]`, automated 3-product Free Delivery engine, and real-time stock verification.
- **Progressive Web App (PWA) & Resilient Service Worker**: Full manifest support (`manifest.json`) and hardened service worker (`public/sw.js`, version `choshmazone-v2`) with safe error handling on fetch events, non-GET bypassing, dev-server filtering, and environment-aware registration (production-only with automatic dev unregistration and cache purging).
- **Client-Side Caching**: Custom `cacheManager` utilizing LocalStorage with TTL for optimized API performance.
- **Advanced UX System**: Global toast notification system and real-time product search with debounced filtering.
- **Elite Performance & Analytics**: 
    - **Recharts Integration**: Professional-grade data visualization for sales and order trends in the admin panel.
    - **Order Timeline**: Created visual progress tracker and order details page (`OrderDetails.jsx`).
    - **Fulfillment Tracking**: Dynamic visual timeline for customer order status (Placed → Processing → Shipped → Delivered).
    - **Media Manager**: High-performance local preview system using browser Blob URLs to provide zero-latency visual feedback for admin uploads.
    - **Resilience**: Comprehensive Error Boundaries and Auth timeout protection to prevent blank screens.
- **Session Intelligence**: Dedicated "Session Active" choice screen for authenticated users to navigate efficiently between Shop, Profile, and Admin zones.
- **Dynamic Graphics**: Recharts-based sales analytics with specialized mount-tracking to eliminate hydration warnings and ensure stable, fluid rendering across different screen sizes.
- **Secure Order Tracking**: Phone lookup plus a 6-digit email OTP generated, hashed and verified in the database (`request_tracking_otp` / `verify_tracking_otp`); orders are only returned after a correct code.
- **Email Gateway**: Leverages **Google Apps Script** as a cost-free transactional email service for OTP codes and order confirmations.
- **Navigation UX**: Integrated `ScrollToTop` logic to maintain consistent viewport positioning on route changes.
- **Advanced Social Proof**: Premium dark-mode review system with glassmorphic aesthetics, user-initial avatars, and verified purchase indicators.
- **Fixed Mobile Experience**: Enhanced product cards on small screens with frozen images and permanently visible, high-accessibility "Add to Bag" and "Buy Now" buttons.
- **Elite Performance**: 
    - **Route-Based Splitting**: Uses `React.lazy` and `Suspense` for on-demand chunk loading, reducing initial payload.
    - **Build Optimization**: `manualChunks` function in Vite: `vendor` (React, router) and `supabase` chunks cached across deploys; product page and Quick Checkout popup loaded on demand with idle prefetch.
    - **WebP Assets**: bundled banners and category fallback images are WebP.
    - **Minification**: Integrated Terser for aggressive code reduction.
    - **LCP Tuning**: Optimized critical path images with `fetchpriority="high"` and eager loading.
    - **Lazy Rendering**: Asynchronous decoding and lazy loading for off-screen product assets.
- **Rich Text Management**:
    - **React Quill New**: Integrated `react-quill-new` for full HTML product descriptions, ensuring compatibility with React 19's `findDOMNode` deprecation.
- **Advanced Inventory Management**:
    - **Product Duplication System**: Instant one-click cloning from the admin inventory list with auto `(Copy)` naming, ID sanitization, variant ID regeneration, and asset reuse.
    - **Unified Media Gallery**: Drag-and-drop image reordering system in Admin with automatic primary image selection.
    - **Shopify-Style Variant Table**: Combined option display (Color / Size) for a professional inventory management experience.
    - **WooCommerce Bulk Product Exporter**: Integrated export suite (`src/lib/woocommerceExporter.js`, `ExportWooCommerceModal.jsx`, `export_woocommerce.js`) generating RFC 4180 / UTF-8 BOM CSV files. Maps Variable/Variation structures or Standalone Simple products, packs rich technical specifications into HTML descriptions, and consolidates public Supabase image URLs for automated downloading by WordPress.
- **Dynamic CMS & Site Settings Engine**:
    - **Global Site Settings (`site_settings`)**: PostgreSQL key-value persistence layer for promotional banners, brand visual assets, optical lens packages, and storefront text.
    - **Homepage Hero Banner Customizer**: Complete customizer for background imagery, badge text, split title with gold accent highlight, multiline description, and live real-time sticky preview.
    - **Button Design Dropdown Selector Engine**: Selectable styling tokens for CTA buttons (Colors: Dark Luxury, Gold Accent, Crisp White, Outlines, Glassmorphic blur, Gold Gradient; Shapes: Square, Soft Square, Rounded, Pill; Sizes: Medium, Large, Extra Large; Icons: Arrow, Sparkle, Shopping Bag).
    - **Live Content Preview**: Admin module with real-time homepage banner preview as admins edit copy and upload photography.
    - **Category & Collection Architecture**: Dynamic database-driven category collections with active/deactivation state toggles (`is_active`), instant featured toggling, live status filtering, and dual-level Collections page layout (All Collections + Featured Highlights).
    - **Collections Hero Customizer**: Real-time admin customizer for background images, badge, title, and description for the Collections page header.
- **Optical Prescription & Customization Suite**:
    - **Interactive Lens Customizer**: Modal (`LensCustomizerModal.jsx`) allowing buyers to select optical lens packages (Single Vision, Anti-Reflective, Blue Cut, Photochromic, Progressive).
    - **Multi-Method Prescription Submission**: Supports instant prescription slip upload, manual SPH/CYL/AXIS/PD entry, or "Send via WhatsApp Later" ordering flow.
    - **Admin Lens Package Management (`/admin/lenses`)**: Complete CRUD, pricing, feature list, active toggle, and reordering interface synced to Supabase `site_settings`.
    - **Dynamic Price Matrix**: Automatic composite calculation of Frame price + Lens package price in real time across PDP, Cart, Checkout, and Order Confirmation.
- **Checkout & Purchasing UX**:
    - **Item-Level Order Cancellation**: Individual item removal direct from the Checkout summary sidebar without navigating back to the cart.
    - **Dynamic Checkout Form Engine**: Admin customizer at `/admin/settings` controlling Required/Optional status and Shown/Hidden visibility for each checkout field (`name`, `phone`, `email`, `address`, `district`, `thana`, `city`, `zip`, `notes`).
    - **11-Digit Phone Validation Subsystem**: Strict Bangladesh mobile number normalization and regex verification (`^01[3-9]\d{8}$`) with real-time character count badge (`X/11 digits ✓`).
    - **Admin Orders Interactive UX**: Clickable table rows and explicit `👁 Details` action button in `/admin/orders` for immediate order inspection.
    - **Interactive Image Navigation**: Full-scale product presentation with floating prev/next navigation arrows and high-res thumbnail selection.
- **Web Log & Conversion Funnel Analytics Engine**:
    - **Real-Time Client Tracker (`src/lib/tracker.js`)**: Non-blocking visitor session management (`visitor_id` in localStorage, `session_id` in sessionStorage), device/browser detection, and milestone updating (`has_viewed_product`, `has_added_to_cart`, `has_initiated_checkout`, `has_purchased`).
    - **Automated Event Hooks**: Route-level tracking on Page Views (`PageMonitor.jsx`), Product Views (`ProductDetails.jsx`), Cart Changes (`CartContext.jsx`), and Checkout/Purchase conversions (`Checkout.jsx`).
    - **Admin Analytics Dashboard (`/admin/web-logs`)**: 6 KPI cards, interactive step-by-step conversion funnel with drop-off analytics, Recharts Area Charts for traffic and sales trends, hardware breakdown (Mobile vs Desktop vs Tablet), high-demand cart items, and a searchable live activity log with JSON metadata inspection.
- **Public Phone-Based Order Tracking & Verification**:
    - **Tracking without login (`/track-order`)**: Phone-number lookup protected by a real server-side email OTP (10-minute expiry, 5 attempts, 60-second resend). Replaced the earlier mock OTP, which exposed all orders to the browser.
    - **Visual Order Timeline**: Milestone stepper highlighting active order stage (Placed → Processing → Shipped → Delivered).
- **Search Engine Branding & Metadata**:
    - **Google Search Favicons**: Configured dedicated high-resolution favicon links and manifest icons for optimal search engine display and home screen shortcuts.
- **Data Visualization & Chart Resilience**:
    - **Recharts Container Hardening**: Client-side hydration tracking (`isMounted`), flex/grid `min-w-0` layout safeguards, and `<ResponsiveContainer>` debouncing preventing `-1` dimension calculation warnings.
- **Recently Purchased Social Proof Engine**:
    - **Privacy-Guaranteed Showcase (`RecentlyPurchased.jsx`)**: Displays recently bought eyewear on the homepage mirroring the New Arrivals 4-column layout and gold accent bar styling (`bg-secondary`), using `ProductCard`.
    - **Secure Data Pipeline (`orderParams.fetchRecentPurchased`)**: Queries only product line items from `order_items`, strictly excluding all customer personal details (names, phone numbers, addresses, emails, user IDs).
    - **De-Duplication & Cache Management**: Automatic distinct product filtering and 3-minute local caching with instant cache invalidation upon new order placement.
- **Visitor Geo-Location & Map Analytics**:
    - **Geographic Data Layer**: Session-level capture of `ip_address`, `city`, `region`, `country`, and `isp` in `visitor_sessions` with city indexing.
    - **Interactive Map Intelligence (`VisitorGeoMap.jsx`)**: Regional map view in `/admin/web-logs` visualizing visitor geography across Bangladesh and global regions.
- **Client-Side Image Compression & Free Plan Storage Egress Optimization**:
    - **Browser-Native WebP Compression (`src/lib/imageCompressor.js`)**: Zero-dependency image compressor using HTML5 canvas and WebP encoder.
    - **Sub-100KB Target Budget**: Iterative quality reduction algorithm ensuring uploaded images stay under ~100 KB with 1200px max dimensions (1920px for wide banners) while preserving aspect ratio and PNG alpha transparency.
    - **Unified Upload Interceptors**: Auto-compresses images across `productParams.uploadImage`, `settingsParams.uploadAsset`, `ProductForm.jsx`, `MediaManager.jsx`, `Categories.jsx`, and `Checkout.jsx` (prescription uploads).
    - **Long-Lived Edge & Browser Caching**: Standardized `cacheControl: '31536000, public'` (1 year) headers across all Supabase Storage uploads, reducing Supabase Cached Egress by 95-98% and fitting easily within the 5 GB/month free tier.
- **Real-Time Order Sound & Web Audio Engine**:
    - **Cash Register Chime (`src/lib/orderSoundNotifier.js`)**: Web Audio API tone synthesis and audio playback (`/sounds/cha-ching.mp3`) producing an authentic "Cha-Ching!" sound whenever an order is submitted.
    - **Browser Autoplay Bypass (`unlockAudio`)**: AudioContext unlock event listeners on initial user click to guarantee audible alerts without browser autoplay blocks.
    - **Mobile Hardware Vibration (`vibratePhone`)**: Triggers multi-burst vibration on supported smartphones (`navigator.vibrate([200, 100, 200, 100, 400])`).
    - **Live Floating Order Banner (`AdminLayout.jsx`)**: Supabase Realtime channel subscription with animated banner, customer name, total amount, and volume mute toggle.
- **ntfy.sh Mobile Push Notification Protocol**:
    - **Zero-Cost Instant Push Service**: Real-time notifications via the free open-source ntfy app on Android & iOS (on OnePlus/Android, enable "instant delivery" and unrestricted battery use for ntfy). Sent by the database (`notify_new_order_ntfy`) to a secret random topic in `private_config`.
    - **Interactive Action Buttons**: `View Order`, `Call (last 5 digits)` and `WhatsApp` buttons in the notification.
    - **Admin Setup Popup (`src/lib/ntfyNotifier.js`)**: "Phone Alerts" in Admin Orders loads the topic via `admin_ntfy_topic` (admins only) and sends a test via `admin_ntfy_test`.
- **Telegram Bot API with Interactive Inline Keyboards**:
    - **Server-Side Order Dispatch (`notify_new_order_telegram`)**: HTML order summary (customer, items with 👓 lens/prescription line, delivery charge, total, bKash details) sent by the database to the team group "CZ Order Zone".
    - **Inline Keyboard Markup (`inline_keyboard`)**: `View in Admin` and `WhatsApp Customer` buttons.
    - **Admin Test (`src/lib/telegramNotifier.js`)**: calls `admin_telegram_test`, then reads Telegram's reply via `admin_http_result`.
- **Dynamic Contact Page CMS & Media Manager Suite**:
    - **Database-Driven Contact Us (`src/pages/Contact.jsx`)**: Synchronously cached and dynamically fetched heading, subtitle, showroom title & multi-line address, email support, and hotline number from Supabase `site_settings`.
    - **Admin Live Preview Customizer (`src/pages/admin/MediaManager.jsx`)**: Section 6 in Media & Content Manager providing a live side-by-side preview panel that updates in real-time as the administrator types.
    - **Quick Jump Pill Navigation**: Anchor bar in Media Manager enabling rapid navigation to Hero Banner, Promo Banner, Collections Header, Logos, Categories, and Contact Info.
- **Facebook Catalog Feed XML Engine**:
    - **Compliant RSS/Atom Generator (`api/catalog.js`)**: Serverless function serving Meta Commerce Manager with XML-safe character entity sanitization and RFC-compliant URL escaping.
- **ChoshmaZone Spotlight Video & Image Storytelling Engine**:
    - **Media Spotlight Manager (`src/pages/admin/SpotlightManager.jsx`)**: Administrative management suite at `/admin/spotlight` for uploading/embedding MP4/WebM videos, photography, catalog product tagging, and priority ranking.
    - **Interactive Homepage Showcase (`src/components/ChoshmaZoneSpotlight.jsx`)**: Responsive video playback modals with auto-play, sound control, and direct product link pills.
    - **Settings Persistence**: Integrated with Supabase `site_settings` under key `spotlight_settings` with client-side TTL caching.
- **Recently Viewed Eyewear Real-Time Sync**:
    - **Client-Side Persistence & Live Hydration (`src/components/RecentlyViewed.jsx`)**: Persistent tracking of browsed items synchronized with Supabase via `products.js` (`fetchRecentlyViewed`) for up-to-date pricing, active statuses, and stock indicators.
- **Multi-Tiered Checkout Stock Validation**:
    - **Inventory Protection Engine (`src/pages/Checkout.jsx`)**: Multi-tiered stock verification (Variant ID $\rightarrow$ Variant Color/Size $\rightarrow$ Base Product fallback) preventing false out-of-stock modal popups while blocking genuinely depleted inventory with informative badges.
- **Fault-Tolerant Order Item Persistence & Automated Rollback**:
    - **Safe Dynamic Variant Decoupling (`src/lib/api/orders.js`)**: Dynamic product variants from `products.variants` (JSONB) are safely mapped into `order_items.variant_info` (JSONB) while setting legacy relational `variant_id` to `null`. This permanently eliminates PostgreSQL 22P02 / 23503 foreign key constraint crashes while preserving `selected_color`, `selected_size`, and `style`.
    - **Atomic Order Placement (`place_order` RPC)**: The order and all its items are saved in one database transaction, so an error leaves nothing behind. (Replaced the earlier browser-side rollback that deleted the parent order.) Prices, lens packages, delivery fee and total are recalculated in the database; a mismatch returns `price_changed` with the current prices instead of saving.
    - **Admin Empty State Polish (`src/pages/admin/Orders.jsx`)**: Distinct line item counter with amber warning highlight on 0 items and dedicated explanatory empty-state card in order details modals for interrupted checkouts.
- **Meta Pixel Advanced Matching & Conversion Tracking Engine**:
    - **Dedicated Meta Tracking Library (`src/lib/metaPixel.js`)**: Engineered specifically for Meta Pixel ID `28809507428687294`.
    - **Persistent External ID**: Automatically supplies the persistent client `visitor_id` (from `src/lib/tracker.js`) or authenticated `user_id` as Meta `external_id`, maintaining consistent user identity across browser sessions.
    - **Bangladeshi Phone Normalization (`formatMetaPhone`)**: Sanitizes and converts customer phone numbers to standard E.164 without leading `+` (`8801XXXXXXXXX`).
    - **Advanced Matching Parameters**: Pre-populates customer identity attributes (`ph`, `em`, `fn`, `ln`, `ct`, and `country: 'bd'`) into Meta Pixel on checkout submission and order completion.
    - **Event Deduplication (`eventID`)**: Emits unique `eventID` (`order.id` or `orderDisplayId`) on `Purchase` events to enable seamless client-side/server-side deduplication with Meta Conversions API (CAPI), maximizing Event Match Quality (EMQ) and ROAS.
    - **Conversions API (live)**: database trigger sends a server-side `Purchase` with hashed customer data, IP, user agent, `fbp`/`fbc` and the same order-ID `event_id` (`meta_capi_server_events.sql`).
- **Product Showcase Sections & Curated Collection Grids Engine**:
    - **Storefront Component Architecture (`ProductShowcaseCard.jsx`, `ProductShowcaseSection.jsx`, `ProductShowcaseList.jsx`)**: Modular, high-impact product showcase grid displaying curated eyewear collections on the homepage.
    - **High-Converting Visual Aesthetics**: 1:1 square photography with smooth zoom on hover, floating top-right "Sale" pill badge, dual-pricing typography (`Tk 1,190.00` & strikethrough `Tk 1,750.00`), title visibility toggle, and desktop hover action overlay (Add to Cart, Buy Now, View Details).
    - **Multiple Sections Scalability**: Full support for unlimited independent showcase sections (e.g. "Best Rimless Collections", "Best Frame Collections", "Trending Retro Lenses"), each with custom column configurations (2, 3, 4, 5 columns), order ranking, and visibility toggles.
    - **Admin Control Suite (`ShowcaseManager.jsx` at `/admin/showcases`)**: Complete admin dashboard featuring a multi-product Inventory Picker Modal with live search and category filtering, custom item creation, asset upload integration (`settingsParams.uploadAsset`), inline item reordering and deletion, live storefront preview tab, and 1-click cloud publishing to Supabase `site_settings` under key `product_showcase_sections`.








