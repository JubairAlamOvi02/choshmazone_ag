// Groups orders by the time they were placed, always in Bangladesh time
// (UTC+6, no daylight saving), whatever time zone the admin's computer uses.

const HOUR_MS = 60 * 60 * 1000;
const DAY_MS = 24 * HOUR_MS;
const BD_OFFSET_MS = 6 * HOUR_MS;

export const HEATMAP_DAYS = 28; // exactly 4 of each weekday
export const WEEK_DAYS = ['Saturday', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

const NOT_REAL_STATUSES = new Set(['cancelled', 'canceled', 'fake', 'fake_order']);
export const isRealOrder = (order) => !NOT_REAL_STATUSES.has(String(order.status || '').toLowerCase());

export const hourLabel = (hour) => `${(hour % 12) || 12} ${hour % 24 < 12 ? 'AM' : 'PM'}`;
export const hourRange = (hour, length = 1) => `${hourLabel(hour)} to ${hourLabel(hour + length)}`;
export const countLabel = (n) => `${n} ${n === 1 ? 'order' : 'orders'}`;

// Orders from the last `days` Bangladesh calendar days, today included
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

// 7 rows (Saturday first) of 12 two-hour counts
export const ordersByWeekday = (orders, now) => {
    const grid = WEEK_DAYS.map(() => Array(12).fill(0));
    inLastDays(orders, HEATMAP_DAYS, now).forEach(d => {
        grid[(d.getUTCDay() + 1) % 7][Math.floor(d.getUTCHours() / 2)]++;
    });
    return grid;
};
