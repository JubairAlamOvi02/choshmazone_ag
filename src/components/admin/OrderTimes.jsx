import React, { useMemo, useState } from 'react';
import {
    HEATMAP_DAYS, WEEK_DAYS, countLabel, hourLabel, hourRange,
    isRealOrder, ordersByHour, ordersByWeekday
} from '../../lib/orderTimes';

const RANGES = [
    { days: 1, label: 'Today', note: 'today so far' },
    { days: 7, label: 'Last 7 days', note: 'in the last 7 days' },
    { days: 30, label: 'Last 30 days', note: 'in the last 30 days' }
];

const HEAT_COLORS = ['#f4f4f4', '#f6edcf', '#ecdba0', '#dcc067', '#c09a2c', '#94720f', '#5f4806'];

const sum = (list) => list.reduce((a, b) => a + b, 0);

const Tile = ({ label, value, note }) => (
    <div className="rounded-2xl border border-border/50 px-5 py-4">
        <p className="text-sm text-text-muted">{label}</p>
        <p className="text-xl font-bold text-text-main">{value}</p>
        <p className="text-sm text-text-muted">{note}</p>
    </div>
);

const OrdersByHour = ({ orders, now }) => {
    const [range, setRange] = useState(RANGES[2]);
    const [picked, setPicked] = useState(null);

    const counts = useMemo(() => ordersByHour(orders, range.days, now), [orders, range, now]);
    const total = sum(counts);
    const max = Math.max(...counts);
    const peak = counts.indexOf(max);
    const active = picked ?? (total > 0 ? peak : null);

    return (
        <section className="bg-white p-5 md:p-8 rounded-3xl border border-border/50 shadow-sm min-w-0">
            <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 mb-6">
                <div>
                    <h3 className="text-lg font-bold text-text-main uppercase tracking-tight">Orders by Hour</h3>
                    <p className="text-xs text-text-muted">When customers place orders, Bangladesh time</p>
                </div>
                <div className="flex flex-wrap gap-2">
                    {RANGES.map(r => (
                        <button
                            key={r.days}
                            type="button"
                            aria-pressed={r === range}
                            onClick={() => { setRange(r); setPicked(null); }}
                            className={`px-4 py-2.5 rounded-xl text-xs font-bold border transition-colors ${r === range ? 'bg-primary text-white border-primary' : 'bg-white text-text-main border-border hover:bg-gray-50'}`}
                        >
                            {r.label}
                        </button>
                    ))}
                </div>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-6">
                <Tile label="Busiest hour" value={total ? hourRange(peak) : 'None yet'} note={countLabel(max)} />
                <Tile
                    label="Evening, 6 PM to midnight"
                    value={total ? `${Math.round((sum(counts.slice(18)) / total) * 100)}%` : '0%'}
                    note="of these orders"
                />
                <Tile label="Total orders" value={total} note={range.note} />
            </div>

            <p className="text-sm font-bold text-text-main mb-2 min-h-5" aria-live="polite">
                {active === null ? 'No orders in this period' : `${hourRange(active)}: ${countLabel(counts[active])}`}
            </p>
            <div className="overflow-x-auto">
                <div className="min-w-[288px]">
                    <div className="flex h-[220px] border-b border-border" onMouseLeave={() => setPicked(null)}>
                        {counts.map((count, hour) => (
                            <button
                                key={hour}
                                type="button"
                                aria-label={`${hourRange(hour)}, ${countLabel(count)}`}
                                onMouseEnter={() => setPicked(hour)}
                                onFocus={() => setPicked(hour)}
                                onClick={() => setPicked(hour)}
                                className="flex-1 min-w-0 h-full flex flex-col justify-end items-center"
                            >
                                {total > 0 && hour === peak && <span className="text-xs font-bold text-text-main mb-1">{count}</span>}
                                <span
                                    className="block w-[60%] max-w-6 rounded-t"
                                    style={{ height: max ? (count / max) * 190 : 0, backgroundColor: hour === active ? '#0a0a0a' : '#a07d14' }}
                                />
                            </button>
                        ))}
                    </div>
                    <div className="flex pt-2" aria-hidden="true">
                        {[0, 3, 6, 9, 12, 15, 18, 21].map(h => (
                            <span key={h} className="flex-1 text-[10px] sm:text-xs whitespace-nowrap text-text-muted">{hourLabel(h)}</span>
                        ))}
                    </div>
                </div>
            </div>
        </section>
    );
};

const BusyTimesByDay = ({ orders, now }) => {
    const grid = useMemo(() => ordersByWeekday(orders, now), [orders, now]);
    const dayTotals = grid.map(sum);
    const total = sum(dayTotals);
    const max = Math.max(...grid.flat());
    const bestCell = grid.flat().indexOf(max);
    const bestDayTotal = Math.max(...dayTotals);
    const colorStep = (count) => (max ? Math.ceil((count / max) * 6) : 0);

    return (
        <section className="bg-white p-5 md:p-8 rounded-3xl border border-border/50 shadow-sm min-w-0">
            <div className="mb-6">
                <h3 className="text-lg font-bold text-text-main uppercase tracking-tight">Busy Times by Day</h3>
                <p className="text-xs text-text-muted">Last {HEATMAP_DAYS / 7} weeks, Bangladesh time. Darker means more orders.</p>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-6">
                <Tile
                    label="Busiest time"
                    value={total ? `${WEEK_DAYS[Math.floor(bestCell / 12)]}, ${hourRange((bestCell % 12) * 2, 2)}` : 'None yet'}
                    note={countLabel(max)}
                />
                <Tile
                    label="Busiest day"
                    value={total ? WEEK_DAYS[dayTotals.indexOf(bestDayTotal)] : 'None yet'}
                    note={countLabel(bestDayTotal)}
                />
            </div>

            <div className="overflow-x-auto">
                <table className="w-full min-w-[720px] table-fixed border-separate border-spacing-0.5 text-center">
                    <thead>
                        <tr>
                            <th className="w-24"><span className="sr-only">Day</span></th>
                            {grid[0].map((_, i) => (
                                <th key={i} scope="col" className="pb-1 text-xs font-medium text-text-muted">{hourLabel(i * 2)}</th>
                            ))}
                        </tr>
                    </thead>
                    <tbody>
                        {grid.map((row, d) => (
                            <tr key={WEEK_DAYS[d]}>
                                <th scope="row" className="text-left text-sm font-bold text-text-main">{WEEK_DAYS[d]}</th>
                                {row.map((count, i) => (
                                    <td
                                        key={i}
                                        title={`${WEEK_DAYS[d]}, ${hourRange(i * 2, 2)}: ${countLabel(count)}`}
                                        className="h-10 rounded text-sm font-medium"
                                        style={{ backgroundColor: HEAT_COLORS[colorStep(count)], color: colorStep(count) > 4 ? '#ffffff' : '#333333' }}
                                    >
                                        {count}
                                    </td>
                                ))}
                            </tr>
                        ))}
                    </tbody>
                </table>
            </div>
            <p className="mt-3 text-xs text-text-muted">Each box covers 2 hours, starting at the time shown above it.</p>
        </section>
    );
};

const OrderTimes = ({ orders }) => {
    const [now] = useState(() => Date.now());
    const [includeAll, setIncludeAll] = useState(false);
    const shown = useMemo(() => (includeAll ? orders : orders.filter(isRealOrder)), [orders, includeAll]);

    return (
        <div className="mt-8 space-y-4 font-outfit">
            <label className="inline-flex items-center gap-2 py-2 text-sm text-text-main cursor-pointer">
                <input type="checkbox" checked={includeAll} onChange={(e) => setIncludeAll(e.target.checked)} className="w-4 h-4 accent-black" />
                Include fake and cancelled orders
            </label>
            <div className="space-y-8">
                <OrdersByHour orders={shown} now={now} />
                <BusyTimesByDay orders={shown} now={now} />
            </div>
        </div>
    );
};

export default OrderTimes;
