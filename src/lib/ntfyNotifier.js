import { supabase } from './supabaseClient';

/**
 * ntfy.sh phone alerts (free ntfy app for Android & iPhone).
 *
 * New-order alerts are sent by the database, not the browser (trigger on
 * order_items, see ntfy_server_alerts.sql). The topic name is secret and kept
 * in public.private_config: anyone who knows it can read the alerts, so it is
 * never in the website code. Admins get it from the database.
 */

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

/**
 * The secret topic name to subscribe to in the ntfy app (admins only).
 * @returns {Promise<string>}
 */
export const getNtfyTopic = async () => {
    const { data, error } = await supabase.rpc('admin_ntfy_topic');
    if (error) throw error;
    return data || '';
};

/**
 * Asks the database to send a test alert (admins only), then reads ntfy's reply.
 * @returns {Promise<{success: boolean, message: string}>}
 */
export const testNtfyNotification = async () => {
    const { data: requestId, error } = await supabase.rpc('admin_ntfy_test');
    if (error) {
        return { success: false, message: `Could not send the test: ${error.message}` };
    }
    if (requestId == null) {
        return { success: false, message: 'ntfy is not configured in the database (private_config).' };
    }

    // The database sends the request a moment later; check the reply for up to ~10 seconds.
    for (let attempt = 0; attempt < 10; attempt++) {
        await wait(1000);
        const { data: result, error: resultError } = await supabase.rpc('admin_http_result', { p_request_id: requestId });
        if (resultError) {
            return { success: false, message: `Could not read the result: ${resultError.message}` };
        }
        if (result?.status === 'done') {
            if (result.status_code === 200) {
                return { success: true, message: '✅ Test alert sent. Check your phone!' };
            }
            return { success: false, message: `ntfy error (${result.status_code ?? 'no response'}): ${result.content || ''}` };
        }
    }
    return { success: true, message: 'Test alert queued. It should arrive on your phone shortly.' };
};
