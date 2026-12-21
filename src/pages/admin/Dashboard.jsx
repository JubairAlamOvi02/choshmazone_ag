import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../lib/supabaseClient';
import { TrendingUp, ShoppingBag, Clock, Glasses, Users, RefreshCcw, CheckCircle, XCircle, AlertTriangle } from 'lucide-react';
import { getOrderStatusInfo } from '../../lib/api/settings';

import {
    AreaChart, Area, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer
} from 'recharts';
import DashboardSkeleton from '../../components/ui/DashboardSkeleton';
import OrderTimes from '../../components/admin/OrderTimes';
import OrderStatusBar from '../../components/admin/OrderStatusBar';
import { countByStatus, isSale } from '../../lib/orderTimes';

const StatCard = ({ title, value, icon: Icon, bgColor, textColor }) => (
    <div className="bg-white p-4 md:p-6 rounded-2xl border border-border/50 shadow-sm hover:shadow-md transition-all duration-300">
        <div className="flex items-start justify-between mb-4">
            <div className={`p-3 rounded-xl ${bgColor}`}>
                <Icon size={24} className={textColor} />
            </div>
        </div>
        <h3 className="text-xs md:text-sm font-bold text-text-muted uppercase tracking-wider md:tracking-widest mb-1 font-outfit">{title}</h3>
        <p className="text-xl md:text-2xl font-bold text-text-main font-outfit">{value}</p>
    </div>
);

const Dashboard = () => {
    const [stats, setStats] = useState({
        totalSales: 0,
        ordersCount: 0,
        productsCount: 0,
        statusCounts: countByStatus([]),
        customersCount: 0
    });
    const [orders, setOrders] = useState([]);
    const [chartData, setChartData] = useState([]);
    const [loading, setLoading] = useState(true);
    const [isMounted, setIsMounted] = useState(false);

    useEffect(() => {
        setIsMounted(true);
        fetchStats();
    }, []);

    const fetchStats = async () => {
        try {
            setLoading(true);

            // 1. Fetch Orders and calculate Sales
            // (Supabase returns at most 1000 rows per request, so read page by page)
            const PAGE_SIZE = 1000;
            const allOrders = [];
            for (let from = 0; ; from += PAGE_SIZE) {
                const { data: page, error: ordersError } = await supabase
                    .from('orders')
                    .select('*')
                    .order('created_at', { ascending: true })
                    .order('id', { ascending: true })
                    .range(from, from + PAGE_SIZE - 1);

                if (ordersError) throw ordersError;
                allOrders.push(...page);
                if (page.length < PAGE_SIZE) break;
            }

            setOrders([...allOrders].reverse());

            // Fake, cancelled, returned and refunded orders never count as sales
            const salesOrders = allOrders.filter(isSale);
            const totalSales = salesOrders.reduce((sum, order) => sum + Number(order.total_amount), 0);

            // Process chart data (Last 7 days)
            const salesByDate = salesOrders.reduce((acc, order) => {
                const date = new Date(order.created_at).toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
                acc[date] = (acc[date] || 0) + Number(order.total_amount);
                return acc;
            }, {});

            const formattedChartData = Object.entries(salesByDate).map(([name, sales]) => ({
                name,
                sales
            })).slice(-7);

            setChartData(formattedChartData);

            // 2. Fetch Products count
            const { count: productsCount, error: productsError } = await supabase
                .from('products')
                .select('*', { count: 'exact', head: true });

            if (productsError) throw productsError;

            // 3. Fetch Customers count
            const { count: customersCount, error: customersError } = await supabase
                .from('profiles')
                .select('*', { count: 'exact', head: true });

            if (customersError) throw customersError;

            setStats({
                totalSales,
                ordersCount: allOrders.length,
                productsCount: productsCount || 0,
                statusCounts: countByStatus(allOrders),
                customersCount: customersCount || 0
            });

        } catch (error) {
            console.error('Error fetching dashboard stats:', error);
        } finally {
            setLoading(false);
        }
    };



    if (loading) {
        return <DashboardSkeleton />;
    }

    return (
        <div className="animate-in fade-in duration-700">
            <div className="flex flex-col md:flex-row md:items-center justify-between gap-6 mb-10">
                <div>
                    <h1 className="text-3xl font-bold text-text-main font-outfit uppercase tracking-tight">Dashboard Overview</h1>
                    <p className="text-text-muted font-outfit">Real-time business performance analytics.</p>
                </div>
                <button
                    onClick={fetchStats}
                    className="flex items-center gap-2 px-6 py-3 bg-white border border-border rounded-xl text-sm font-bold text-text-main hover:bg-gray-50 transition-all font-outfit uppercase tracking-widest shadow-sm"
                >
                    <RefreshCcw size={16} className={loading ? 'animate-spin' : ''} />
                    Refresh Stats
                </button>
            </div>

            <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 md:gap-6">
                <StatCard
                    title="Total Sales"
                    value={`৳${stats.totalSales.toLocaleString()}`}
                    icon={TrendingUp}
                    bgColor="bg-green-50"
                    textColor="text-green-600"
                />
                <StatCard
                    title="Total Orders"
                    value={stats.ordersCount}
                    icon={ShoppingBag}
                    bgColor="bg-indigo-50"
                    textColor="text-indigo-600"
                />
                <StatCard
                    title="Products"
                    value={stats.productsCount}
                    icon={Glasses}
                    bgColor="bg-sky-50"
                    textColor="text-sky-600"
                />
                <StatCard
                    title="Customers"
                    value={stats.customersCount}
                    icon={Users}
                    bgColor="bg-slate-50"
                    textColor="text-slate-600"
                />
                <StatCard
                    title="Pending"
                    value={stats.statusCounts.pending || 0}
                    icon={Clock}
                    bgColor="bg-amber-50"
                    textColor="text-amber-600"
                />
                <StatCard
                    title="Delivered"
                    value={stats.statusCounts.delivered || 0}
                    icon={CheckCircle}
                    bgColor="bg-emerald-50"
                    textColor="text-emerald-700"
                />
                <StatCard
                    title="Cancelled"
                    value={stats.statusCounts.cancelled || 0}
                    icon={XCircle}
                    bgColor="bg-red-50"
                    textColor="text-red-700"
                />
                <StatCard
                    title="Fake"
                    value={stats.statusCounts.fake || 0}
                    icon={AlertTriangle}
                    bgColor="bg-gray-100"
                    textColor="text-gray-700"
                />
            </div>

            <OrderStatusBar counts={stats.statusCounts} />

            <div className="mt-12 grid grid-cols-1 lg:grid-cols-[2fr_1.2fr] gap-8">
                {/* Sales Chart */}
                <div className="bg-white p-8 rounded-3xl border border-border/50 shadow-sm overflow-hidden h-full min-h-[400px]">
                    <div className="flex items-center justify-between mb-8">
                        <div>
                            <h3 className="text-lg font-bold text-text-main font-outfit uppercase tracking-tight">Sales Performance</h3>
                            <p className="text-xs text-text-muted font-outfit">Revenue trends for the last 7 active days</p>
                        </div>
                        <TrendingUp size={20} className="text-text-muted" />
                    </div>

                    <div className="h-[400px] w-full min-w-0" style={{ minHeight: '400px' }}>
                        {isMounted && chartData.length > 0 && (
                            <ResponsiveContainer width="100%" height={400} minWidth={0} minHeight={0} debounce={50}>
                                <AreaChart data={chartData}>
                                    <defs>
                                        <linearGradient id="colorSales" x1="0" y1="0" x2="0" y2="1">
                                            <stop offset="5%" stopColor="#d4af37" stopOpacity={0.3} />
                                            <stop offset="95%" stopColor="#d4af37" stopOpacity={0} />
                                        </linearGradient>
                                    </defs>
                                    <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f1f1f1" />
                                    <XAxis
                                        dataKey="name"
                                        axisLine={false}
                                        tickLine={false}
                                        tick={{ fontSize: 10, fill: '#666', fontWeight: 600 }}
                                        dy={10}
                                    />
                                    <YAxis
                                        axisLine={false}
                                        tickLine={false}
                                        tick={{ fontSize: 10, fill: '#666', fontWeight: 600 }}
                                        tickFormatter={(val) => `৳${val}`}
                                    />
                                    <Tooltip
                                        contentStyle={{ borderRadius: '12px', border: 'none', boxShadow: '0 10px 15px -3px rgba(0,0,0,0.1)', fontSize: '12px' }}
                                        formatter={(value) => [`৳${value}`, 'Revenue']}
                                    />
                                    <Area
                                        type="monotone"
                                        dataKey="sales"
                                        stroke="#d4af37"
                                        strokeWidth={3}
                                        fillOpacity={1}
                                        fill="url(#colorSales)"
                                    />
                                </AreaChart>
                            </ResponsiveContainer>
                        )}
                        {isMounted && chartData.length === 0 && (
                            <div className="h-full w-full flex items-center justify-center">
                                <div className="flex flex-col items-center gap-2 text-text-muted opacity-50">
                                    <ShoppingBag size={24} />
                                    <p className="font-outfit text-xs uppercase tracking-widest">No Sales Data</p>
                                </div>
                            </div>
                        )}
                    </div>
                </div>

                <div className="bg-white p-8 rounded-3xl border border-border/50 shadow-sm h-full flex flex-col">
                    <div className="flex items-center justify-between mb-8">
                        <h3 className="text-lg font-bold text-text-main font-outfit uppercase tracking-tight">Recent Orders</h3>
                        <Link to="/admin/orders" className="text-xs font-bold text-primary hover:text-secondary transition-colors uppercase tracking-widest font-outfit border-b border-primary/20 hover:border-secondary">View All</Link>
                    </div>

                    <div className="space-y-4 flex-1">
                        {orders.slice(0, 5).map(order => (
                            <Link 
                                to="/admin/orders"
                                key={order.id} 
                                className="flex items-center justify-between p-2.5 -mx-2.5 rounded-2xl hover:bg-gray-50 transition-colors group"
                            >
                                <div className="flex items-center gap-3">
                                    <div className="w-10 h-10 rounded-full bg-slate-50 flex items-center justify-center text-slate-400 group-hover:bg-primary/10 group-hover:text-primary transition-colors">
                                        <ShoppingBag size={18} />
                                    </div>
                                    <div>
                                        <p className="text-sm font-bold text-text-main font-outfit group-hover:text-primary transition-colors">#{order.id.slice(0, 8)}</p>
                                        <p className="text-[10px] text-text-muted font-outfit uppercase tracking-widest">{new Date(order.created_at).toLocaleDateString()}</p>
                                    </div>
                                </div>
                                <div className="text-right">
                                    <p className="text-sm font-bold text-primary font-outfit">৳{Number(order.total_amount).toLocaleString()}</p>
                                    {(() => {
                                        const sInfo = getOrderStatusInfo(order.status);
                                        return (
                                            <span 
                                                style={{ backgroundColor: sInfo.bgColor, color: sInfo.textColor }}
                                                className="text-[8px] font-bold uppercase tracking-widest px-2 py-0.5 rounded-full"
                                            >
                                                {sInfo.label}
                                            </span>
                                        );
                                    })()}
                                </div>
                            </Link>
                        ))}
                        {orders.length === 0 && !loading && (
                            <div className="text-center py-10">
                                <p className="text-text-muted text-sm font-outfit">No orders found yet.</p>
                            </div>
                        )}
                    </div>
                </div>
            </div>

            <OrderTimes orders={orders} />
        </div >
    );
};

export default Dashboard;
