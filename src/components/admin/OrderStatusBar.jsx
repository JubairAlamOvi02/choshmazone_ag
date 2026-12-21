import React from 'react';

const SEGMENTS = [
    { key: 'pending', label: 'Pending', color: '#e0a100' },
    { key: 'delivered', label: 'Delivered', color: '#0b8a5c' },
    { key: 'cancelled', label: 'Cancelled', color: '#c62828' },
    { key: 'fake', label: 'Fake', color: '#4b5563' },
    { key: 'other', label: 'Other', color: '#a9b4c2' } // confirmed, shipped, returned...
];

const percentLabel = (count, total) => {
    const percent = (count / total) * 100;
    return percent > 0 && percent < 1 ? '<1%' : `${Math.round(percent)}%`;
};

// One bar split by order status. `counts` comes from countByStatus().
const OrderStatusBar = ({ counts }) => {
    const total = SEGMENTS.reduce((sum, s) => sum + (counts[s.key] || 0), 0);
    if (total === 0) return null;
    const segments = SEGMENTS.filter(s => s.key !== 'other' || counts.other > 0);

    return (
        <div className="mt-6 bg-white p-6 rounded-2xl border border-border/50 shadow-sm font-outfit">
            <div className="flex flex-wrap items-baseline justify-between gap-2 mb-4">
                <h3 className="text-lg font-bold text-text-main">Orders by status</h3>
                <span className="text-sm text-text-muted">{total} {total === 1 ? 'order' : 'orders'}</span>
            </div>
            <div className="flex gap-0.5 h-5 rounded-md overflow-hidden" aria-hidden="true">
                {segments.filter(s => counts[s.key] > 0).map(s => (
                    <div
                        key={s.key}
                        title={`${s.label}: ${counts[s.key]}`}
                        style={{ flex: `${counts[s.key]} 1 0`, minWidth: 3, backgroundColor: s.color }}
                    />
                ))}
            </div>
            <ul className="flex flex-wrap gap-x-8 gap-y-3 mt-4">
                {segments.map(s => (
                    <li key={s.key} className="flex items-center gap-2 text-sm text-text-muted">
                        <span className="w-3 h-3 rounded" style={{ backgroundColor: s.color }} aria-hidden="true" />
                        {s.label}
                        <strong className="text-text-main">{percentLabel(counts[s.key] || 0, total)}</strong>
                    </li>
                ))}
            </ul>
        </div>
    );
};

export default OrderStatusBar;
