import { useEffect, useState } from 'react';
import { Head, useForm } from '@inertiajs/react';
import {
    Mail,
    Lock,
    Cpu,
    Shield,
    ChevronRight,
    Database,
    Zap,
    CheckCircle,
    Eye,
    EyeOff
} from 'lucide-react';

const docItems = [
    { label: 'Surat Keterangan Domisili', kategori: 'Keterangan', conf: 97.3, icon: 'KD' },
    { label: 'Surat Pengantar SKCK', kategori: 'Pengantar', conf: 94.1, icon: 'SK' },
    { label: 'Surat Izin Usaha Mikro', kategori: 'Perizinan', conf: 91.8, icon: 'IU' },
    { label: 'Surat Permohonan Bantuan', kategori: 'Permohonan', conf: 88.5, icon: 'PB' },
];

const features = [
    { icon: Zap, label: 'NLP Processing', desc: 'Pemrosesan bahasa alami otomatis' },
    { icon: Database, label: 'TF-IDF Weighting', desc: 'Pembobotan frekuensi kata dokumen' },
    { icon: Shield, label: 'Cosine Similarity', desc: 'Penghitungan kemiripan semantik' },
];

export default function Login({ status, canResetPassword }) {
    const [showPw, setShowPw] = useState(false);

    const { data, setData, post, processing, errors, reset } = useForm({
        email: '',
        password: '',
        remember: false,
    });

    useEffect(() => {
        return () => {
            reset('password');
        };
    }, []);

    const submit = (e) => {
        e.preventDefault();
        post(route('login'));
    };

    return (
        <>
            <Head title="Login" />

            <div className="flex min-h-screen bg-gray-50">
                <div className="relative hidden w-[52%] flex-col overflow-hidden bg-[#111318] lg:flex">
                    <div
                        className="absolute inset-0 opacity-[0.04]"
                        style={{
                            backgroundImage: 'radial-gradient(circle, #ffffff 1px, transparent 1px)',
                            backgroundSize: '28px 28px',
                        }}
                    />

                    <div className="absolute left-1/4 top-1/3 h-64 w-64 rounded-full bg-white/5 blur-3xl" />
                    <div className="absolute bottom-1/4 right-1/3 h-48 w-48 rounded-full bg-white/5 blur-3xl" />

                    <div className="relative z-10 flex items-center gap-3 px-10 pt-9">
                        <div className="flex h-10 w-10 items-center justify-center rounded-2xl border border-white/15 bg-white/10">
                            <Cpu className="h-5 w-5 text-white" />
                        </div>
                        <div>
                            <p className="text-sm text-white">E-Arsip NLP</p>
                            <p className="text-[10px] text-white/35">Pemerintah Desa Campaka</p>
                        </div>
                    </div>

                    <div className="relative z-10 flex flex-1 flex-col justify-center px-10 py-8">
                        <div className="mb-8">
                            <div className="mb-5 inline-flex items-center gap-2 rounded-full border border-white/12 bg-white/10 px-3 py-1.5">
                                <div className="h-1.5 w-1.5 animate-pulse rounded-full bg-green-400" />
                                <span className="text-[11px] text-white/60">
                                    Sistem Aktif · NLP Engine Running
                                </span>
                            </div>

                            <h2 className="mb-3 text-[26px] font-semibold leading-tight text-white">
                                Klasifikasi Surat Otomatis
                                <br />
                                <span className="text-white/50">untuk Desa Digital</span>
                            </h2>

                            <p className="text-[13px] leading-relaxed text-white/40">
                                Sistem e-arsip berbasis NLP menggunakan metode TF-IDF dan Cosine Similarity
                                untuk mengklasifikasikan surat desa secara otomatis dan akurat.
                            </p>
                        </div>

                        <div className="mb-8 space-y-2.5">
                            {docItems.map((doc, i) => (
                                <div
                                    key={i}
                                    className="flex items-center gap-3.5 rounded-2xl border border-white/10 bg-white/5 p-3.5 transition hover:bg-white/10"
                                >
                                    <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-white/10">
                                        <span className="text-[9px] font-bold text-white/60">{doc.icon}</span>
                                    </div>

                                    <div className="min-w-0 flex-1">
                                        <p className="truncate text-[12px] text-white/75">{doc.label}</p>
                                        <div className="mt-1 flex items-center gap-2">
                                            <span className="rounded-full bg-white/10 px-2 py-0.5 text-[9px] text-white/50">
                                                {doc.kategori}
                                            </span>

                                            <div className="flex flex-1 items-center gap-1.5">
                                                <div className="h-1 flex-1 overflow-hidden rounded-full bg-white/10">
                                                    <div
                                                        className="h-full rounded-full bg-white/40"
                                                        style={{ width: `${doc.conf}%` }}
                                                    />
                                                </div>
                                                <span className="whitespace-nowrap text-[9px] text-white/40">
                                                    {doc.conf}%
                                                </span>
                                            </div>
                                        </div>
                                    </div>

                                    <CheckCircle className="h-4 w-4 shrink-0 text-green-400/70" />
                                </div>
                            ))}
                        </div>

                        <div className="space-y-2">
                            {features.map((feature, i) => {
                                const Icon = feature.icon;

                                return (
                                    <div key={i} className="flex items-center gap-3">
                                        <div className="flex h-7 w-7 shrink-0 items-center justify-center rounded-lg border border-white/10 bg-white/10">
                                            <Icon className="h-3.5 w-3.5 text-white/50" />
                                        </div>
                                        <div>
                                            <span className="text-[11px] text-white/70">{feature.label}</span>
                                            <span className="ml-2 text-[11px] text-white/30">
                                                — {feature.desc}
                                            </span>
                                        </div>
                                    </div>
                                );
                            })}
                        </div>
                    </div>

                    <div className="relative z-10 border-t border-white/10 px-10 py-5">
                        <p className="text-[10px] text-white/25">
                            © 2026 Sistem Informasi — Implementasi NLP Klasifikasi Surat Desa Campaka
                        </p>
                    </div>
                </div>

                <div className="flex flex-1 items-center justify-center bg-white px-8 py-10">
                    <div className="w-full max-w-sm">
                        <div className="mb-8 flex items-center gap-2.5 lg:hidden">
                            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-[#111318]">
                                <Cpu className="h-4 w-4 text-white" />
                            </div>
                            <div>
                                <p className="text-sm text-gray-800">E-Arsip NLP Desa Campaka</p>
                            </div>
                        </div>

                        <div className="mb-8">
                            <div className="mx-auto mb-6 flex h-14 w-14 items-center justify-center rounded-2xl bg-gray-100">
                                <Shield className="h-7 w-7 text-gray-500" />
                            </div>

                            <h1 className="mb-2 text-center text-[22px] font-semibold text-gray-900">
                                Masuk ke Sistem
                            </h1>

                            <p className="text-center text-sm leading-relaxed text-gray-400">
                                Sistem E-Arsip NLP Klasifikasi Surat
                                <br />
                                <span className="text-gray-500">Pemerintah Desa Campaka</span>
                            </p>
                        </div>

                        {status && (
                            <div className="mb-4 rounded-xl border border-emerald-200 bg-emerald-50 p-3 text-sm text-emerald-700">
                                {status}
                            </div>
                        )}

                        <form onSubmit={submit} className="space-y-4">
                            <div>
                                <label className="mb-1.5 block text-[12px] text-gray-600">
                                    Email / Username <span className="text-red-400">*</span>
                                </label>

                                <div className="relative">
                                    <div className="absolute left-3.5 top-1/2 -translate-y-1/2 text-gray-400">
                                        <Mail className="h-4 w-4" />
                                    </div>

                                    <input
                                        type="email"
                                        value={data.email}
                                        onChange={(e) => setData('email', e.target.value)}
                                        placeholder="superadmin@campaka.desa.id"
                                        className="h-11 w-full rounded-xl border border-gray-200 bg-gray-50 pl-10 pr-4 text-[13px] text-gray-700 outline-none transition-all placeholder:text-gray-300 focus:border-gray-500 focus:bg-white"
                                        autoComplete="username"
                                        autoFocus
                                    />
                                </div>

                                {errors.email && (
                                    <p className="mt-1 text-xs text-red-500">{errors.email}</p>
                                )}
                            </div>

                            <div>
                                <label className="mb-1.5 block text-[12px] text-gray-600">
                                    Password <span className="text-red-400">*</span>
                                </label>

                                <div className="relative">
                                    <div className="absolute left-3.5 top-1/2 -translate-y-1/2">
                                        <Lock className="h-4 w-4 text-gray-400" />
                                    </div>

                                    <input
                                        type={showPw ? 'text' : 'password'}
                                        value={data.password}
                                        onChange={(e) => setData('password', e.target.value)}
                                        placeholder="Masukkan password"
                                        className="h-11 w-full rounded-xl border border-gray-200 bg-gray-50 pl-10 pr-10 text-[13px] text-gray-700 outline-none transition-all placeholder:text-gray-300 focus:border-gray-500 focus:bg-white"
                                        autoComplete="current-password"
                                    />

                                    <button
                                        type="button"
                                        onClick={() => setShowPw(!showPw)}
                                        className="absolute right-3.5 top-1/2 -translate-y-1/2 text-gray-400 transition hover:text-gray-600"
                                    >
                                        {showPw ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                                    </button>
                                </div>

                                {errors.password && (
                                    <p className="mt-1 text-xs text-red-500">{errors.password}</p>
                                )}
                            </div>

                            <div className="flex items-center justify-between">
                                <label className="group flex cursor-pointer items-center gap-2">
                                    <input
                                        type="checkbox"
                                        checked={data.remember}
                                        onChange={(e) => setData('remember', e.target.checked)}
                                        className="rounded border-gray-300 text-gray-800 shadow-sm focus:ring-gray-800"
                                    />

                                    <span className="text-[12px] text-gray-500 transition group-hover:text-gray-700">
                                        Ingat saya
                                    </span>
                                </label>

                                {canResetPassword && (
                                    <a
                                        href={route('password.request')}
                                        className="text-[12px] text-gray-500 transition hover:text-gray-800"
                                    >
                                        Lupa password?
                                    </a>
                                )}
                            </div>

                            <button
                                type="submit"
                                disabled={processing}
                                className="flex h-11 w-full items-center justify-center gap-2 rounded-xl bg-[#111318] text-[13px] text-white transition-all hover:bg-gray-800 active:scale-[0.98] disabled:opacity-60"
                            >
                                {processing ? (
                                    <>
                                        <div className="h-4 w-4 animate-spin rounded-full border-2 border-white/25 border-t-white" />
                                        Memverifikasi akses...
                                    </>
                                ) : (
                                    <>
                                        Masuk ke Sistem
                                        <ChevronRight className="h-4 w-4" />
                                    </>
                                )}
                            </button>
                        </form>

                        <div className="mt-5 rounded-2xl border border-gray-200 bg-gray-50 p-4">
                            <p className="mb-2.5 text-[11px] font-medium text-gray-500">
                                Akun Demo:
                            </p>

                            <div className="space-y-1">
                                {[
                                    { role: 'Superadmin', email: 'superadmin@campaka.desa.id', pw: 'password' },
                                    { role: 'Admin', email: 'admin@campaka.desa.id', pw: 'password' },
                                    { role: 'Staff', email: 'staff@campaka.desa.id', pw: 'password' },
                                ].map((acc, i) => (
                                    <div key={i} className="flex items-center justify-between gap-3">
                                        <span className="text-[10px] text-gray-500">{acc.role}</span>
                                        <span className="font-mono text-[10px] text-gray-400">
                                            {acc.email} / {acc.pw}
                                        </span>
                                    </div>
                                ))}
                            </div>
                        </div>

                        <div className="mt-4 flex gap-2.5 rounded-xl border border-amber-200 bg-amber-50 p-3.5">
                            <Shield className="mt-0.5 h-4 w-4 shrink-0 text-amber-500" />
                            <p className="text-[10px] leading-relaxed text-amber-700">
                                Sistem ini hanya untuk aparatur Desa Campaka yang berwenang.
                                Setiap akses dicatat dan dipantau oleh sistem.
                            </p>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
}
