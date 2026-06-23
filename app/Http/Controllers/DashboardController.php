<?php

namespace App\Http\Controllers;

use App\Models\ActivityLog;
use App\Models\Surat;
use App\Models\User;
use Illuminate\Http\Request;
use Inertia\Inertia;

class DashboardController extends Controller
{
    public function index(Request $request)
    {
        $user = auth()->user();
        $role = strtolower($user->role);

        $period = $request->get('period', '7D');

        $days = match ($period) {
            '14D' => 14,
            '1B' => 30,
            default => 7,
        };

        $base = Surat::query();

        if ($role === 'staff') {
            $base->where('user_id', $user->id);
        }

        $totalSurat = (clone $base)->count();
        $terklasifikasi = (clone $base)->where('status_klasifikasi', 'Terklasifikasi')->count();
        $review = (clone $base)->where('status_klasifikasi', 'Review Manual')->count();
        $avgConfidence = round((clone $base)->avg('confidence_score') ?? 0, 2);

        return Inertia::render('Dashboard', [
            'period' => $period,
            'role' => $role,

            'stats' => [
                'surat_masuk' => (clone $base)->where('jenis_surat', 'Masuk')->count(),
                'surat_keluar' => (clone $base)->where('jenis_surat', 'Keluar')->count(),
                'arsip_digital' => $totalSurat,
                'total_klasifikasi' => $terklasifikasi,
                'review_manual' => $review,
                'avg_confidence' => $avgConfidence,
                'auto_classified_percent' => $totalSurat > 0 ? round(($terklasifikasi / $totalSurat) * 100, 2) : 0,
                'threshold_percent' => $totalSurat > 0 ? round(((clone $base)->where('confidence_score', '>=', 75)->count() / $totalSurat) * 100, 2) : 0,
                'total_user' => $role === 'superadmin' ? User::count() : 0,
            ],

            'areaData' => (clone $base)
                ->selectRaw("DATE_FORMAT(tanggal_surat, '%d %b') as d")
                ->selectRaw("SUM(CASE WHEN jenis_surat = 'Masuk' THEN 1 ELSE 0 END) as masuk")
                ->selectRaw("SUM(CASE WHEN jenis_surat = 'Keluar' THEN 1 ELSE 0 END) as keluar")
                ->whereDate('tanggal_surat', '>=', now()->subDays($days))
                ->groupBy('d')
                ->orderByRaw('MIN(tanggal_surat)')
                ->get(),

            'barData' => (clone $base)
                ->selectRaw("DATE_FORMAT(tanggal_surat, '%b') as bulan")
                ->selectRaw("COUNT(*) as val")
                ->whereNotNull('tanggal_surat')
                ->groupBy('bulan')
                ->orderByRaw('MIN(tanggal_surat)')
                ->get(),

            'pieData' => (clone $base)
                ->selectRaw('kategori as name')
                ->selectRaw('COUNT(*) as value')
                ->whereNotNull('kategori')
                ->groupBy('kategori')
                ->get(),

            'recentItems' => (clone $base)
                ->latest()
                ->limit(5)
                ->get()
                ->map(fn ($item) => [
                    'id' => 'SR-' . str_pad($item->id, 3, '0', STR_PAD_LEFT),
                    'surat_id' => $item->id,
                    'nama' => $item->nama_pemohon,
                    'kat' => $item->kategori,
                    'conf' => $item->confidence_score,
                    'status' => $item->status_klasifikasi === 'Terklasifikasi' ? 'ok' : 'warn',
                    'time' => $item->created_at->diffForHumans(),
                ]),
        ]);
    }
}
