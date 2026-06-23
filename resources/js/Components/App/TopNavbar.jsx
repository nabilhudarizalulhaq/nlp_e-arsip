import { useEffect } from 'react';
import { Link, usePage } from '@inertiajs/react';
import {
    Search,
    Bell,
    Menu,
    LogOut,
    User,
    ShieldCheck,
    Archive,
    BarChart3,
    Users,
    PlusCircle,
} from 'lucide-react';

function normalizeRole(role) {
    return String(role || 'staff')
        .toLowerCase()
        .replace('super_admin', 'superadmin')
        .replace('super admin', 'superadmin');
}

function roleLabel(role) {
    const normalized = normalizeRole(role);

    if (normalized === 'superadmin') return 'Superadmin';
    if (normalized === 'admin') return 'Admin';

    return 'Staff';
}

export default function TopNavbar({
    title = 'Dashboard',
    setOpen,
    user,
}) {
    const { url } = usePage();

    const currentRole = normalizeRole(user?.role);
    const currentRoleLabel = user?.role_label || roleLabel(currentRole);

    const canAdmin = ['superadmin', 'admin'].includes(currentRole);
    const isSuperadmin = currentRole === 'superadmin';

    useEffect(() => {
        // console.log('NAVBAR USER:', user);
        // console.log('ROLE:', user?.role);
        // console.log('ROLE LABEL:', user?.role_label);
        // console.log('CURRENT ROLE:', currentRole);
        // console.log('IS SUPERADMIN:', isSuperadmin);
    }, [user, currentRole, isSuperadmin]);

    const subtitle = {
        superadmin: 'Akses penuh sistem',
        admin: 'Kelola surat, arsip, dan laporan',
        staff: 'Input dan proses surat',
    }[currentRole] || 'Input dan proses surat';

    return (
        <header className="sticky top-0 z-30 border-b border-gray-100 bg-white/95 backdrop-blur">
            <div className="flex h-16 items-center justify-between px-4 md:px-6">
                <div className="flex items-center gap-3">
                    <button
                        onClick={() => setOpen?.(true)}
                        className="rounded-xl border border-gray-200 p-2 lg:hidden"
                    >
                        <Menu size={18} />
                    </button>

                    <div>
                        <div className="flex items-center gap-1.5 text-[10px] text-gray-400">
                            <span>E-Arsip NLP</span>
                            <span>/</span>
                            <span className="text-gray-700">{title}</span>
                        </div>

                        <div className="flex items-center gap-2">
                            <h1 className="text-[18px] font-semibold text-gray-900">
                                {title}
                            </h1>

                            <span
                                className={`rounded-full px-2.5 py-0.5 text-[10px] font-semibold ${
                                    currentRole === 'superadmin'
                                        ? 'bg-purple-50 text-purple-700'
                                        : currentRole === 'admin'
                                            ? 'bg-blue-50 text-blue-700'
                                            : 'bg-green-50 text-green-700'
                                }`}
                            >
                                {currentRoleLabel}
                            </span>
                        </div>
                    </div>
                </div>

                <div className="hidden w-80 items-center gap-2 rounded-xl border border-gray-200 bg-gray-50 px-3 py-2 xl:flex">
                    <Search className="h-4 w-4 text-gray-400" />
                    <input
                        className="w-full bg-transparent text-[12px] outline-none"
                        placeholder={
                            isSuperadmin
                                ? 'Cari surat, arsip, pengguna...'
                                : canAdmin
                                    ? 'Cari surat, arsip, laporan...'
                                    : 'Cari surat saya...'
                        }
                    />
                </div>

                <div className="hidden items-center gap-2 lg:flex">
                    <Link
                        href={route('surat.create')}
                        className="flex items-center gap-1.5 rounded-xl bg-[#111318] px-3 py-2 text-[12px] text-white"
                    >
                        <PlusCircle size={15} />
                        Tambah Surat
                    </Link>

                    {canAdmin && (
                        <Link
                            href={route('arsip.index')}
                            className="flex items-center gap-1.5 rounded-xl bg-gray-100 px-3 py-2 text-[12px] text-gray-700"
                        >
                            <Archive size={15} />
                            Arsip
                        </Link>
                    )}

                    {canAdmin && (
                        <Link
                            href={route('laporan.index')}
                            className="flex items-center gap-1.5 rounded-xl bg-gray-100 px-3 py-2 text-[12px] text-gray-700"
                        >
                            <BarChart3 size={15} />
                            Laporan
                        </Link>
                    )}

                    {isSuperadmin && (
                        <Link
                            href={route('users.index')}
                            className="flex items-center gap-1.5 rounded-xl bg-gray-100 px-3 py-2 text-[12px] text-gray-700"
                        >
                            <Users size={15} />
                            Users
                        </Link>
                    )}
                </div>

                <div className="flex items-center gap-2">
                    <button className="relative rounded-xl border border-gray-200 p-2.5">
                        <Bell size={17} />
                        <span className="absolute right-2 top-2 h-2 w-2 rounded-full bg-red-500" />
                    </button>

                    <div className="hidden items-center gap-2 rounded-xl border border-gray-200 px-3 py-2 md:flex">
                        <div className="rounded-lg bg-gray-100 p-1.5">
                            {isSuperadmin ? (
                                <ShieldCheck className="h-4 w-4 text-purple-600" />
                            ) : (
                                <User className="h-4 w-4 text-gray-500" />
                            )}
                        </div>

                        <div>
                            <p className="text-[12px] font-semibold text-gray-800">
                                {user?.name || 'User'}
                            </p>

                            <p className="text-[10px] text-gray-400">
                                {currentRoleLabel} · {subtitle}
                            </p>
                        </div>
                    </div>

                    <Link
                        href={route('logout')}
                        method="post"
                        as="button"
                        className="rounded-xl bg-[#111318] p-2.5 text-white"
                    >
                        <LogOut size={17} />
                    </Link>
                </div>
            </div>
        </header>
    );
}