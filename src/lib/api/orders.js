
import { supabase } from '../supabaseClient';
import { cacheManager } from '../cache';
import { mergeCompletedStatus } from './settings';
import { getMetaCookie } from '../metaPixel';
import { getVisitorId } from '../tracker';

// Same identifiers the browser Pixel uses, so Meta can match and dedupe both events.
const getCapiHeaders = async () => {
    const headers = {};
    try {
        const fbp = getMetaCookie('_fbp');
        const fbc = getMetaCookie('_fbc');
        if (fbp) headers['x-cz-fbp'] = fbp;
        if (fbc) headers['x-cz-fbc'] = fbc;
        headers['x-cz-src'] = window.location.origin + window.location.pathname;

        const { data } = await supabase.auth.getSession();
        const externalId = data?.session?.user?.id || getVisitorId();
        if (externalId) headers['x-cz-eid'] = String(externalId);
    } catch {
        // Tracking details are optional; never block the order
    }
    // Header values must be plain ASCII
    return Object.fromEntries(
        Object.entries(headers).filter(([, v]) => v && /^[\x20-\x7E]+$/.test(v))
    );
};

export const orderParams = {
    // Create a new order with its items.
    // Prices, delivery fee and total are recalculated by the database (place_order RPC);
    // the order and its items are saved together in one step.
    // `expectedTotal` is the total the customer saw. If the database disagrees, nothing is
    // saved and an error with code 'PRICE_CHANGED' is thrown, carrying the current prices.
    create: async (orderData, items, expectedTotal) => {
        const rpcItems = items.map(item => {
            // Variant part of the description (e.g. "Black, Medium")
            let styleBase = item.style || '';
            if (item.variant) {
                const parts = [];
                if (item.variant.color) parts.push(item.variant.color);
                if (item.variant.size) parts.push(item.variant.size);
                if (parts.length > 0) {
                    styleBase = parts.join(', ');
                }
            }

            // Prescription details. The lens NAME and price are added by the database.
            let lensExtra = '';
            if (item.lensOption && item.lensOption.id !== 'frame_only') {
                if (item.lensOption.isPrescription) {
                    if (item.lensOption.method === 'upload') {
                        const urlInfo = item.uploadedPrescriptionUrl ? ` [URL: ${item.uploadedPrescriptionUrl}]` : '';
                        lensExtra += ` (Prescription Slip Attached${urlInfo})`;
                    } else if (item.lensOption.method === 'manual' && item.lensOption.manualPower) {
                        const p = item.lensOption.manualPower;
                        lensExtra += ` [Rx: R(Sph:${p.odSph || '0'}, Cyl:${p.odCyl || '0'}, Ax:${p.odAxis || '-'}, Add:${p.odAdd || '-'}) L(Sph:${p.osSph || '0'}, Cyl:${p.osCyl || '0'}, Ax:${p.osAxis || '-'}, Add:${p.osAdd || '-'}) PD:${p.pd || '62'}]`;
                    } else if (item.lensOption.method === 'whatsapp') {
                        lensExtra += ' (WhatsApp Follow-up)';
                    }
                }
                if (item.lensOption.notes) {
                    lensExtra += ` (Note: ${item.lensOption.notes})`;
                }
            }

            const selectedColor = item.selected_color || item.variant?.color || item.color || null;
            const selectedSize = item.selected_size || item.variant?.size || item.size || null;
            const variantObj = item.variant || (selectedColor || selectedSize ? { color: selectedColor, size: selectedSize } : null);

            return {
                cart_item_id: item.cartItemId || item.id,
                product_id: item.id,
                quantity: item.quantity,
                unit_price: item.price,
                variant_id: item.variant?.id || item.variant_id || null,
                lens_id: item.lensOption?.id || 'frame_only',
                lens_extra: lensExtra,
                style_base: styleBase,
                color: selectedColor,
                size: selectedSize,
                variant_info: variantObj
            };
        });

        // Browser details for the server-side Meta Purchase event (Conversions API).
        // The database saves these headers with the order (meta_capi_server_events.sql).
        const capiHeaders = await getCapiHeaders();
        let request = supabase.rpc('place_order', {
            p_order: orderData,
            p_items: rpcItems,
            p_expected_total: expectedTotal
        });
        for (const [name, value] of Object.entries(capiHeaders)) {
            request = request.setHeader(name, value);
        }
        const { data, error } = await request;

        if (error) {
            // Per-phone order limit reached (order_spam_protection.sql)
            if (String(error.message || '').includes('TOO_MANY_ORDERS')) {
                const err = new Error('TOO_MANY_ORDERS');
                err.code = 'TOO_MANY_ORDERS';
                throw err;
            }
            throw error;
        }

        if (data?.error === 'price_changed') {
            const err = new Error('PRICE_CHANGED');
            err.code = 'PRICE_CHANGED';
            err.details = data;
            throw err;
        }

        // Invalidate recent purchased cache so fresh purchases show up
        cacheManager.invalidatePattern('recent_purchased_');

        return {
            ...orderData,
            id: data.order_id,
            total_amount: data.total_amount,
            created_at: new Date().toISOString()
        };
    },

    // Fetch recently purchased items (Public-safe: NO customer details whatsoever)
    fetchRecentPurchased: async (limit = 4) => {
        const cacheKey = `recent_purchased_${limit}`;
        const cached = cacheManager.get(cacheKey);
        if (cached) return cached;

        try {
            // RPC returns only product IDs + purchase time (orders are not publicly readable)
            const { data: recent, error } = await supabase
                .rpc('get_recent_purchased_products', { p_limit: limit * 4 });

            if (error) throw error;
            if (!recent || recent.length === 0) return [];

            const { data: products, error: productsError } = await supabase
                .from('products')
                .select('id, name, price, image_url, images, stock_quantity, category, is_active, variants')
                .in('id', recent.map(r => r.product_id));

            if (productsError) throw productsError;

            const productsById = new Map((products || []).map(p => [p.id, p]));
            const recentProducts = [];

            for (const { product_id, purchased_at } of recent) {
                const product = productsById.get(product_id);
                // Ensure product exists and is active
                if (!product || product.is_active === false) continue;
                recentProducts.push({
                    ...product,
                    title: product.name,
                    image: product.image_url,
                    images: product.images || [],
                    purchased_at
                });
                if (recentProducts.length >= limit) break;
            }

            // Cache for 3 minutes for high responsiveness
            cacheManager.set(cacheKey, recentProducts, 1000 * 60 * 3);
            return recentProducts;
        } catch (err) {
            console.error('Error fetching recently purchased products:', err);
            return [];
        }
    },

    // Fetch all orders (Admin)
    fetchAll: async () => {
        const { data, error } = await supabase
            .from('orders')
            .select(`
                *,
                profiles (full_name, role),
                order_items (
                    *,
                    products (name, image_url, variants, color, style)
                )
            `)
            .order('created_at', { ascending: false });

        if (error) throw error;
        return (data || []).map(o => ({ ...o, status: mergeCompletedStatus(o.status) }));
    },

    // Fetch order by ID
    fetchById: async (id) => {
        const { data, error } = await supabase
            .from('orders')
            .select(`
                *,
                profiles (full_name, role),
                order_items (
                    *,
                    products (name, image_url, variants, color, style)
                )
            `)
            .eq('id', id)
            .single();

        if (error) throw error;
        return data;
    },

    // Update order status (Admin)
    updateStatus: async (id, status, paymentUpdates = null) => {
        const updatePayload = { status };

        if (paymentUpdates && typeof paymentUpdates === 'object') {
            try {
                const { data: currentOrder } = await supabase
                    .from('orders')
                    .select('payment_details')
                    .eq('id', id)
                    .maybeSingle();

                updatePayload.payment_details = {
                    ...(currentOrder?.payment_details || {}),
                    ...paymentUpdates
                };
            } catch (mergeErr) {
                console.warn('Could not merge payment details during status update:', mergeErr);
                updatePayload.payment_details = paymentUpdates;
            }
        }

        const { data, error } = await supabase
            .from('orders')
            .update(updatePayload)
            .eq('id', id)
            .select()
            .single();

        if (error) throw error;
        return data;
    },

    // Update payment details directly
    updatePaymentDetails: async (id, paymentUpdates) => {
        const { data: currentOrder } = await supabase
            .from('orders')
            .select('payment_details')
            .eq('id', id)
            .maybeSingle();

        const mergedDetails = {
            ...(currentOrder?.payment_details || {}),
            ...paymentUpdates
        };

        const { data, error } = await supabase
            .from('orders')
            .update({ payment_details: mergedDetails })
            .eq('id', id)
            .select()
            .single();

        if (error) throw error;
        return data;
    },

    // Delete order (Admin)
    delete: async (id) => {
        const { error } = await supabase
            .from('orders')
            .delete()
            .eq('id', id);

        if (error) throw error;
        return true;
    }
};
