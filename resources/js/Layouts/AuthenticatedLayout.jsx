import { useState } from 'react';
import { usePage } from '@inertiajs/react';
import Sidebar from '@/Components/App/Sidebar';
import TopNavbar from '@/Components/App/TopNavbar';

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

export default function AuthenticatedLayout({ children, title = 'Dashboard' }) {
    const page = usePage();
    const props = page.props || {};

    const pageRole = props.role || 'staff';
    const authUser = props.auth?.user || null;

    const user = authUser
        ? {
              ...authUser,
              role: normalizeRole(authUser.role),
              role_label: authUser.role_label || roleLabel(authUser.role),
          }
        : {
              name:
                  pageRole === 'superadmin'
                      ? 'Super Admin'
                      : pageRole === 'admin'
                          ? 'Admin Desa'
                          : 'Staff Desa',
              email: '-',
              role: normalizeRole(pageRole),
              role_label: roleLabel(pageRole),
          };

    const [open, setOpen] = useState(false);

    // console.log('LAYOUT PROPS:', props);
    // console.log('LAYOUT USER FINAL:', user);

    return (
        <div className="min-h-screen bg-gray-50">
            <Sidebar open={open} setOpen={setOpen} user={user} />

            <div className="lg:pl-64">
                <TopNavbar title={title} setOpen={setOpen} user={user} />

                {props.flash?.success && (
                    <div className="mx-6 mt-4 rounded-xl border border-green-200 bg-green-50 px-4 py-3 text-sm text-green-700">
                        {props.flash.success}
                    </div>
                )}

                {props.flash?.error && (
                    <div className="mx-6 mt-4 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
                        {props.flash.error}
                    </div>
                )}

                <main>{children}</main>
            </div>
        </div>
    );
}