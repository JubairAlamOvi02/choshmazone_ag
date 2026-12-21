import React from 'react';

// Always shown in this order. Statuses you add yourself come last, in grey.
const KNOWN_STATUSES = [
    { key: 'pending', label: 'Pending', color: '#e0a100' },
    { key: 'processing', label: 'Processing', color: '#2563eb' },
    { key: 'partial_payment', label: 'Partial Payment', color: '#9061f9' },
    { key: 'confirmed', label: 'Confirmed', color: '#0fa3b1' },
    { key: 'shipped', label: 'Shipped', color: '#3730a3' },
    { key: 'delivered', label: 'Delivered', color: '#0b8a5c' },
    { key: 'returned', label: 'Returned', color: '#c2703d' },
    { key: 'refunded', label: 'Refunded', color: '#e06c9f' },
    { key: 'cancelled', label: 'Cancelled', color: '#c62828' },
    { key: 'fake', label: 'Fake', color: '#4b5563' }
];
const KNOWN_KEYS = new Set(KNOWN_STATUSES.map(s => s.key));

const toLabel = (key) => {
    const words = key.replace(/_/g, ' ');
    return words.charAt(0).toUpperCase() + words.slice(1);
};

const percentLabel = (count, total) => {
    const percent = (count / total) * 100;
    return percent > 0 && percent < 1 ? '<1%' : `${Math.round(percent)}%`;
};

// One bar split by order status. `counts` comes from countByStatus().
const OrderStatusBar = ({ counts }) => {
    const total = Object.values(counts).reduce((sum, n) => sum + n, 0);
    if (total === 0) return null;
    const ownStatuses = Object.keys(counts)
        .filter(key => !KNOWN_KEYS.has(key))
        .sort()
        .map(key => ({ key, label: toLabel(key), color: '#a9b4c2' }));
    const segments = [...KNOWN_STATUSES, ...ownStatuses].filter(s => counts[s.key] > 0);

    return (
        <div className="mt-6 bg-white p-6 rounded-2xl border border-border/50 shadow-sm font-outfit">
            <div className="flex flex-wrap items-baseline justify-between gap-2 mb-4">
                <h3 className="text-lg font-bold text-text-main">Orders by status</h3>
                <span className="text-sm text-text-muted">{total} {total === 1 ? 'order' : 'orders'}</span>
            </div>
            <div className="flex gap-0.5 h-5 rounded-md overflow-hidden" aria-hidden="true">
                {segments.map(s => (
                    <div
                        key={s.key}
                        title={`${s.label}: ${counts[s.key]}`}
                        style={{ flex: `${counts[s.key]} 1 0`, minWidth: 3, backgroundColor: s.color }}
                    />
                ))}
            </div>
            <ul className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-x-8 gap-y-3 mt-5">
                {segments.map(s => (
                    <li key={s.key} className="flex items-center gap-2 text-sm text-text-muted">
                        <span className="w-3 h-3 rounded" style={{ backgroundColor: s.color }} aria-hidden="true" />
                        {s.label}
                        <strong className="text-text-main">{counts[s.key]}</strong>
                        <span>({percentLabel(counts[s.key], total)})</span>
                    </li>
                ))}
            </ul>
        </div>
    );
};

export default OrderStatusBar;
