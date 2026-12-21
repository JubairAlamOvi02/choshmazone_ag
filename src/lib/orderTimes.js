// Groups orders by the time they were placed, always in Bangladesh time
// (UTC+6, no daylight saving), whatever time zone the admin's computer uses.

const HOUR_MS = 60 * 60 * 1000;
const DAY_MS = 24 * HOUR_MS;
const BD_OFFSET_MS = 6 * HOUR_MS;

export const ALL_TIME = Infinity;
export const WEEK_DAYS = ['Saturday', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

const NOT_REAL_STATUSES = new Set(['cancelled', 'canceled', 'fake', 'fake_order']);
export const isRealOrder = (order) => !NOT_REAL_STATUSES.has(String(order.status || '').toLowerCase());

const SAME_STATUS = {
    completed: 'delivered',
    canceled: 'cancelled',
    fake_order: 'fake',
    partially_paid: 'partial_payment'
};
const statusKey = (rawStatus) => {
    const status = String(rawStatus || 'unknown').trim().toLowerCase().replace(/\s+/g, '_');
    return SAME_STATUS[status] || status;
};
// Orders whose money you keep: returned and refunded ones are not sales
const NOT_SALES = new Set(['cancelled', 'fake', 'returned', 'refunded']);
export const isSale = (order) => !NOT_SALES.has(statusKey(order.status));

// How many orders have each status, e.g. { pending: 94, confirmed: 60 }
export const countByStatus = (orders) => {
    const counts = {};
    orders.forEach(o => {
        const key = statusKey(o.status);
        counts[key] = (counts[key] || 0) + 1;
    });
    return counts;
};

export const hourLabel = (hour) => `${(hour % 12) || 12} ${hour % 24 < 12 ? 'AM' : 'PM'}`;
export const hourRange = (hour) => `${hourLabel(hour)} to ${hourLabel(hour + 1)}`;
export const countLabel = (n) => `${n} ${n === 1 ? 'order' : 'orders'}`;

// Orders from the last `days` Bangladesh calendar days, today included (ALL_TIME = every order)
const inLastDays = (orders, days, now) => {
    const today = Math.floor((now + BD_OFFSET_MS) / DAY_MS);
    return orders
        .map(o => new Date(o.created_at).getTime() + BD_OFFSET_MS)
        .filter(t => {
            const day = Math.floor(t / DAY_MS);
            return day > today - days && day <= today;
        })
        .map(t => new Date(t)); // read with getUTC*: already shifted to Bangladesh time
};

// 24 counts, one for each hour of the day
export const ordersByHour = (orders, days, now) => {
    const counts = Array(24).fill(0);
    inLastDays(orders, days, now).forEach(d => { counts[d.getUTCHours()]++; });
    return counts;
};

// 7 rows (Saturday first) of 24 hourly counts
export const ordersByWeekday = (orders, days, now) => {
    const grid = WEEK_DAYS.map(() => Array(24).fill(0));
    inLastDays(orders, days, now).forEach(d => {
        grid[(d.getUTCDay() + 1) % 7][d.getUTCHours()]++;
    });
    return grid;
};
