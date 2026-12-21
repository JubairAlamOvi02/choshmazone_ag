import React, { useMemo, useState } from 'react';
import {
    ALL_TIME, WEEK_DAYS, countLabel, hourLabel, hourRange,
    isRealOrder, ordersByHour, ordersByWeekday
} from '../../lib/orderTimes';

const RANGES = [
    { days: 1, label: 'Today', note: 'today so far' },
    { days: 7, label: 'Last 7 days', note: 'in the last 7 days' },
    { days: 30, label: 'Last 30 days', note: 'in the last 30 days' },
    { days: ALL_TIME, label: 'All time', note: 'since your first order' }
];

// 28 days = exactly 4 of each weekday, so the days compare fairly
const WEEK_RANGES = [
    { days: 28, label: 'Last 4 weeks' },
    { days: ALL_TIME, label: 'All time' }
];

const HOURS = Array.from({ length: 24 }, (_, h) => h);
const HEAT_COLORS = ['#f4f4f4', '#f6edcf', '#ecdba0', '#dcc067', '#c09a2c', '#94720f', '#5f4806'];

const sum = (list) => list.reduce((a, b) => a + b, 0);

const Tile = ({ label, value, note }) => (
    <div className="rounded-2xl border border-border/50 px-5 py-4">
        <p className="text-sm text-text-muted">{label}</p>
        <p className="text-xl font-bold text-text-main">{value}</p>
        <p className="text-sm text-text-muted">{note}</p>
    </div>
);

const RangeButtons = ({ ranges, value, onChange }) => (
    <div className="flex flex-wrap gap-2">
        {ranges.map(r => (
            <button
                key={r.label}
                type="button"
                aria-pressed={r === value}
                onClick={() => onChange(r)}
                className={`px-4 py-2.5 rounded-xl text-xs font-bold border transition-colors ${r === value ? 'bg-primary text-white border-primary' : 'bg-white text-text-main border-border hover:bg-gray-50'}`}
            >
                {r.label}
            </button>
        ))}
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
                <RangeButtons ranges={RANGES} value={range} onChange={(r) => { setRange(r); setPicked(null); }} />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-6">
                <Tile label="Busiest hour" value={total ? hourRange(peak) : 'None yet'} note={countLabel(max)} />
                <Tile label="Total orders" value={total} note={range.note} />
            </div>

            <p className="hidden md:block text-sm font-bold text-text-main mb-2 min-h-5" aria-live="polite">
                {active === null ? 'No orders in this period' : `${hourRange(active)}: ${countLabel(counts[active])}`}
            </p>
            {/* Computer: 24 columns, each with its count on top and its time below */}
            <div className="hidden md:block overflow-x-auto">
                <div className="min-w-[860px]">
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
                                <span className="text-xs font-bold text-text-main mb-1">{count}</span>
                                <span
                                    className="block w-[60%] max-w-6 rounded-t"
                                    style={{ height: max ? (count / max) * 190 : 0, backgroundColor: hour === active ? '#0a0a0a' : '#a07d14' }}
                                />
                            </button>
                        ))}
                    </div>
                    <div className="flex pt-2" aria-hidden="true">
                        {HOURS.map(h => (
                            <span key={h} className="flex-1 min-w-0 text-center text-[11px] whitespace-nowrap text-text-muted">{hourLabel(h)}</span>
                        ))}
                    </div>
                </div>
            </div>

            {/* Phone: one row per hour, because 24 time labels don't fit side by side */}
            <ul className="md:hidden space-y-1">
                {counts.map((count, hour) => (
                    <li key={hour} className="flex items-center gap-2 h-6 text-xs">
                        <span className="w-12 shrink-0 text-text-muted whitespace-nowrap">{hourLabel(hour)}</span>
                        <span className="flex-1 min-w-0 flex items-center gap-2">
                            <span
                                className="block h-4 rounded-r"
                                style={{ width: max ? `${(count / max) * 85}%` : 0, backgroundColor: total > 0 && hour === peak ? '#0a0a0a' : '#a07d14' }}
                            />
                            <span className="font-bold text-text-main">{count}</span>
                        </span>
                    </li>
                ))}
            </ul>
        </section>
    );
};

const BusyTimesByDay = ({ orders, now }) => {
    const [range, setRange] = useState(WEEK_RANGES[0]);
    const grid = useMemo(() => ordersByWeekday(orders, range.days, now), [orders, range, now]);
    const dayTotals = grid.map(sum);
    const total = sum(dayTotals);
    const max = Math.max(...grid.flat());
    const bestCell = grid.flat().indexOf(max);
    const bestDayTotal = Math.max(...dayTotals);

    const cell = (day, hour) => {
        const count = grid[day][hour];
        const step = max ? Math.ceil((count / max) * 6) : 0;
        return (
            <td
                key={`${day}-${hour}`}
                title={`${WEEK_DAYS[day]}, ${hourRange(hour)}: ${countLabel(count)}`}
                className="h-8 md:h-10 rounded text-xs font-medium"
                style={{ backgroundColor: HEAT_COLORS[step], color: step > 4 ? '#ffffff' : '#333333' }}
            >
                {count}
            </td>
        );
    };
    const tableClass = 'w-full table-fixed border-separate border-spacing-0.5 text-center';

    return (
        <section className="bg-white p-5 md:p-8 rounded-3xl border border-border/50 shadow-sm min-w-0">
            <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 mb-6">
                <div>
                    <h3 className="text-lg font-bold text-text-main uppercase tracking-tight">Busy Times by Day</h3>
                    <p className="text-xs text-text-muted">Bangladesh time. Darker means more orders.</p>
                </div>
                <RangeButtons ranges={WEEK_RANGES} value={range} onChange={setRange} />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-6">
                <Tile
                    label="Busiest time"
                    value={total ? `${WEEK_DAYS[Math.floor(bestCell / 24)]}, ${hourRange(bestCell % 24)}` : 'None yet'}
                    note={countLabel(max)}
                />
                <Tile
                    label="Busiest day"
                    value={total ? WEEK_DAYS[dayTotals.indexOf(bestDayTotal)] : 'None yet'}
                    note={countLabel(bestDayTotal)}
                />
            </div>

            {/* Computer: days down, 24 hours across */}
            <div className="hidden md:block overflow-x-auto">
                <table className={`${tableClass} min-w-[860px]`}>
                    <thead>
                        <tr>
                            <th className="w-20"><span className="sr-only">Day</span></th>
                            {HOURS.map(h => (
                                <th key={h} scope="col" className="pb-1 text-[10px] font-medium text-text-muted whitespace-nowrap">{hourLabel(h)}</th>
                            ))}
                        </tr>
                    </thead>
                    <tbody>
                        {WEEK_DAYS.map((name, d) => (
                            <tr key={name}>
                                <th scope="row" className="text-left text-xs font-bold text-text-main">{name}</th>
                                {HOURS.map(h => cell(d, h))}
                            </tr>
                        ))}
                    </tbody>
                </table>
            </div>

            {/* Phone: 24 hours down, days across, so the whole week fits without swiping */}
            <table className={`${tableClass} md:hidden`}>
                <thead>
                    <tr>
                        <th className="w-12"><span className="sr-only">Hour</span></th>
                        {WEEK_DAYS.map(name => (
                            <th key={name} scope="col" className="pb-1 text-xs font-bold text-text-main">{name.slice(0, 3)}</th>
                        ))}
                    </tr>
                </thead>
                <tbody>
                    {HOURS.map(h => (
                        <tr key={h}>
                            <th scope="row" className="text-left text-xs font-medium text-text-muted whitespace-nowrap">{hourLabel(h)}</th>
                            {WEEK_DAYS.map((_, d) => cell(d, h))}
                        </tr>
                    ))}
                </tbody>
            </table>
            <p className="mt-3 text-xs text-text-muted">Each box covers 1 hour, starting at the time shown.</p>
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
