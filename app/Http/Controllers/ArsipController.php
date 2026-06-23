<?php
namespace App\Http\Controllers;
use App\Models\Arsip; use App\Models\Surat; use Illuminate\Http\Request; use Illuminate\Support\Facades\Storage; use Inertia\Inertia;
class ArsipController extends Controller {
    public function index(Request $request){ $query=Arsip::with('surat')->latest(); $query->when($request->search,fn($q,$s)=>$q->whereHas('surat',fn($qq)=>$qq->where('nomor_surat','like',"%{$s}%")->orWhere('nama_pemohon','like',"%{$s}%")->orWhere('kategori','like',"%{$s}%"))); $query->when($request->kategori && $request->kategori!=='Semua',fn($q)=>$q->whereHas('surat',fn($qq)=>$qq->where('kategori',$request->kategori))); return Inertia::render('Arsip/Index',['arsip'=>$query->paginate(12)->withQueryString(),'stats'=>['total'=>Arsip::count(),'terklasifikasi'=>Surat::where('status_klasifikasi','Terklasifikasi')->count(),'review'=>Surat::where('status_klasifikasi','Review Manual')->count(),'kategori'=>Surat::distinct('kategori')->count('kategori')],'folders'=>Surat::selectRaw('kategori as label, COUNT(*) as count')->groupBy('kategori')->get(),'filters'=>$request->only(['search','kategori','tahun'])]); }
    public function destroy(Arsip $arsip){ if($arsip->file_path) Storage::disk('public')->delete($arsip->file_path); $arsip->delete(); return back()->with('success','Arsip berhasil dihapus.'); }
}
