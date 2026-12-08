import React, { Suspense, lazy, useEffect, useState } from 'react';
import { BrowserRouter as Router, Routes, Route, Navigate } from 'react-router-dom';
import { CartProvider, useCart } from './context/CartContext';
import { AuthProvider } from './context/AuthContext';
import { ToastProvider } from './context/ToastContext';
import { WishlistProvider } from './context/WishlistContext';
import { RecentlyViewedProvider } from './context/RecentlyViewedContext';
import ErrorBoundary from './components/ErrorBoundary';
import CartDrawer from './components/Cart/CartDrawer';
import ProtectedRoute from './components/ProtectedRoute';
import ScrollToTop from './components/ScrollToTop';
import PageMonitor from './components/PageMonitor';


// Loading Component
const PageLoader = () => (
  <div className="min-h-screen flex items-center justify-center">
    <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-b-2 border-primary"></div>
  </div>
);

// Pages
// Product page and quick-checkout popup load on demand, then are
// prefetched once the browser is idle so they still open instantly.
const loadProductDetails = () => import('./pages/ProductDetails');
const loadCheckoutModal = () => import('./components/Checkout/CheckoutModal');
const ProductDetails = lazy(loadProductDetails);
const CheckoutModal = lazy(loadCheckoutModal);
const Home = lazy(() => import('./pages/Home'));
const Shop = lazy(() => import('./pages/Shop'));
const Collections = lazy(() => import('./pages/Collections'));
const About = lazy(() => import('./pages/About'));
const Contact = lazy(() => import('./pages/Contact'));
const Wishlist = lazy(() => import('./pages/Wishlist'));

// Checkout
const Checkout = lazy(() => import('./pages/Checkout'));
const OrderSuccess = lazy(() => import('./pages/OrderSuccess'));
const TrackOrder = lazy(() => import('./pages/TrackOrder'));


// Auth
const Login = lazy(() => import('./pages/Login'));
const Register = lazy(() => import('./pages/Register'));
const UserProfile = lazy(() => import('./pages/account/Profile'));
const UserOrders = lazy(() => import('./pages/account/Orders'));
const UserOrderDetails = lazy(() => import('./pages/account/OrderDetails'));

// Admin
const AdminLogin = lazy(() => import('./pages/admin/Login'));
const AdminLayout = lazy(() => import('./layouts/AdminLayout'));
const AdminDashboard = lazy(() => import('./pages/admin/Dashboard'));
const AdminCategories = lazy(() => import('./pages/admin/Categories'));
const AdminProducts = lazy(() => import('./pages/admin/Products'));
const AdminProductNew = lazy(() => import('./pages/admin/ProductNew'));
const ProductForm = lazy(() => import('./pages/admin/ProductForm'));
const AdminOrders = lazy(() => import('./pages/admin/Orders'));
const AdminCustomers = lazy(() => import('./pages/admin/Customers'));
const AdminMedia = lazy(() => import('./pages/admin/MediaManager'));
const FacebookCatalog = lazy(() => import('./pages/admin/FacebookCatalog'));
const AdminLensPackages = lazy(() => import('./pages/admin/LensPackages'));
const AdminCheckoutSettings = lazy(() => import('./pages/admin/CheckoutSettings'));
const AdminWebLogs = lazy(() => import('./pages/admin/WebLogs'));
const AdminSpotlight = lazy(() => import('./pages/admin/SpotlightManager'));
const AdminShowcase = lazy(() => import('./pages/admin/ShowcaseManager'));


// Mounts the checkout popup only after it is first opened (then keeps it mounted).
const CheckoutModalGate = () => {
  const { isCheckoutModalOpen } = useCart();
  const [hasOpened, setHasOpened] = useState(false);

  if (isCheckoutModalOpen && !hasOpened) setHasOpened(true);
  if (!hasOpened && !isCheckoutModalOpen) return null;
  return (
    <Suspense fallback={null}>
      <CheckoutModal />
    </Suspense>
  );
};

const usePrefetchOnIdle = () => {
  useEffect(() => {
    const prefetch = () => {
      loadProductDetails().catch(() => {});
      loadCheckoutModal().catch(() => {});
    };
    if ('requestIdleCallback' in window) {
      const id = window.requestIdleCallback(prefetch, { timeout: 4000 });
      return () => window.cancelIdleCallback(id);
    }
    const t = setTimeout(prefetch, 2500);
    return () => clearTimeout(t);
  }, []);
};

function App() {
  usePrefetchOnIdle();
  return (
    <ErrorBoundary>
      <Router>
        <ScrollToTop />
        <PageMonitor />
        <ToastProvider>

          <AuthProvider>
            <CartProvider>
              <WishlistProvider>
                <RecentlyViewedProvider>
                  <div className="app">
                    <CartDrawer />
                    <CheckoutModalGate />
                    <Suspense fallback={<PageLoader />}>
                      <Routes>
                        {/* Public Routes */}
                        <Route path="/" element={<Home />} />
                        <Route path="/shop" element={<Shop />} />
                        <Route path="/product/:id" element={<ProductDetails />} />
                        <Route path="/checkout" element={<Checkout />} />
                        <Route path="/order-success" element={<OrderSuccess />} />
                        <Route path="/track-order" element={<TrackOrder />} />
                        <Route path="/collections" element={<Collections />} />
                        <Route path="/about" element={<About />} />
                        <Route path="/contact" element={<Contact />} />
                        <Route path="/wishlist" element={<Wishlist />} />

                        {/* Customer Routes */}
                        <Route path="/login" element={<Login />} />
                        <Route path="/register" element={<Register />} />
                        <Route path="/profile" element={
                          <ProtectedRoute>
                            <UserProfile />
                          </ProtectedRoute>
                        } />
                        <Route path="/orders" element={
                          <ProtectedRoute>
                            <UserOrders />
                          </ProtectedRoute>
                        } />
                        <Route path="/account/orders/:id" element={
                          <ProtectedRoute>
                            <UserOrderDetails />
                          </ProtectedRoute>
                        } />

                        {/* Admin Routes */}
                        <Route path="/admin/login" element={<AdminLogin />} />

                        <Route path="/admin" element={
                          <ProtectedRoute requireAdmin={true}>
                            <AdminLayout />
                          </ProtectedRoute>
                        }>
                          <Route index element={<Navigate to="dashboard" replace />} />
                          <Route path="dashboard" element={<AdminDashboard />} />
                          <Route path="web-logs" element={<AdminWebLogs />} />
                          <Route path="categories" element={<AdminCategories />} />
                          <Route path="products" element={<AdminProducts />} />
                          <Route path="products/new" element={<AdminProductNew />} />
                          <Route path="products/edit/:id" element={<ProductForm />} />
                          <Route path="products/duplicate/:id" element={<ProductForm />} />
                          <Route path="orders" element={<AdminOrders />} />
                          <Route path="customers" element={<AdminCustomers />} />
                          <Route path="lenses" element={<AdminLensPackages />} />
                          <Route path="media" element={<AdminMedia />} />
                          <Route path="spotlight" element={<AdminSpotlight />} />
                          <Route path="showcases" element={<AdminShowcase />} />
                          <Route path="facebook-catalog" element={<FacebookCatalog />} />
                          <Route path="settings" element={<AdminCheckoutSettings />} />
                        </Route>
                      </Routes>
                    </Suspense>
                  </div>
                </RecentlyViewedProvider>
              </WishlistProvider>
            </CartProvider>
          </AuthProvider>
        </ToastProvider>
      </Router>
    </ErrorBoundary>
  )
}

export default App
