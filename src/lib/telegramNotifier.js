import { supabase } from './supabaseClient';

/**
 * Telegram order alerts are sent by the database, not the browser, so the bot
 * token is never shipped to visitors:
 *  - new orders: trigger on order_items (telegram_server_alerts_part2_trigger.sql)
 *  - token and chat ID: public.private_config (not readable from the browser)
 *
 * This file only has the admin panel "Test Telegram" button.
 */

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

/**
 * Asks the database to send a test message (admins only), then reads Telegram's reply.
 * @returns {Promise<{success: boolean, message: string}>}
 */
export const testTelegramNotification = async () => {
    const { data: requestId, error } = await supabase.rpc('admin_telegram_test');
    if (error) {
        return { success: false, message: `Could not send the test: ${error.message}` };
    }
    if (requestId == null) {
        return { success: false, message: 'Telegram is not configured in the database (private_config).' };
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
                return { success: true, message: 'Test message sent! Check your Telegram app.' };
            }
            let description = '';
            try {
                description = JSON.parse(result.content || '{}').description || '';
            } catch {
                description = result.content || '';
            }
            return { success: false, message: `Telegram Error (${result.status_code ?? 'no response'}): ${description}` };
        }
    }
    return { success: true, message: 'Test message queued. It should arrive in your Telegram app shortly.' };
};
