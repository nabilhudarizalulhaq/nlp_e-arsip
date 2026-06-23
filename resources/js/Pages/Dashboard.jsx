import { useState } from 'react';
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { Link, router, usePage } from '@inertiajs/react';
import {
    Mail, Send, Archive, Cpu, TrendingUp, TrendingDown,
    Clock, CheckCircle, AlertCircle, ChevronRight,
    FileText, Activity, Zap
} from 'lucide-react';
import {
    AreaChart, Area, BarChart, Bar, XAxis, YAxis, CartesianGrid,
    Tooltip, ResponsiveContainer, PieChart, Pie, Cell
} from 'recharts';

const pieColors = ['#1F2937', '#4B5563', '#9CA3AF', '#D1D5DB', '#F3F4F6'];

function CustomTooltip({ active, payload, label }) {
    if (active && payload && payload.length) {
        return (
            <div className="rounded-xl border border-gray-200 bg-white px-3 py-2.5 shadow-lg">
                <p className="mb-1.5 text-[10px] text-gray-500">{label}</p>
                {payload.map((p) => (
                    <div key={p.dataKey || p.name} className="flex items-center gap-2">
                        <div className="h-2 w-2 rounded-full" style={{ backgroundColor: p.color }} />
                        <span className="text-[11px] text-gray-700">
                            {p.name}: <b>{p.value}</b>
                        </span>
                    </div>
                ))}
            </div>
        );
    }

    return null;
}

export default function Dashboard({
    period = '7D',
    role = 'staff',
    stats = {},
    areaData = [],
    barData = [],
    pieData = [],
    recentItems = [],
}) {
    const { auth } = usePage().props;
    const user = auth?.user || {};
    const [chartPeriod, setChartPeriod] = useState(period);

    const rawRole = role || user.role || 'staff';
    const currentRole = String(rawRole).toLowerCase().replace('super_admin', 'superadmin').replace('super admin', 'superadmin');
    const canAdmin = ['superadmin', 'admin'].includes(currentRole);

    const changePeriod = (p) => {
        setChartPeriod(p);
        router.get(route('dashboard'), { period: p }, {
            preserveScroll: true,
            preserveState: true,
        });
    };
    

    const statCards = [
        {
            label: 'Surat Masuk',
            value: stats.surat_masuk ?? 0,
            delta: '+ bulan ini',
            up: true,
            icon: Mail,
            pct: Math.min(stats.surat_masuk ?? 0, 100),
        },
        {
            label: 'Surat Keluar',
            value: stats.surat_keluar ?? 0,
            delta: '+ bulan ini',
            up: true,
            icon: Send,
            pct: Math.min(stats.surat_keluar ?? 0, 100),
        },
        {
            label: 'Arsip Digital',
            value: stats.arsip_digital ?? 0,
            delta: '+ data tersimpan',
            up: true,
            icon: Archive,
            pct: 91,
        },
        {
            label: currentRole === 'superadmin' ? 'Total User' : 'Total Klasifikasi NLP',
            value: currentRole === 'superadmin'
                ? stats.total_user ?? 0
                : stats.total_klasifikasi ?? 0,
            delta: `${stats.avg_confidence ?? 0}% akurasi`,
            up: true,
            icon: Cpu,
            pct: Math.min(stats.avg_confidence ?? 0, 100),
        },
    ];

    return (
        <AuthenticatedLayout title="Dashboard">
            <div className="space-y-5 p-6">
                <div className="relative flex items-center justify-between overflow-hidden rounded-2xl bg-[#111318] p-5">
                    <div
                        className="absolute inset-0 opacity-[0.03]"
                        style={{
                            backgroundImage: 'radial-gradient(circle, #fff 1px, transparent 1px)',
                            backgroundSize: '24px 24px',
                        }}
                    />

                    <div className="relative z-10">
                        <p className="mb-0.5 text-[12px] text-white/50">
                            {new Date().toLocaleDateString('id-ID', {
                                weekday: 'long',
                                day: 'numeric',
                                month: 'long',
                                year: 'numeric',
                            })}
                        </p>

                        <h2 className="mb-1 text-[18px] font-semibold text-white">
                            Selamat Datang, {user.name || 'Admin Desa'} 👋
                        </h2>

                        <p className="text-[12px] text-white/40">
                            Ada <span className="text-white/70">{stats.surat_masuk ?? 0} surat masuk</span> dan{' '}
                            <span className="text-white/70">{stats.review_manual ?? 0} review manual</span> yang perlu dipantau.
                        </p>
                    </div>

                    <div className="relative z-10 hidden items-center gap-2.5 lg:flex">
                        <Link
                            href={route('surat.create')}
                            className="flex h-9 items-center gap-2 rounded-xl bg-gray-900 px-3.5 text-[12px] text-white transition hover:opacity-90"
                        >
                            <Mail className="h-3.5 w-3.5" />
                            Tambah Surat Baru
                        </Link>

                        {canAdmin && (
                            <Link
                                href={route('arsip.index')}
                                className="flex h-9 items-center gap-2 rounded-xl bg-gray-100 px-3.5 text-[12px] text-gray-700 transition hover:opacity-90"
                            >
                                <Archive className="h-3.5 w-3.5" />
                                Lihat Arsip Digital
                            </Link>
                        )}

                        {canAdmin && (
                            <Link
                                href={route('laporan.index')}
                                className="flex h-9 items-center gap-2 rounded-xl bg-gray-100 px-3.5 text-[12px] text-gray-700 transition hover:opacity-90"
                            >
                                <Zap className="h-3.5 w-3.5" />
                                Buka Laporan
                            </Link>
                        )}
                    </div>
                </div>

                <div className="grid grid-cols-2 gap-4 xl:grid-cols-4">
                    {statCards.map((card, i) => {
                        const Icon = card.icon;

                        return (
                            <div
                                key={i}
                                className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm transition hover:shadow-md"
                            >
                                <div className="mb-4 flex items-center justify-between">
                                    <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gray-100">
                                        <Icon className="h-5 w-5 text-gray-600" />
                                    </div>

                                    <div
                                        className={`flex items-center gap-1 rounded-lg px-2 py-0.5 text-[10px] ${
                                            card.up ? 'bg-green-50 text-green-700' : 'bg-red-50 text-red-600'
                                        }`}
                                    >
                                        {card.up ? <TrendingUp className="h-3 w-3" /> : <TrendingDown className="h-3 w-3" />}
                                        {card.up ? '+4.8%' : '-2.1%'}
                                    </div>
                                </div>

                                <p className="mb-0.5 text-[26px] font-bold leading-none tabular-nums text-gray-900">
                                    {card.value}
                                </p>

                                <p className="mt-1.5 text-[12px] text-gray-500">{card.label}</p>
                                <p className="mt-0.5 text-[10px] text-gray-400">{card.delta}</p>

                                <div className="mt-3.5 h-1 overflow-hidden rounded-full bg-gray-100">
                                    <div
                                        className="h-full rounded-full bg-gradient-to-r from-gray-400 to-gray-700"
                                        style={{ width: `${card.pct}%` }}
                                    />
                                </div>
                            </div>
                        );
                    })}
                </div>

                <div className="grid grid-cols-1 gap-4 xl:grid-cols-3">
                    <div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm xl:col-span-2">
                        <div className="mb-5 flex items-center justify-between">
                            <div>
                                <h3 className="text-[14px] font-semibold text-gray-800">
                                    Aktivitas Surat Harian
                                </h3>
                                <p className="mt-0.5 text-[11px] text-gray-400">
                                    Pergerakan surat masuk & keluar
                                </p>
                            </div>

                            <div className="flex items-center gap-1 rounded-xl bg-gray-100 p-1">
                                {['7D', '14D', '1B'].map((p) => (
                                    <button
                                        key={p}
                                        onClick={() => changePeriod(p)}
                                        className={`h-7 rounded-lg px-2.5 text-[11px] transition ${
                                            chartPeriod === p
                                                ? 'bg-white text-gray-800 shadow-sm'
                                                : 'text-gray-500'
                                        }`}
                                    >
                                        {p}
                                    </button>
                                ))}
                            </div>
                        </div>

                        <div className="mb-4 flex items-center gap-4">
                            {[
                                { label: 'Masuk', color: '#1F2937' },
                                { label: 'Keluar', color: '#9CA3AF' },
                            ].map((item) => (
                                <div key={item.label} className="flex items-center gap-1.5">
                                    <div
                                        className="h-1.5 w-3 rounded-full"
                                        style={{ backgroundColor: item.color }}
                                    />
                                    <span className="text-[11px] text-gray-500">{item.label}</span>
                                </div>
                            ))}
                        </div>

                        <ResponsiveContainer width="100%" height={185}>
                            <AreaChart data={areaData} margin={{ top: 5, right: 5, left: -25, bottom: 0 }}>
                                <defs>
                                    <linearGradient id="g1" x1="0" y1="0" x2="0" y2="1">
                                        <stop offset="5%" stopColor="#1F2937" stopOpacity={0.12} />
                                        <stop offset="95%" stopColor="#1F2937" stopOpacity={0} />
                                    </linearGradient>
                                    <linearGradient id="g2" x1="0" y1="0" x2="0" y2="1">
                                        <stop offset="5%" stopColor="#9CA3AF" stopOpacity={0.12} />
                                        <stop offset="95%" stopColor="#9CA3AF" stopOpacity={0} />
                                    </linearGradient>
                                </defs>

                                <CartesianGrid strokeDasharray="3 3" stroke="#F3F4F6" vertical={false} />
                                <XAxis dataKey="d" tick={{ fontSize: 10, fill: '#9CA3AF' }} axisLine={false} tickLine={false} />
                                <YAxis tick={{ fontSize: 10, fill: '#9CA3AF' }} axisLine={false} tickLine={false} />
                                <Tooltip content={<CustomTooltip />} />
                                <Area type="monotone" dataKey="masuk" name="Masuk" stroke="#1F2937" strokeWidth={2} fill="url(#g1)" dot={false} />
                                <Area type="monotone" dataKey="keluar" name="Keluar" stroke="#9CA3AF" strokeWidth={2} fill="url(#g2)" dot={false} />
                            </AreaChart>
                        </ResponsiveContainer>
                    </div>

                    <div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm">
                        <h3 className="mb-0.5 text-[14px] font-semibold text-gray-800">
                            Kategori Surat
                        </h3>
                        <p className="mb-3 text-[11px] text-gray-400">
                            Distribusi klasifikasi NLP
                        </p>

                        <ResponsiveContainer width="100%" height={145}>
                            <PieChart>
                                <Pie
                                    data={pieData}
                                    cx="50%"
                                    cy="50%"
                                    innerRadius={45}
                                    outerRadius={65}
                                    dataKey="value"
                                    nameKey="name"
                                    strokeWidth={3}
                                    stroke="#fff"
                                >
                                    {pieData.map((_, i) => (
                                        <Cell key={i} fill={pieColors[i % pieColors.length]} />
                                    ))}
                                </Pie>
                                <Tooltip />
                            </PieChart>
                        </ResponsiveContainer>

                        <div className="mt-1 space-y-1.5">
                            {pieData.map((item, i) => (
                                <div key={item.name} className="flex items-center justify-between">
                                    <div className="flex items-center gap-2">
                                        <div
                                            className="h-2 w-2 shrink-0 rounded-sm"
                                            style={{ backgroundColor: pieColors[i % pieColors.length] }}
                                        />
                                        <span className="text-[11px] text-gray-600">{item.name}</span>
                                    </div>

                                    <div className="flex items-center gap-2">
                                        <div className="h-1 w-14 overflow-hidden rounded-full bg-gray-100">
                                            <div
                                                className="h-full rounded-full"
                                                style={{
                                                    width: `${Math.min(item.value, 100)}%`,
                                                    backgroundColor: pieColors[i % pieColors.length],
                                                }}
                                            />
                                        </div>
                                        <span className="w-6 text-right text-[11px] font-medium text-gray-700">
                                            {item.value}
                                        </span>
                                    </div>
                                </div>
                            ))}
                        </div>
                    </div>
                </div>

                <div className="grid grid-cols-1 gap-4 xl:grid-cols-3">
                    <div className="overflow-hidden rounded-2xl border border-gray-100 bg-white shadow-sm xl:col-span-2">
                        <div className="flex items-center justify-between border-b border-gray-100 px-5 py-4">
                            <div className="flex items-center gap-2">
                                <Activity className="h-4 w-4 text-gray-400" />
                                <h3 className="text-[14px] font-semibold text-gray-800">
                                    Riwayat Klasifikasi Terbaru
                                </h3>
                            </div>

                            <Link
                                href={route('surat.index')}
                                className="flex items-center gap-1 text-[11px] text-blue-500 transition hover:text-blue-700"
                            >
                                Lihat semua <ChevronRight className="h-3.5 w-3.5" />
                            </Link>
                        </div>

                        <div className="divide-y divide-gray-50/80">
                            {recentItems.map((item, i) => (
                                <Link
                                    href={route('surat.show', item.surat_id)}
                                    key={i}
                                    className="group flex cursor-pointer items-center gap-4 px-5 py-3.5 transition hover:bg-gray-50/50"
                                >
                                    <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-gray-100">
                                        <FileText className="h-4 w-4 text-gray-400" />
                                    </div>

                                    <div className="min-w-0 flex-1">
                                        <div className="flex items-center gap-2">
                                            <span className="text-[13px] text-gray-800">{item.nama}</span>
                                            <span className="rounded bg-gray-100 px-1.5 py-0.5 text-[9px] text-gray-500">
                                                {item.id}
                                            </span>
                                        </div>
                                        <p className="mt-0.5 text-[11px] text-gray-400">
                                            Kategori: {item.kat}
                                        </p>
                                    </div>

                                    <div className="shrink-0 space-y-0.5 text-right">
                                        <div className="flex items-center justify-end gap-1.5">
                                            {item.status === 'ok' ? (
                                                <CheckCircle className="h-3.5 w-3.5 text-green-500" />
                                            ) : (
                                                <AlertCircle className="h-3.5 w-3.5 text-yellow-500" />
                                            )}

                                            <span
                                                className={item.status === 'ok' ? 'text-green-600' : 'text-yellow-600'}
                                                style={{ fontSize: '11px' }}
                                            >
                                                {item.status === 'ok' ? 'Terklasifikasi' : 'Review'}
                                            </span>
                                        </div>

                                        <div className="flex items-center justify-end gap-1">
                                            <div className="h-1.5 w-10 overflow-hidden rounded-full bg-gray-100">
                                                <div
                                                    className={`h-full rounded-full ${
                                                        item.conf >= 90
                                                            ? 'bg-gray-700'
                                                            : item.conf >= 80
                                                                ? 'bg-gray-500'
                                                                : 'bg-yellow-400'
                                                    }`}
                                                    style={{ width: `${item.conf}%` }}
                                                />
                                            </div>

                                            <span className="tabular-nums text-[11px] font-medium text-gray-700">
                                                {item.conf}%
                                            </span>
                                        </div>

                                        <p className="flex items-center justify-end gap-0.5 text-[10px] text-gray-300">
                                            <Clock className="h-3 w-3" />
                                            {item.time}
                                        </p>
                                    </div>
                                </Link>
                            ))}
                        </div>
                    </div>

                    <div className="space-y-3">
                        <div className="rounded-2xl border border-gray-100 bg-white p-4 shadow-sm">
                            <h3 className="mb-0.5 text-[13px] font-semibold text-gray-800">
                                Surat per Bulan
                            </h3>
                            <p className="mb-3 text-[10px] text-gray-400">
                                Trend volume surat
                            </p>

                            <ResponsiveContainer width="100%" height={90}>
                                <BarChart data={barData} margin={{ top: 0, right: 0, left: -30, bottom: 0 }}>
                                    <XAxis dataKey="bulan" tick={{ fontSize: 9, fill: '#9CA3AF' }} axisLine={false} tickLine={false} />
                                    <Tooltip />
                                    <Bar dataKey="val" fill="#1F2937" radius={[3, 3, 0, 0]} maxBarSize={18} />
                                </BarChart>
                            </ResponsiveContainer>
                        </div>

                        <div className="space-y-3.5 rounded-2xl border border-gray-100 bg-white p-4 shadow-sm">
                            <h3 className="text-[13px] font-semibold text-gray-800">
                                Metrik NLP
                            </h3>

                            {[
                                {
                                    label: 'Rata-rata Confidence',
                                    value: `${stats.avg_confidence ?? 0}%`,
                                    bar: stats.avg_confidence ?? 0,
                                    color: 'bg-gray-800',
                                },
                                {
                                    label: 'Auto-Classified',
                                    value: `${stats.auto_classified_percent ?? 0}%`,
                                    bar: stats.auto_classified_percent ?? 0,
                                    color: 'bg-gray-600',
                                },
                                {
                                    label: 'Threshold ≥ 75%',
                                    value: `${stats.threshold_percent ?? 0}%`,
                                    bar: stats.threshold_percent ?? 0,
                                    color: 'bg-gray-400',
                                },
                            ].map((item, i) => (
                                <div key={i}>
                                    <div className="mb-1.5 flex justify-between">
                                        <span className="text-[11px] text-gray-500">{item.label}</span>
                                        <span className="text-[11px] font-semibold text-gray-800">{item.value}</span>
                                    </div>

                                    <div className="h-1.5 overflow-hidden rounded-full bg-gray-100">
                                        <div
                                            className={`h-full rounded-full ${item.color}`}
                                            style={{ width: `${Math.min(item.bar, 100)}%` }}
                                        />
                                    </div>
                                </div>
                            ))}
                        </div>
                    </div>
                </div>
            </div>
        </AuthenticatedLayout>
    );
}
