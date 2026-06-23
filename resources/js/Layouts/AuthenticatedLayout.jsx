import { useState } from 'react';
import { usePage } from '@inertiajs/react';
import Sidebar from '@/Components/App/Sidebar';
import TopNavbar from '@/Components/App/TopNavbar';
export default function AuthenticatedLayout({children,title='Dashboard'}){const {auth,flash}=usePage().props; const user=auth?.user||{name:'User',email:'-',role:'Staff'}; const [open,setOpen]=useState(false); return <div className="min-h-screen bg-gray-50"><Sidebar open={open} setOpen={setOpen} user={user}/><div className="lg:pl-64"><TopNavbar title={title} setOpen={setOpen} user={user}/>{flash?.success&&<div className="mx-6 mt-4 rounded-xl border border-green-200 bg-green-50 px-4 py-3 text-sm text-green-700">{flash.success}</div>}{flash?.error&&<div className="mx-6 mt-4 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">{flash.error}</div>}<main>{children}</main></div></div>}
