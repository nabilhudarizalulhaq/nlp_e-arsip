<?php

namespace App\Http\Controllers;

use App\Models\ActivityLog;
use App\Models\Arsip;
use App\Models\NlpResult;
use App\Models\Surat;
use App\Services\NlpClassificationService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Storage;
use Inertia\Inertia;
use Illuminate\Support\Facades\DB;

class SuratController extends Controller
{
    public function index(Request $request)
    {
        $query = Surat::with(['user', 'nlpResult'])->latest();

        if ($this->role() === 'Staff') {
            $query->where('user_id', Auth::id());
        }

        $query->when($request->search, function ($q, $s) {
            $q->where(function ($qq) use ($s) {
                $qq->where('nomor_surat', 'like', "%{$s}%")
                    ->orWhere('nama_pemohon', 'like', "%{$s}%")
                    ->orWhere('isi_surat', 'like', "%{$s}%");
            });
        });

        foreach (['kategori', 'jenis_surat', 'status_klasifikasi'] as $f) {
            $query->when($request->$f, fn ($q, $v) => $q->where($f, $v));
        }

        $query->when($request->date_from, fn ($q, $v) => $q->whereDate('tanggal_surat', '>=', $v));
        $query->when($request->date_to, fn ($q, $v) => $q->whereDate('tanggal_surat', '<=', $v));

        return Inertia::render('Surat/Index', [
            'surat' => $query->paginate(10)->withQueryString(),
            'filters' => $request->only([
                'search',
                'kategori',
                'jenis_surat',
                'status_klasifikasi',
                'date_from',
                'date_to',
            ]),
            'stats' => [
                'total' => (clone $query)->count(),

                'masuk' => Surat::query()
                    ->where('jenis_surat', '=', 'Masuk')
                    ->count(),

                'keluar' => Surat::query()
                    ->where('jenis_surat', '=', 'Keluar')
                    ->count(),

                'review' => Surat::query()
                    ->where('status_klasifikasi', '=', 'Review Manual')
                    ->count(),
            ],
        ]);
    }

    public function create()
    {
        return Inertia::render('Surat/Create');
    }

    public function previewNlp(Request $request, NlpClassificationService $nlp)
    {
        $request->validate([
            'isi_surat' => ['required', 'string', 'min:10'],
        ]);

        return back()->with('nlpPreview', $nlp->classify($request->isi_surat));
    }

    public function store(Request $request, NlpClassificationService $nlp)
    {
        $v = $request->validate([
            'nomor_surat' => ['required', 'string', 'max:100', 'unique:surat,nomor_surat'],
            'nama_pemohon' => ['required', 'string', 'max:150'],
            'jenis_surat' => ['required', 'in:Masuk,Keluar'],
            'isi_surat' => ['required', 'string', 'min:10'],
            'tanggal_surat' => ['required', 'date'],
            'file_dokumen' => ['nullable', 'file', 'mimes:pdf,doc,docx,jpg,jpeg,png', 'max:5120'],
        ]);

        $r = $nlp->classify($v['isi_surat']);

        if ($request->hasFile('file_dokumen')) {
            $v['file_dokumen'] = $request->file('file_dokumen')->store('dokumen-surat', 'public');
        }

        $v['kategori'] = $r['category'] ?? 'Lainnya';
        $v['confidence_score'] = $r['confidence'] ?? 0;
        $v['status_klasifikasi'] = $r['status'] ?? 'Review Manual';
        $v['user_id'] = Auth::id();

        $surat = Surat::create($v);

        $this->saveNlp($surat, $r);
        $this->log($surat, 'Menambahkan surat dan menjalankan klasifikasi NLP');

        return redirect()
            ->route('surat.show', $surat)
            ->with('success', 'Surat berhasil disimpan dan diklasifikasikan.');
    }

    public function show(Surat $surat)
    {
        $this->authorizeStaff($surat);

        return Inertia::render('Surat/Show', [
            'surat' => $surat->load(['user', 'nlpResult', 'activityLogs.user', 'arsip']),
        ]);
    }

    public function edit(Surat $surat)
    {
        $this->authorizeStaff($surat);

        return Inertia::render('Surat/Edit', [
            'surat' => $surat->load('nlpResult'),
        ]);
    }

    public function update(Request $request, Surat $surat, NlpClassificationService $nlp)
    {
        $this->authorizeStaff($surat);

        $v = $request->validate([
            'nomor_surat' => ['required', 'string', 'max:100', 'unique:surat,nomor_surat,' . $surat->id],
            'nama_pemohon' => ['required', 'string', 'max:150'],
            'jenis_surat' => ['required', 'in:Masuk,Keluar'],
            'isi_surat' => ['required', 'string', 'min:10'],
            'tanggal_surat' => ['required', 'date'],
            'file_dokumen' => ['nullable', 'file', 'mimes:pdf,doc,docx,jpg,jpeg,png', 'max:5120'],
        ]);

        $r = $nlp->classify($v['isi_surat']);

        if ($request->hasFile('file_dokumen')) {
            if ($surat->file_dokumen) {
                Storage::disk('public')->delete($surat->file_dokumen);
            }

            $v['file_dokumen'] = $request->file('file_dokumen')->store('dokumen-surat', 'public');
        }

        $v['kategori'] = $r['category'] ?? 'Lainnya';
        $v['confidence_score'] = $r['confidence'] ?? 0;
        $v['status_klasifikasi'] = $r['status'] ?? 'Review Manual';

        $surat->update($v);

        $this->saveNlp($surat, $r);
        $this->log($surat, 'Memperbarui surat dan menjalankan ulang klasifikasi NLP');

        return redirect()
            ->route('surat.show', $surat)
            ->with('success', 'Surat berhasil diperbarui.');
    }

    public function destroy(Surat $surat)
{
    $this->authorizeStaff($surat);

    if (! empty($surat->file_dokumen)) {
        Storage::disk('public')->delete($surat->file_dokumen);
    }

    DB::table('nlp_results')
        ->where('surat_id', '=', $surat->id)
        ->delete();

    DB::table('arsips')
        ->where('surat_id', '=', $surat->id)
        ->delete();

    DB::table('surat')
        ->where('id', '=', $surat->id)
        ->delete();

    return redirect()
        ->route('surat.index')
        ->with('success', 'Surat berhasil dihapus.');
}

    public function export()
    {
        return response()->streamDownload(function () {
            $out = fopen('php://output', 'w');

            fputcsv($out, [
                'Nomor',
                'Pemohon',
                'Jenis',
                'Kategori',
                'Tanggal',
                'Confidence',
                'Status',
            ]);

            Surat::query()
            ->orderByDesc('created_at')
            ->chunk(100, function ($rows) use ($out) {
                foreach ($rows as $r) {
                    fputcsv($out, [
                        $r->nomor_surat,
                        $r->nama_pemohon,
                        $r->jenis_surat,
                        $r->kategori,
                        $r->tanggal_surat?->format('Y-m-d'),
                        $r->confidence_score,
                        $r->status_klasifikasi,
                    ]);
                }
            });

            fclose($out);
        }, 'laporan-surat.csv', [
            'Content-Type' => 'text/csv',
        ]);
    }

    private function saveNlp(Surat $surat, array $r): void
    {
        NlpResult::updateOrCreate(
            [
                'surat_id' => $surat->id,
            ],
            [
                'predicted_category' => $r['category'] ?? 'Lainnya',
                'confidence_score' => $r['confidence'] ?? 0,
                'preprocessed_text' => $r['preprocessed_text'] ?? null,
                'scores' => $r['scores'] ?? [],
                'tokens' => $r['tokens'] ?? [],
            ]
        );

        Arsip::updateOrCreate(
            [
                'surat_id' => $surat->id,
            ],
            [
                'file_path' => $surat->file_dokumen,
                'status_arsip' => 'Tersimpan',
            ]
        );
    }

    private function log(Surat $s, string $d): void
    {
        ActivityLog::create([
            'user_id' => Auth::id(),
            'surat_id' => $s->id,
            'description' => $d,
        ]);
    }

private function role(): string
{
    $user = Auth::user();

    if (!$user) {
        return 'Staff';
    }

    return match (strtolower($user->role ?? 'staff')) {
        'superadmin', 'super_admin', 'super admin' => 'Superadmin',
        'admin' => 'Admin',
        default => 'Staff',
    };
}

    private function authorizeStaff(Surat $s): void
    {
        abort_if($this->role() === 'Staff' && $s->user_id !== Auth::id(), 403);
    }
}