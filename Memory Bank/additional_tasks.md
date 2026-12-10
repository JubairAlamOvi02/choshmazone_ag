
# Additional Tasks

## Completed
- [x] Update currency to Taka (৳) in all relevant files:
    - `src/components/ProductCard.jsx`
    - `src/components/Cart/CartItem.jsx`
    - `src/pages/ProductDetails.jsx`
    - `src/pages/Checkout.jsx`
    - `src/components/Shop/FilterSidebar.jsx`
- [x] Create Google Apps Script reference for splitting Timestamp into Date and Time columns (`GoogleAppsScript_Reference.js`)
    - Updated frontend to send local `orderDate` and `orderTime`.
    - Updated script reference to use client-provided timestamp.
- [x] Add Order ID and organize columns per user request.
    - Updated script reference to match exact header: `Date`, `Time`, `Timestamp`, `Order ID`, `Customer Name`, `Email`, `Phone`, `Address`, `City`, `Zip`, `Payment Method`, `Payment Details`, `Bkash Number`, `Transaction ID`, `Order Items`, `Total Amount`.
    - Implemented logic to split bKash details into separate columns.
- [x] Social Media Branding & Links Update:
    - Removed Twitter logo and links.
    - Integrated TikTok branding with the profile link: `https://www.tiktok.com/@choshma.zone?_t=ZS-93COQHamGZd`.
    - Updated Instagram and Facebook links to official profile URLs.
- [x] Secure Order Tracking & Identity Verification:
    - Implemented `TrackOrder.jsx` with phone lookup.
    - Added OTP verification sent to associated order email.
    - Integrated with Google Apps Script for automated transactional emails (OTP & Confirmation).
- [x] UX & Navigation Improvements:
    - Implemented `ScrollToTop` component to fix mid-page route loading.
    - Centralized external service URLs (Google Script) in `.env` variables.
- [x] Shopping Cart Flexibility:
    - Added quantity adjustment controls directly within the `Checkout.jsx` summary view.
    - Synchronized cart context with checkout-level quantity changes.
- [x] Admin Productivity Features:
    - Enabled bulk order management via checkboxes and an action-oriented toolbar in the Admin panel.
- [x] Real-Time Phone Order Notifications (Telegram Bot):
    - Created `src/lib/telegramNotifier.js` utility for sending instant order notifications via Telegram Bot.
    - Integrated automatic dispatch in `src/pages/Checkout.jsx` on order placement.
    - Added interactive "Test Phone Alert" button in `src/pages/admin/Orders.jsx`.
    - Configured `VITE_TELEGRAM_BOT_TOKEN` and `VITE_TELEGRAM_CHAT_ID` in `.env`.
    - Verified live bot connectivity and message delivery.
- [x] Homepage Promotional Banner Full Customization:
    - Added background image support with cinematic default (`promo_banner.jpg`) and high-contrast dark luxury gradient overlay.
    - Made all text (Badge, Heading/Title, Description, Button Label, Destination URL) fully editable from the Admin Panel.
    - Added real-time Live Homepage Preview in the Admin Media & Content Manager.
- [x] Dynamic Featured Collections & Dual-Level Collections Page:
    - Removed hardcoded 3-category limit; all 5 existing categories (`Eye Glasses`, `Kids`, `Men`, `Unisex`, `Women`) and any future categories are dynamically loaded.
    - Added image upload and "Featured" status toggle directly inside Admin Categories and Media Manager.
    - Re-architected `/collections` page: upper section presents "All Collections" and lower section presents "Featured Collections".
- [x] Collections Page Hero Banner Customization:
    - Transformed the Collections page header into a visual hero banner with background image support.
    - Made background image, badge tagline, title, and description fully customizable from the Admin Media & Content Manager.
    - Added a real-time live preview module in `MediaManager.jsx` for instant visual validation before publishing.
- [x] Prescription Lens Selection & Upload Flow:
    - Created `LensCustomizerModal.jsx` for selecting optical lens packages with dynamic pricing.
    - Implemented 3 prescription submission flows: File Upload (with slip preview), Manual OD/OS power inputs (SPH, CYL, AXIS, PD), and WhatsApp ordering.
    - Stored prescription specifications and lens package names directly inside Supabase order line items and database records.
- [x] Admin Optical Lens Packages Management:
    - Built complete CRUD module at `/admin/lenses` (`LensPackages.jsx`) for managing optical packages, prices, features, and prescription flags.
    - Synced real-time updates with Supabase `site_settings` table (key: `lens_packages_settings`).
    - Added "Lens Packages" navigation item with `Glasses` icon in `AdminLayout.jsx`.
- [x] Checkout Order Summary Item Removal:
    - Added item-level `X` cancel/remove buttons on each line item card in the `/checkout` Order Summary sidebar.
    - Automatically updates cart totals, delivery charges, and total amount without navigating away.
- [x] Product Details Page Layout & Image Gallery Refinements:
    - Restored natural e-commerce layout flow with description and specifications under Title & Price with full overflow containment (`break-words`, `quill-content`).
    - Designed compact, self-contained Lens Selector pill badge (`self-start`) with an integrated action button.
    - Restored large square aspect ratio for primary product image and increased thumbnail sizes.
    - Added floating previous and next navigation arrows (`ChevronLeft` / `ChevronRight`) on the main product image for multi-image browsing.
- [x] Strict Default Lens State Enforcement:
    - Guaranteed that products open with `Frame Only / Demo Lens` (৳0) by default without auto-selecting paid optical tiers.
    - Added clean reset on product navigation.
- [x] Product Details Typography & Bullet Point Sanitization:
    - Fixed mid-word hyphenation splitting by enforcing `word-break: normal;` and `hyphens: none;` on description content.
    - Sanitized empty list items to prevent orphan bullet dots (`•`) from appearing in specifications.
- [x] React Context Render-Phase State Update Resolution:
    - Fixed `Cannot update a component (ToastProvider) while rendering a different component (CartProvider)` by decoupling toast side-effects from the `setCartItems` state updater callback in `CartContext.jsx`.
- [x] Dynamic Checkout Field Customization & Admin Management:
    - Built dedicated Admin Checkout Form Settings page at `/admin/settings` (`src/pages/admin/CheckoutSettings.jsx`).
    - Added granular switches for toggling **Required** (Mandatory vs Optional) and **Visibility** (Shown vs Hidden) for all checkout fields (`name`, `phone`, `email`, `address`, `district`, `thana`, `city`, `zip`, `notes`).
    - Enabled custom field labels and placeholders editable directly from admin panel and saved to Supabase `site_settings`.
    - Integrated dynamic field rendering in `src/pages/Checkout.jsx` with subtle `(Optional)` tags on non-mandatory fields.
- [x] Strict 11-Digit Bangladesh Phone Number Validation:
    - Implemented normalization and 11-digit mobile validation (`013`–`019`) in `src/pages/Checkout.jsx`.
    - Added real-time live digit counter badge (`X/11 digits ✓`) and instant visual error messaging.
    - Protected checkout submission from malformed or incomplete phone numbers.
- [x] Admin Order Details Accessibility & UX Overhaul:
    - Made entire table rows in `src/pages/admin/Orders.jsx` clickable to open the Order Details modal directly without hunting for buttons.
    - Replaced the ambiguous 3-dot dropdown menu with a prominent, styled `👁 Details` action button.
    - Added interactive hover highlights, pointer cursors, and protected control cells (checkbox, status dropdown, delete button).
- [x] Track Order Default +880 Prefix & Multi-Format Search:
    - Integrated a default `🇧🇩 +880` country code badge into the phone input on `src/pages/TrackOrder.jsx`.
    - Automatically cleans pasted numbers (`+880...`, `880...`, or `01...`) to fit the 10-digit mobile field (`17XXXXXXXX`).
    - Added multi-format lookup in Supabase so orders stored as `017...`, `+88017...`, or `88017...` are all retrieved reliably.
- [x] Category Activation & Deactivation System:
    - Enabled temporary category deactivation in `src/pages/admin/Categories.jsx` so unneeded categories can be hidden without deleting.
    - Added one-click `Active` / `Deactivated` toggle button with instant toast confirmation.
    - Added visual status badges (`● Active` vs `Inactive`), tab filters (`All`, `Active`, `Inactive`), and header statistics.
    - Added "Active Status" checkbox in the "Add New Category" form.
    - Filtered out inactive categories in `FeaturedCollections.jsx`, `Collections.jsx`, and `FilterSidebar.jsx`.
    - Added `(Inactive)` label in admin `ProductForm.jsx` category selector.
    - Provided SQL migration script `add_is_active_to_categories.sql`.
- [x] Web Log & Conversion Funnel Analytics Suite:
    - Created database tables (`visitor_sessions`, `web_events`) with high-performance indexes and RLS policies in `create_web_logs_schema.sql`.
    - Built client-side non-blocking tracker library in `src/lib/tracker.js` managing persistent `visitor_id`, `session_id`, device/browser detection, and async dispatching.
    - Automated event tracking across the entire customer journey: `page_view` (`PageMonitor.jsx`), `view_product` (`ProductDetails.jsx`), `add_to_cart` / `remove_from_cart` (`CartContext.jsx`), and `initiate_checkout` / `purchase` (`Checkout.jsx`).
    - Built comprehensive Admin Web Logs & Funnel Analytics Dashboard (`src/pages/admin/WebLogs.jsx`) featuring 6 KPI scorecards, interactive conversion funnel with drop-off analytics, Recharts area trend charts, hardware breakdown, high-demand cart items, and a searchable live activity log with JSON metadata inspection.
    - Added "Web Logs & Funnel" navigation link in `AdminLayout.jsx` and registered `/admin/web-logs` route in `App.jsx`.

**Status**: All additional tasks requested by the user involving Currency, Google Sheets customizations, Social Media branding, Telegram Order Alerts, Homepage Promotional Banners, Category/Collections management, Category Activation/Deactivation, Collections Hero Header customization, Homepage Hero Banner customization with button design dropdowns, Prescription Lens Selection & Upload Flow, Admin Lens Management, Checkout Item Removal, PDP Image Navigation, Default Lens State, PDP Typography Sanitization, Context State Warnings, Dynamic Checkout Field Customization, 11-Digit Phone Validation, Admin Orders Details UX, Track Order +880 Default Prefix, and Web Log & Conversion Funnel Analytics Suite have been implemented and verified.


## Next High-Priority Tasks: Admin & Backend
- [x] **Architecture Design**: Create `system_architecture.md` detailing Schema and Auth flow. (Completed)
- [x] **Supabase SDK**: Install `@supabase/supabase-js` and configure environment variables.
- [x] **Database Setup**: Run `supabase_schema.sql` in Supabase SQL Editor.
- [x] **Auth Context**: Create a React Context to manage User Session and Role state.
- [x] **Admin Pages**:
    - [x] Create `AdminLayout.jsx`
    - [x] Create `AdminDashboard.jsx`
    - [x] Create `AdminProducts.jsx` (List View)
    - [x] Create `AdminProductForm.jsx` (Add/Edit View)
- [x] **Product Migration**: Transferred from local JSON data to Supabase Database.
    - [x] Created API helpers (`src/lib/api/products.js`)
    - [x] Connected Admin Products List to Supabase
    - [x] Connected Admin Product Form (Add/Edit) to Supabase
    - [x] Connected Public Shop and Home pages to Supabase

## Phase 7: Customer Portal (Next)
- [x] **Authentication Pages**:
    - [x] Login Page (`src/pages/Login.jsx`)
    - [x] Register Page (`src/pages/Register.jsx`)
- [x] **Navbar Integration**: Show Login/User Menu in Navbar.
- [x] **Profile & Orders**:
    - [x] Create `UserProfile.jsx`
    - [x] Create `UserOrders.jsx`
- [x] **Order Synchronization**:
    - [x] Save Checkout orders to Supabase (`orders` & `order_items`)
    - [x] Implement live Admin Orders dashboard
    - [x] Add dynamic stats to Admin Dashboard (Sales, Counts)
- [x] **Frontend Polish**:
    - [x] Create About, Contact, and Collections pages.
    - [x] Implement automatic cart cleanup for deleted products.
    - [x] Fix PDP and Shop page database synchronization.
    - [x] Fix logout redirection to home page.
- [x] **Admin Customers Management**:
    - [x] Create Admin Customers page to list registered users.
    - [x] Add "Total Customers" count to Admin Dashboard stats.
    - [x] Enable the Customers route in Admin Layout and App routes.
- [x] **Advanced Product Features**:
    - [x] Multi-image upload support in Admin Panel.
    - [x] Interactive Image Gallery on Product Details Page.
    - [x] Dynamic secondary image hover effect on Product Cards.
    - [x] Safe product deletion with association checks.
    - [x] Product soft-delete/deactivation toggle (Active vs Inactive).
- [x] **Storefront UX & Performance**:
    - [x] Automatic filtering of inactive products on Shop and Home.
    - [x] Performance bottleneck fix for blocking UI (INP issue) via memoization and transitions.
    - [x] Unique filename generation for Supabase Storage to prevent 409 Conflict errors.
- [x] **Administrative Enhancements**:
    - [x] Admin Order Deletion capability with cascading cleanup.
    - [x] Improved error handling for database integrity constraints.
- [x] **Comprehensive Mobile Responsiveness**: 
    - [x] Full-screen side drawers for Navbar and Admin Sidebar.
    - [x] Collapsible filter system on Shop page.
    - [x] Responsive layout stacking for PDP and Checkout Summary.
    - [x] Table horizontal scroll support for Admin Dashboard.
- [x] **Narrow-Device UX Optimization**: 
    - [x] Fixed User icon visibility bug on narrow screens (flex-shrink fix).
    - [x] Increased tap target sizes for better mobile navigation.
- [x] **Tailwind CSS v4 Migration**:
    - [x] Migrated all pages and components to Tailwind CSS v4 utility classes.
    - [x] Deleted 20+ custom `.css` files across the project.
    - [x] Optimized Admin Dashboard with a premium "Glassmorphism" and high-contrast aesthetic.
    - [x] Fixed missing icons in Dashboard by refactoring to explicit iconography classes.
    - [x] Streamlined `index.css` to only use modern Tailwind `@theme` definitions.
- [x] **Shop Experience Modernization**:
    - [x] Redesigned Category and Frame Style filters into a "Premium Tag" system with active pulsing indicators.
    - [x] Implemented dynamic active filter chips for improved state visibility.
    - [x] Added dynamic page titles based on selected categories for better SEO and UX context.
- [x] **Product Details Page Premium Redesign**:
    - [x] Added breadcrumb navigation for improved site hierarchy and SEO.
    - [x] Implemented quantity selector with +/- increment controls.
    - [x] Integrated star rating display (4.8/5.0) for social proof.
    - [x] Created collapsible accordion sections for Product Highlights, Specifications, and Shipping.
    - [x] Added trust badges (Free Shipping, UV400 Protection, 7-Day Returns).
    - [x] Enhanced image gallery with zoom indicator on hover and smooth thumbnail transitions.
    - [x] Redesigned "Add to Shopping Bag" button with shopping bag icon, shadow effects, and smooth hover animations.
- [x] **Cart Functionality Enhancement**:
    - [x] Fixed addToCart function to properly handle quantity selection from product details page.
    - [x] Cart now correctly adds the selected quantity instead of always defaulting to 1 item.
- [x] **Navigation UI Update**:
    - [x] Updated navbar to 50% transparency with backdrop blur for modern glassmorphism effect.
- [x] **District-Based Delivery Charge System**:
    - [x] Created comprehensive Bangladesh locations data file with 25+ districts and their thanas.
    - [x] Added District and Thana dropdown fields to checkout form with dependent logic.
    - [x] Implemented dynamic delivery charge calculation (৳60 for Dhaka, ৳120 for other districts).
    - [x] Updated order summary to display delivery charge with district name in real-time.
    - [x] Modified Supabase and Google Sheets order submissions to include district, thana, and delivery charge.
    - [x] Enhanced bKash payment instruction to show total amount including delivery charge.
- [x] **Blank Page Issue Fix**:
    - [x] Fixed AuthContext rendering nothing during auth initialization (caused blank screens).
    - [x] Added 10-second timeout protection to prevent permanent blank screens when Supabase is slow.
    - [x] Created ErrorBoundary component to catch JavaScript errors gracefully.
    - [x] Wrapped entire application in ErrorBoundary for comprehensive error handling.
- [x] **Performance Optimization Suite**:
    - [x] Implemented route-based code splitting using `React.lazy()` and `Suspense`.
    - [x] Optimized Vite configuration with `manualChunks` for vendor libraries.
    - [x] Enabled Terser minification for optimized production builds.
    - [x] Improved LCP (Largest Contentful Paint) in `Hero.jsx` using high-priority image loading.
    - [x] Added lazy loading and async decoding to all product listing images.

## Future Enhancements (Post-Revert Restoration)
- [x] **Advanced Performance Suite**:
    - [x] Create `OptimizedImage` component with Intersection Observer and blur-up effects.
    - [x] Built data caching layer with TTL support and stale-while-revalidate pattern.
    - [x] Integrated automatic cache invalidation on product create/update/delete.
    - [x] Production build optimizations (console removal, source maps disabled).
- [x] **Product Search (Task Id: 522)**:
    - [x] Created `SearchBar.jsx` with real-time debounced search and active dropdown suggestions.
    - [x] Integrated search into Navbar UI with auto-focus and keyboard control.
    - [x] Added persistent search result handling in `Shop.jsx`.
- [x] **Toast Notifications (Task Id: 521)**:
    - [x] Created `ToastContext.jsx` with Success, Error, Info, and Warning levels.
    - [x] Integrated into `CartContext.jsx` and `AuthContext.jsx` for comprehensive coverage.
- [x] **Cinematic Hero Redesign (Task Id: 523)**:
    - [x] Redesigned the home page hero with premium lifestyle assets and glassmorphic badge.
    - [x] Implemented atmospheric animations (Slow-zoom & Staggered entry).
- [x] **PWA Support**:
    - [x] Create PWA `manifest.json`.
    - [x] Implemented `sw.js` for offline support and image caching.
- [x] **Premium UX & Analytics**:
    - [x] **Skeleton Loaders**: Implemented shimmering placeholders for Shop (`ProductCardSkeleton`) and Dashboard (`DashboardSkeleton`).
    - [x] **Sales Analytics**: Integrated Recharts in Admin Dashboard for revenue visualization.
    - [x] **Order Timeline**: Created visual progress tracker and order details page (`OrderDetails.jsx`).

**Current Status**: The application features a premium UI/UX suite including real-time search, global toast notifications, cinematic animations, and professional loading states. Core stability and performance (Route splitting, Error Boundaries) are fully implemented.

- [x] **Persistent Login Fix**:
    - [x] Implemented `SESSION_VERSION` to handle cache invalidation.
    - [x] Added nuclear logout option to clear all storage and cookies.
    - [x] Updated Login page to separate Admin (restricted) from Customer (allowed) active session screens.
- [x] **Wishlist Functionality**:
    - [x] Created `wishlist` schema in Supabase.
    - [x] Implemented global `WishlistContext`.
    - [x] Added Heart toggle button/icon to Product Cards, Product Details, and Navbar.
    - [x] Built responsive "My Wishlist" page.
- [x] **Customer Review System**:
    - [x] Created `ReviewSection` for PDP with star ratings and average scores.
    - [x] Implemented smart data merging in `reviews.js` to handle DB schema limitations without console errors.
- [x] **Custom Product Metadata**:
    - [x] Added admin fields for Highlights, Technical Specifications, and Shipping info.
    - [x] Built dynamic UI in `ProductDetails.jsx` to render this data with professional defaults.
- [x] **Review Section UI Overhaul**:
    - [x] Redesigned ratings summary with premium dark card and glassmorphism.
    - [x] Implemented dynamic user avatars and verified purchase badges.
    - [x] Refined "Join the Conversation" layout for better balance (compact, moved to bottom).
- [x] **Product Trust Badge Refinement**:
    - [x] Updated badge text to: "Nationwide Delivery", "UV400 Protected", and "Premium Hard Case".
    - [x] Swapped "Hard Case" icon for a more appropriate Package icon.
- [x] **Admin Image Upload UX**:
    - [x] Implemented immediate visual previews for Main Cover and Gallery images.
    - [x] Added "New Selection" and "New" badges for clear state feedback.
    - [x] Integrated automated memory cleanup for local object URLs.
- [x] **Admin Order Intelligence**:
    - [x] Created comprehensive Order Details modal with glassmorphism design.
    - [x] Added interactive image preview lightbox for detailed product inspection.
    - [x] Integrated customer info, granular shipping addresses, and bKash details.
- [x] **Customer Portal Stability**:
    - [x] Fixed `TypeError: Invalid option : timeStyle` crash on Order Details page.
    - [x] Resolved "N/A Products" product count bug in My Orders list.
    - [x] Optimized Auth initialization to prevent hangs on slow networks (15s timeout, non-blocking role fetching).
- [x] **Field Standardisation**:
    - [x] Unified usage of `unit_price` across all order-related pages.
    - [x] Fixed product relationship mapping in Supabase queries to ensure images and names load correctly.
- [x] **Admin Login & Dashboard Polish**:
    - [x] Implemented a "Session Active" choice screen for logged-in users.
    - [x] Added "Back to Site" navigation to Admin Login page.
    - [x] Resolved Recharts hydration warnings in the Admin Dashboard via `isMounted` checks.
- [x] **Review Section Premium Redesign**:
    - [x] Redesigned the review summary with a dark-mode card and glassmorphism.
    - [x] Added user avatars with initials and "Verified Purchase" badges.
    - [x] Repositioned and optimized the "Join the Conversation" prompt for better balance.
- [x] **Mobile Product Card Stability**:
    - [x] Disabled hover transforms and image transitions on mobile.
    - [x] Fixed the CTA buttons ("Add to Bag", "Buy Now") to be permanently visible on mobile devices.
    - [x] Optimized tap targets and text contrast for better accessibility on narrow screens.
- [x] **Sign-out Smoothness Fix**:
    - [x] Removed hard-refresh glitch in `AuthContext` by replacing `window.location.href` with React Router's `navigate`.
    - [x] Added explicit `navigate('/')` to `Navbar` logout handler for immediate feedback.
- [x] **Admin Portal Choice Restoration**:
    - [x] Restored the post-login choice screen (Dashboard vs Site) by disabling auto-redirection in `AdminLogin.jsx` and `Login.jsx`.

## Phase 21: Deployment Documentation
- [x] **Deployment Guides (Task Id: 548)**:
    - [x] Created comprehensive `deployment_guide.md` covering Vercel/Netlify for modern hosting solutions.
    - [x] Created specific `cpanel_deployment.md` for shared cPanel hosting environments.
    - [x] Documented the `.htaccess` configuration required for React Client-Side Routing on Apache servers.
    - [x] Formalized the "Hybrid Hosting" architecture (Frontend on cPanel + Backend on Supabase) in system documentation.
    - [x] Centralized all deployment resources in the `Memory Bank` directory.

## Phase 22: Advanced Inventory Management & UI Polish
- [x] **Real-Time Stock Validation (Task Id: 557)**:
    - [x] Implemented real-time Supabase stock checks at checkout form submission.
    - [x] Designed and integrated interactive "Out of Stock" modal with instant item removal options.
- [x] **Storefront Out-of-Stock UX (Task Id: 558)**:
    - [x] Added visual "Out of Stock" banners on product cards.
    - [x] Disabled "Add to Bag" and "Buy Now" buttons when stock reaches zero.
    - [x] Implemented robust quantity limits preventing users from adding more items than available in stock.
    - [x] Designed pulsing "Out of Stock" indicators on the PDP.
- [x] **Mobile Responsiveness Fixes (Task Id: 559)**:
    - [x] Refactored Product Details page for a premium mobile layout.
    - [x] Removed duplicated/squished action buttons on mobile, deferring to the sticky bottom bar correctly.
    - [x] Disabled sticky behavior for product image gallery on mobile screens for natural scrolling.
    - [x] Repositioned the mobile wishlist button cleanly beside the quantity selector.
- [x] **Admin Variants & Chart Stability (Task Id: 560)**:
    - [x] Addressed Recharts hydration and width/height issues in the Admin Dashboard.
    - [x] Resolved 400 Bad Request errors during Product saving/variant updates.

## Phase 28: Variant Analytics & Order Intelligence
- [x] **Order Variant Tracking (Task Id: 561)**:
    - [x] Documented the `style` column added to the `order_items` schema.
    - [x] Synced the checkout cart variant into the order's DB record payload for accuracy.
    - [x] Implemented dynamic UI mapping to extract and display the specific variant image (Color/Size) on both Admin and Customer Order Details views.
- [x] **Meta Pixel Data Fix (Task Id: 562)**:
    - [x] Fixed `Purchase` event tracking errors related to `currency` and `value` type mismatches.
    - [x] Cast purchase totals correctly as floats and normalized `content_ids`.
- [x] **Recharts Dashboard Optimization (Task Id: 563)**:
    - [x] Solved flex container height calculation warning `width(-1) and height(-1)` in Admin Dashboard by providing an explicit pixel height bound.

## Phase 29: Dynamic Categories & Default Variants
- [x] **Dynamic Category Management (Task Id: 564)**:
    - [x] Implemented `categories` table in Supabase.
    - [x] Created `Categories.jsx` admin page for creating, updating, and deleting categories dynamically.
    - [x] Refactored `ProductForm.jsx` and `FilterSidebar.jsx` to fetch and use dynamic categories instead of hardcoded lists.
- [x] **Default Product Variant / Color (Task Id: 565)**:
    - [x] Added `color` column to the `products` table schema for default variant mapping.
    - [x] Added a "Default Color" field to the Pricing & Inventory section of `ProductForm.jsx`.
    - [x] Updated `ProductDetails.jsx` to dynamically merge the default `product.color` with the `variants` array and correctly update the UI.

## Phase 30: Web Log & Conversion Funnel Tracking
- [x] **Visitor Tracking Engine & Admin Logs**:
    - [x] Implemented `visitor_sessions` and `web_events` logging schema with indexing.
    - [x] Created client-side tracker (`src/lib/tracker.js`) with non-blocking async event dispatching.
    - [x] Built comprehensive Admin Funnel Dashboard (`WebLogs.jsx`) with KPIs, conversion steps, and event inspection.

## Phase 31: Phone-Based Public Order Tracking
- [x] **Customer Order Tracking & OTP Verification**:
    - [x] Built phone-based order lookup system in `/track-order` (`TrackOrder.jsx`).
    - [x] Added mock OTP verification security gate allowing account-less order status tracking.
    - [x] Rendered visual fulfillment timeline with dynamic status badges.

## Phase 32: Recharts Stabilization & SEO Branding
- [x] **Chart Hydration & Dimension Hardening**:
    - [x] Solved Recharts `-1` width/height evaluation warnings with `isMounted`, `min-w-0`, and `debounce={50}`.
- [x] **Google Search Branding**:
    - [x] Updated `index.html` with official Google search favicons and high-res web app icons.

## Phase 33: Product Duplication & Service Worker Resiliency
- [x] **Product Duplication System**:
    - [x] Added duplicate action button in `Products.jsx` routing to `/admin/products/duplicate/:id`.
    - [x] Handled duplicate mode in `ProductForm.jsx` with automatic `(Copy)` naming, ID sanitization, variant ID regeneration, and image reuse.
- [x] **Service Worker Hardening & Dev Isolation**:
    - [x] Fixed `TypeError: Failed to fetch` in `sw.js` with comprehensive rejection handling and non-GET / Vite endpoint bypassing.
    - [x] Restricted SW registration to production only; auto-unregistered active workers and purged caches in dev mode.
- [x] **Resource & Image Guarding**:
    - [x] Validated `src` attribute in `OptimizedImage.jsx` to prevent unintentional requests to `/shop`.
    - [x] Fixed Meta Pixel HTML markup in `index.html`, moving `<noscript>` into `<body>` and closing `<script>` tag.

## Phase 34: Recently Purchased Section & Visitor Geo Map
- [x] **Recently Purchased Homepage Showcase**:
    - [x] Created `src/components/RecentlyPurchased.jsx` replicating the "NEW ARRIVALS" headline styling (centered uppercase font-outfit with signature gold underline bar) and responsive 4-column product grid with `ProductCard`.
    - [x] Implemented `orderParams.fetchRecentPurchased` in `src/lib/api/orders.js` fetching purchased products safely from `order_items` with zero customer details exposed.
    - [x] Added product de-duplication and 3-minute caching with automatic invalidation when new orders are created.
    - [x] Integrated `<RecentlyPurchased />` on the home page below the promotional banner.
- [x] **Visitor Geo-Location & Map Analytics**:
    - [x] Added `ip_address`, `city`, `region`, `country`, and `isp` columns to `visitor_sessions` with city indexing.
    - [x] Created `VisitorGeoMap.jsx` and integrated regional map visualization tab in `WebLogs.jsx`.

## Phase 35: Client-Side WebP Compression & Supabase Free Tier Egress Optimization
- [x] **Automatic WebP Image Compressor (`imageCompressor.js`)**:
    - [x] Built native HTML5 canvas and WebP compression module with iterative quality control (< 100 KB target).
    - [x] Resizes images exceeding 1200px (or 1920px for wide banners) while preserving aspect ratio.
    - [x] Auto-converts JPG, PNG, and HEIC to WebP while safely maintaining transparency and skipping SVGs/GIFs.
- [x] **Core API Upload Interceptor**:
    - [x] Updated `productParams.uploadImage` in `products.js` to automatically compress all product images.
    - [x] Added `cacheControl: '31536000, public'` (1 year) header to all Supabase storage uploads.
    - [x] Updated `settingsParams.uploadAsset` in `settings.js` to compress site banners, logos, and category assets.
    - [x] Updated `Checkout.jsx` to auto-compress customer prescription slip uploads (< 120 KB).
- [x] **Admin Upload UX**:
    - [x] Updated `ProductForm.jsx` to compress files on selection in the background.
    - [x] Added `Auto-compressing to WebP < 100 KB` badge in the media section header.
    - [x] Added live file size indicators on thumbnails (`⚡ XX KB WebP`).
    - [x] Auto-compressed variant images to WebP (< 90 KB).

## Phase 36: WooCommerce Bulk Product Exporter & Admin Integration
- [x] **WooCommerce Standard Product Exporter (`woocommerceExporter.js`)**:
    - [x] Built RFC 4180 CSV generation engine with UTF-8 BOM encoding and standard WooCommerce column mappings.
    - [x] Configured support for both Variable Products (with variations, colors, sizes, stock, prices) and Standalone Simple Products.
    - [x] Mapped product metadata and technical specs (materials, lens tech, face shape, dimensions, shipping notes) into HTML descriptions.
    - [x] Aggregated all public image URLs into comma-separated strings for automated WordPress media ingestion.
- [x] **Admin Export Modal & Inventory Actions**:
    - [x] Created `ExportWooCommerceModal.jsx` with scope control (All vs Selected), topology selection, inactive filter, live row counter, and 3-step import guide.
    - [x] Added "Export for WooCommerce" button in header and "Export Selected" button in the bulk action bar of `Products.jsx`.
- [x] **CLI Script & Initial Export**:
    - [x] Added `export_woocommerce.js` and `npm run export:woocommerce` script in `package.json`.
    - [x] Pre-generated ready-to-import CSV `choshmazone_woocommerce_export_2026-10-01.csv`.

## Phase 37: Nationwide 64 Districts & Steadfast Courier Coverage
- [x] **Complete 64 Districts Geocoding & Logistics Expansion**:
    - [x] Integrated all 64 official administrative districts of Bangladesh + Dhaka Sub-Urban in `src/data/bangladeshLocations.js`.
    - [x] Integrated 500+ thanas and upazilas covering Steadfast Courier's full delivery reach.
    - [x] Mapped dual-transliteration aliases (`Chattogram` ↔ `Chittagong`, `Bogura` ↔ `Bogra`, `Jashore` ↔ `Jessore`, `Cumilla` ↔ `Comilla`, `Barishal` ↔ `Barisal`, `Coxsbazar` ↔ `Cox's Bazar`, `Jhalakathi` ↔ `Jhalokati`).
- [x] **Checkout Safety Fallback & Validation Polish**:
    - [x] Added `Other / অন্যান্য` option to the Thana dropdown in `src/pages/Checkout.jsx` to prevent any checkout blockers for remote unions.
    - [x] Preserved delivery charge logic (Inside Dhaka: ৳70, Outside Dhaka & Sub-Urban: ৳120).

## Phase 38: Facebook Catalog XML Serialization & Meta URL Sanitization
- [x] **Meta Product Feed Entity Encoding (`api/catalog.js`)**:
    - [x] Added rigorous XML character escaping for reserved characters (`&`, `<`, `>`, `"`, `'`).
    - [x] Sanitized high-resolution product imagery and deep-link product URLs for error-free Meta Catalog sync.
    - [x] Validated standard Google/Meta product RSS namespace tags (`<g:id>`, `<g:title>`, `<g:link>`, `<g:price>`, `<g:availability>`).

## Phase 39: Real-Time Order Audio Notifications & Floating Banner
- [x] **Audio Notifier & Cash Register Chime (`orderSoundNotifier.js`)**:
    - [x] Built hybrid audio engine combining Web Audio API tone synthesis and `/sounds/cha-ching.mp3` for audible "Cha-Ching!" alerts.
    - [x] Added vibration pattern triggers on mobile phones and browser desktop push notifications.
    - [x] Implemented Web Audio autoplay unlocking (`unlockAudio`) on first click.
- [x] **Admin Real-Time Order Toast & Sound Toggle (`AdminLayout.jsx`)**:
    - [x] Connected Supabase real-time channel (`admin_realtime_orders_layout`) listening for `INSERT` events on `orders`.
    - [x] Added floating animated toast banner displaying customer name and order amount.
    - [x] Integrated audio mute toggle (`Volume2`/`VolumeX`) with local storage persistence.

## Phase 40: ntfy.sh Real-Time Mobile Push Notification Engine
- [x] **Zero-Cost Instant Mobile Push Alerts (`ntfyNotifier.js`)**:
    - [x] Integrated ntfy.sh push notification protocol with support for iOS and Android via the free ntfy mobile app.
    - [x] Configured rich notification payloads with priority tags, cash emoji, and direct action buttons (`View Order`, `Call Customer`).
    - [x] Automated push dispatch on order placement in `Checkout.jsx`.
    - [x] Added interactive "Test ntfy Notification" diagnostic tool in `Orders.jsx`.

## Phase 41: Interactive Telegram Bot Order Notifications
- [x] **Telegram Inline Keyboard Buttons (`telegramNotifier.js`)**:
    - [x] Enhanced Telegram order notifications with interactive `inline_keyboard` buttons.
    - [x] Added one-tap action buttons: `👁 View Order` (opens admin) and `📞 Call Customer` (dials customer mobile directly).
    - [x] Formatted order breakdown with bold styling, order ID, items list, bKash transaction/COD details, and full delivery address.

## Phase 42: Dynamic Contact Page CMS & Media Manager Overhaul
- [x] **Customizable Contact Page CMS (`Contact.jsx` & `MediaManager.jsx`)**:
    - [x] Refactored `/contact` to dynamically render heading, subtitle, showroom address, email support, and hotline number from `site_settings`.
    - [x] Implemented synchronous cache reads to eliminate initial page load layout shifts.
    - [x] Added multi-line address support (`whitespace-pre-line`) and clickable `mailto:` / `tel:` links.
    - [x] Built **Section 6: Contact & Support Details** in `MediaManager.jsx` with real-time live preview mirroring the public contact page.
    - [x] Added quick-jump pill navigation in Media & Content Manager and cross-link card in `CheckoutSettings.jsx`.

## Phase 43: Courier Copy Formatting & Order Item Variant Enrichment
- [x] **Courier Integration & Variant Detail Preservation**:
    - [x] Updated `src/lib/api/orders.js` to systematically persist variant identifiers and labels (`selected_color`, `selected_size`, `variant_id`, `style`).
    - [x] Streamlined one-click courier parcel copy generation in `src/pages/admin/Orders.jsx` optimized for Steadfast, Pathao, and RedX merchant dashboards.
    - [x] Embedded variant thumbnail images and specification badges into admin order management views and customer order timelines (`OrderDetails.jsx`).

## Phase 44: ChoshmaZone Spotlight Video & Image Media Suite
- [x] **Spotlight Media Manager & Dynamic Public Showcase**:
    - [x] Implemented `SpotlightManager.jsx` at `/admin/spotlight` supporting direct MP4/WebM video embeds, high-resolution lifestyle photography, catalog product tagging, and ordering priority.
    - [x] Created `ChoshmaZoneSpotlight.jsx` component for the Homepage (`Home.jsx`) with dynamic video modals, auto-play/mute controls, and responsive grid layouts.
    - [x] Added `getSpotlightSettings()` / `saveSpotlightSettings()` in `src/lib/api/settings.js` with instant local cache access.
    - [x] Registered `/admin/spotlight` in `AdminLayout.jsx` and `App.jsx`.

## Phase 45: Recently Viewed Eyewear Carousel & Database Sync
- [x] **Storefront Recently Viewed Showcase (`RecentlyViewed.jsx`)**:
    - [x] Upgraded client-side recently viewed tracking with direct Supabase synchronization via `products.js` (`fetchRecentlyViewed`).
    - [x] Provided real-time stock indicators ("In Stock" / "Out of Stock"), formatted BDT pricing, and instant "Add to Bag" action.
    - [x] Built responsive card and carousel presentation on product and category browsing pages.

## Phase 46: Checkout Stock Engine Hardening & False Stock Blocker Resolution
- [x] **Multi-Tiered Stock Validation Engine (`Checkout.jsx`)**:
    - [x] Fixed root cause of false out-of-stock modal popups on checkout submission.
    - [x] Implemented multi-tier stock checking: specific variant ID $\rightarrow$ variant color/size matching $\rightarrow$ base product stock fallback.
    - [x] Attached `variant_id` explicitly in `ProductDetails.jsx`.
    - [x] Added dynamic modal badge formatting (`Only X left (ordered Y)` vs `Out of Stock`).

## Phase 47: Order Line Item Variant Decoupling & Automated Order Rollback
- [x] **Safe Variant Persistence & Orphaned Order Cleanup (`orders.js` & `Orders.jsx`)**:
    - [x] Decoupled `order_items.variant_id` (safely mapped as `null`) to eliminate PostgreSQL 22P02 / 23503 foreign key exceptions when dynamic variant IDs are saved.
    - [x] Preserved full variant object payloads inside `order_items.variant_info` (JSONB) alongside explicit `selected_color`, `selected_size`, and formatted `style`.
    - [x] Added automated rollback routine in `orders.js` deleting parent `orders` record if line items insertion encounters an error, preventing 0-item ghost orders.
    - [x] Updated Admin Orders UI with variant extraction fallback, line item counter alert, and empty state warning for legacy/interrupted orders.

## Phase 48: Meta Pixel Advanced Matching, Persistent External ID & Event Deduplication
- [x] **Meta Pixel Tracking & Conversion Engine (`metaPixel.js`)**:
    - [x] Created `src/lib/metaPixel.js` with Pixel ID `28809507428687294`.
    - [x] Integrated Advanced Matching parameters: persistent `visitor_id` as Meta `external_id`, E.164 Bangladeshi phone normalization (`8801XXXXXXXXX`), sanitized email, `fn`, `ln`, `ct` (city/district), and `country: 'bd'`.
    - [x] Synced external IDs across page transitions in `PageMonitor.jsx`.
    - [x] Enhanced `InitiateCheckout` and `Purchase` event tracking in `Checkout.jsx` with order items, totals, user matching parameters, and deduplication `eventID` for seamless server-side Conversions API (CAPI) alignment.

## Phase 49: Product Showcase Sections (Curated Collection Grids & Admin ShowcaseManager)
- [x] **Storefront Curated Showcase Grids & Admin Control Engine**:
    - [x] Created `ProductShowcaseCard.jsx` displaying 1:1 square photography, white "Sale" pill badge, dual-pricing typography (`Tk 1,190.00` & strikethrough `Tk 1,750.00`), title toggle, and desktop quick action buttons (Add to Cart, Buy Now, View Details).
    - [x] Created `ProductShowcaseSection.jsx` and `ProductShowcaseList.jsx` rendering multiple dynamic sections with customizable column layouts (2–5 columns) and centered headers.
    - [x] Integrated `<ProductShowcaseList />` on the Homepage (`Home.jsx`) below Featured Collections.
    - [x] Developed comprehensive Admin Control Panel at `/admin/showcases` (`ShowcaseManager.jsx`):
        - [x] Section management: Add new section, rename, reorder (Move Up/Down), duplicate, delete, and enable/disable toggle.
        - [x] Section display settings: Columns (2, 3, 4, 5), currency prefix (`Tk` / `৳`), show badge, show title, and quick-actions toggle.
        - [x] Multi-product Inventory Picker Modal with live search and category filtering for 1-click product addition.
        - [x] Custom item adder with custom image upload via `settingsParams.uploadAsset`, pricing, and link destination.
        - [x] Inline product card editing, reordering (Move Left/Right), and removal.
        - [x] Storefront Live Preview tab mirroring public customer presentation.
        - [x] 1-Click "Publish Changes" to Supabase `site_settings` under key `product_showcase_sections`.
    - [x] Extended `src/lib/api/settings.js` with `DEFAULT_SHOWCASE_SECTIONS`, `getShowcaseSections()`, and `saveShowcaseSections()`.
    - [x] Registered `/admin/showcases` in `src/App.jsx` and added "Product Showcases" sidebar navigation link with `Grid` icon in `src/layouts/AdminLayout.jsx`.
    - [x] Maintained complete build integrity with `npm run build` exiting code 0.

## Phase 50: Quick Checkout Modal, 3-Product Free Delivery & Item Delete Engine
- [x] **Storefront Quick Checkout Modal & Dynamic Pricing Engine**:
    - [x] Built responsive checkout modal (`src/components/Checkout/CheckoutModal.jsx`) for instant order placement without page reload.
    - [x] Added `isCheckoutModalOpen`, `openCheckoutModal`, and `closeCheckoutModal` in `CartContext.jsx`.
    - [x] Linked "Buy Now" triggers across `ProductDetails.jsx`, `ProductCard.jsx`, `ProductShowcaseCard.jsx`, and `CartDrawer.jsx`.
    - [x] Integrated **Optional Email Field** with helper copy and non-blocking validation.
    - [x] Implemented **3-Product Free Delivery**: automatically converts shipping fee to ৳0 (Free) when 3 or more products are selected, showing a celebratory banner in modal and `/checkout`.
    - [x] Updated delivery tiers to ৳70 inside Dhaka, ৳100 Dhaka Sub-Urban, and ৳120 outside Dhaka.
    - [x] Positioned clean icon-only delete button `[ 🗑️ ]` (`Trash2`) directly above the stepper `[ − ] [ qty ] [ + ]`, keeping quantity controls intact.
    - [x] Modularized Bangladesh 11-digit phone validation in `src/lib/phoneValidation.js`.
    - [x] Removed redundant bottom trust badges text row per customer request.
    - [x] Verified zero errors and clean build output with `npm run build`.



## Phase 51: Security Hardening & Server-Side Order Alerts
- [x] **Customer Data Protection**:
    - [x] Locked down `orders`, `order_items` and `profiles` with RLS; public pages use RPCs (`get_recent_purchased_products`, `get_reviewer_names`).
    - [x] Real server-side email OTP for Track Order (replaces the mock OTP).
    - [x] Role self-escalation blocked on `profiles`.
- [x] **Trusted Prices**:
    - [x] `place_order` database function recalculates every price and the total; stale carts are updated instead of saved.
    - [x] Order Success page shows the real order number.
- [x] **Order Alerts from the Database**:
    - [x] Telegram alerts sent by the database to the team group "CZ Order Zone"; old bot token revoked.
    - [x] ntfy phone alerts sent by the database to a new secret topic (iPhone and Android/OnePlus).
    - [x] Bot token, chat ID and topic stored in `private_config`; removed from the website code and `.env`; `.env` no longer tracked in git.
- [x] **Google Sheets order log from the database**: secret key check in the Apps Script, new deployment, old links archived; real customer names (no more "undefined undefined"), Dhaka-time dates, phone keeps leading 0.
- [x] **React hook order fixes** in `Input.jsx` / `ProductCard.jsx`.

## Phase 52: Faster Site & Meta Server-Side Tracking
- [x] **Faster first load**: product page and Buy Now popup load on demand (prefetched when idle); React and Supabase in separate long-cached files.
- [x] **Lighter images**: built-in banners and category pictures converted to WebP (up to 25 times smaller); live home banner re-uploaded (2.16 MB to 85 KB).
- [x] **Fake-order signals for Meta**: Confirmed / Fake status changes send `OrderConfirmed` / `OrderCancelled`; "Confirmed Order" conversion and "Fake / cancelled buyers" audience created in Meta.
- [ ] **Order spam protection**: max 3 orders per phone per day (2 per 10 minutes), Telegram warning for phones with a past fake order. Code ready, not yet installed.
- [x] **Meta Conversions API**: the database sends each order's Purchase event to Meta, deduplicated with the browser Pixel by order ID; customer data hashed; token stored in `private_config`.

