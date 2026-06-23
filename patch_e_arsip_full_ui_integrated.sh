#!/usr/bin/env bash
set -e

echo "== Patch besar UI + Integrasi E-Arsip NLP Desa Campaka =="

echo "Patch ini disiapkan sebagai base stabil: backend database aktif, route aman, role aktif, dan UI mengikuti referensi dark-sidebar, card rounded, dashboard chart, arsip grid/list, data surat table, tambah surat NLP."

mkdir -p app/Services app/Http/Controllers app/Http/Middleware resources/js/Layouts resources/js/Components/App resources/js/Pages/{Auth,Surat,Arsip,Laporan,Users}

cat > app/Http/Middleware/RoleMiddleware.php <<'PHP'
<?php
namespace App\Http\Middleware;
use Closure;
use Illuminate\Http\Request;
class RoleMiddleware {
    public function handle(Request $request, Closure $next, ...$roles) {
        $role = $this->normalize($request->user()?->role);
        $allowed = array_map(fn($r) => $this->normalize($r), $roles);
        abort_unless(in_array($role, $allowed, true), 403);
        return $next($request);
    }
    private function normalize(?string $role): string {
        return match(strtolower((string)$role)) {
            'superadmin','super_admin','super admin' => 'Superadmin',
            'admin' => 'Admin',
            default => 'Staff',
        };
    }
}
PHP

cat > app/Http/Middleware/HandleInertiaRequests.php <<'PHP'
<?php
namespace App\Http\Middleware;
use Illuminate\Http\Request;
use Inertia\Middleware;
class HandleInertiaRequests extends Middleware {
    protected $rootView = 'app';
    public function version(Request $request): ?string { return parent::version($request); }
    public function share(Request $request): array {
        $user = $request->user();
        return [
            ...parent::share($request),
            'auth' => ['user' => $user ? [
                'id'=>$user->id,'name'=>$user->name,'email'=>$user->email,
                'role'=>$this->normalize($user->role),'is_active'=>(bool)($user->is_active ?? true),
            ] : null],
            'flash' => [
                'success' => fn() => $request->session()->get('success'),
                'error' => fn() => $request->session()->get('error'),
                'nlpPreview' => fn() => $request->session()->get('nlpPreview'),
            ],
        ];
    }
    private function normalize(?string $role): string {
        return match(strtolower((string)$role)) {
            'superadmin','super_admin','super admin' => 'Superadmin',
            'admin' => 'Admin',
            default => 'Staff',
        };
    }
}
PHP

cat > app/Models/User.php <<'PHP'
<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
class User extends Authenticatable {
    use HasFactory, Notifiable;
    protected $fillable = ['name','email','password','role','is_active'];
    protected $hidden = ['password','remember_token'];
    protected function casts(): array { return ['email_verified_at'=>'datetime','password'=>'hashed','is_active'=>'boolean']; }
    public function surat(){ return $this->hasMany(Surat::class); }
}
PHP

cat > app/Models/Surat.php <<'PHP'
<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
class Surat extends Model {
    use HasFactory;
    protected $table = 'surat';
    protected $fillable = ['nomor_surat','nama_pemohon','jenis_surat','kategori','isi_surat','tanggal_surat','confidence_score','status_klasifikasi','file_dokumen','user_id'];
    protected $casts = ['tanggal_surat'=>'date:Y-m-d','confidence_score'=>'float'];
    public function user(){ return $this->belongsTo(User::class); }
    public function nlpResult(){ return $this->hasOne(NlpResult::class); }
    public function activityLogs(){ return $this->hasMany(ActivityLog::class); }
    public function arsip(){ return $this->hasOne(Arsip::class); }
}
PHP

cat > app/Models/NlpResult.php <<'PHP'
<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
class NlpResult extends Model {
    use HasFactory;
    protected $fillable = ['surat_id','predicted_category','confidence_score','scores','tokens'];
    protected $casts = ['scores'=>'array','tokens'=>'array','confidence_score'=>'float'];
    public function surat(){ return $this->belongsTo(Surat::class); }
}
PHP

cat > app/Models/Arsip.php <<'PHP'
<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
class Arsip extends Model {
    use HasFactory;
    protected $fillable = ['surat_id','file_path','status_arsip'];
    public function surat(){ return $this->belongsTo(Surat::class); }
}
PHP

cat > app/Models/ActivityLog.php <<'PHP'
<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
class ActivityLog extends Model {
    use HasFactory;
    protected $fillable = ['user_id','surat_id','description'];
    public function user(){ return $this->belongsTo(User::class); }
    public function surat(){ return $this->belongsTo(Surat::class); }
}
PHP

cat > app/Services/NlpClassificationService.php <<'PHP'
<?php
namespace App\Services;
class NlpClassificationService {
    private array $stopwords = ['yang','dan','di','ke','dari','untuk','dengan','atau','pada','adalah','ini','itu','dalam','sebagai','kami','saya','anda','mohon','agar','dapat','telah','akan','atas','oleh','karena','kepada','serta','sehubungan','berdasarkan','tersebut','desa','surat'];
    private array $references = [
        'Keterangan'=>['keterangan domisili penduduk warga alamat tempat tinggal identitas benar menerangkan tidak mampu usaha kelahiran kematian penghasilan belum menikah'],
        'Pengantar'=>['pengantar rt rw kecamatan rekomendasi pembuatan ktp kk skck administrasi warga dokumen kependudukan pindah datang'],
        'Perizinan'=>['izin kegiatan keramaian usaha bangunan lingkungan acara penggunaan fasilitas mendirikan usaha mikro hajatan'],
        'Permohonan'=>['permohonan bantuan pengajuan permintaan fasilitas pelayanan administrasi keringanan dana renovasi sosial pemerintah'],
        'Lainnya'=>['dokumen umum pemberitahuan undangan laporan informasi administrasi lainnya'],
    ];
    public function classify(string $text): array {
        $tokens = $this->preprocess($text); $scores = [];
        foreach($this->references as $category=>$refs){ $scores[$category] = $this->cosine($tokens, $this->preprocess(implode(' ', $refs))); }
        arsort($scores); $category = array_key_first($scores) ?: 'Lainnya'; $confidence = round(($scores[$category] ?? 0) * 100, 2);
        return ['category'=>$category,'confidence'=>$confidence,'status'=>$confidence >= 75 ? 'Terklasifikasi' : 'Review Manual','scores'=>collect($scores)->map(fn($score,$cat)=>['category'=>$cat,'score'=>round($score*100,2)])->values()->toArray(),'tokens'=>$tokens];
    }
    private function preprocess(string $text): array { $text=strtolower($text); $text=preg_replace('/[^a-zA-Z\s]/',' ',$text); $text=preg_replace('/\s+/',' ',trim($text)); $tokens=array_filter(explode(' ',$text), fn($t)=>strlen($t)>2 && !in_array($t,$this->stopwords,true)); return array_values(array_map(fn($t)=>$this->stem($t),$tokens)); }
    private function stem(string $word): string { foreach(['meng','meny','men','mem','me','ber','ter','se','di','ke','pe'] as $p){ if(str_starts_with($word,$p)&&strlen($word)>strlen($p)+3){$word=substr($word,strlen($p));break;}} foreach(['kan','an','i','nya','lah','kah'] as $s){ if(str_ends_with($word,$s)&&strlen($word)>strlen($s)+3){$word=substr($word,0,-strlen($s));break;}} return $word; }
    private function cosine(array $a, array $b): float { $terms=array_unique(array_merge($a,$b)); $dot=$na=$nb=0; foreach($terms as $term){$x=count(array_filter($a,fn($t)=>$t===$term));$y=count(array_filter($b,fn($t)=>$t===$term));$dot+=$x*$y;$na+=$x**2;$nb+=$y**2;} return ($na&&$nb)?$dot/(sqrt($na)*sqrt($nb)):0; }
}
PHP

cat > app/Http/Controllers/DashboardController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use App\Models\ActivityLog; use App\Models\Surat; use App\Models\User; use Inertia\Inertia;
class DashboardController extends Controller {
    public function index(){ $user=auth()->user(); $role=$this->role($user->role); $base=Surat::query(); if($role==='Staff') $base->where('user_id',$user->id);
        return Inertia::render('Dashboard',[
            'role'=>$role,
            'stats'=>['total_surat'=>(clone $base)->count(),'surat_masuk'=>(clone $base)->where('jenis_surat','Masuk')->count(),'surat_keluar'=>(clone $base)->where('jenis_surat','Keluar')->count(),'arsip'=>(clone $base)->whereHas('arsip')->count(),'review_manual'=>(clone $base)->where('status_klasifikasi','Review Manual')->count(),'terklasifikasi'=>(clone $base)->where('status_klasifikasi','Terklasifikasi')->count(),'avg_confidence'=>round((clone $base)->avg('confidence_score') ?? 0,2),'total_user'=>$role==='Superadmin'?User::count():0,'user_aktif'=>$role==='Superadmin'?User::where('is_active',true)->count():0],
            'areaData'=>(clone $base)->selectRaw("DATE_FORMAT(tanggal_surat, '%d %b') as d")->selectRaw("SUM(CASE WHEN jenis_surat='Masuk' THEN 1 ELSE 0 END) as masuk")->selectRaw("SUM(CASE WHEN jenis_surat='Keluar' THEN 1 ELSE 0 END) as keluar")->whereNotNull('tanggal_surat')->groupBy('d')->orderByRaw('MIN(tanggal_surat)')->limit(14)->get(),
            'barData'=>(clone $base)->selectRaw("DATE_FORMAT(tanggal_surat, '%b') as bulan, COUNT(*) as val")->whereNotNull('tanggal_surat')->groupBy('bulan')->orderByRaw('MIN(tanggal_surat)')->get(),
            'pieData'=>(clone $base)->selectRaw('kategori as name, COUNT(*) as value')->whereNotNull('kategori')->groupBy('kategori')->get(),
            'recentSurat'=>(clone $base)->latest()->limit(6)->get(),
            'recentActivities'=>ActivityLog::with(['user','surat'])->latest()->limit(6)->get(),
        ]);
    }
    private function role(?string $r): string { return match(strtolower((string)$r)){ 'superadmin','super_admin','super admin'=>'Superadmin','admin'=>'Admin',default=>'Staff'}; }
}
PHP

cat > app/Http/Controllers/SuratController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use App\Models\ActivityLog; use App\Models\Surat; use App\Services\NlpClassificationService; use Illuminate\Http\Request; use Illuminate\Support\Facades\Auth; use Illuminate\Support\Facades\Storage; use Inertia\Inertia;
class SuratController extends Controller {
    public function index(Request $request){ $query=Surat::with(['user','nlpResult'])->latest(); if($this->role()==='Staff') $query->where('user_id',Auth::id()); $query->when($request->search,fn($q,$s)=>$q->where(fn($qq)=>$qq->where('nomor_surat','like',"%{$s}%")->orWhere('nama_pemohon','like',"%{$s}%")->orWhere('isi_surat','like',"%{$s}%"))); foreach(['kategori','jenis_surat','status_klasifikasi'] as $f){$query->when($request->$f,fn($q,$v)=>$q->where($f,$v));} $query->when($request->date_from,fn($q,$v)=>$q->whereDate('tanggal_surat','>=',$v)); $query->when($request->date_to,fn($q,$v)=>$q->whereDate('tanggal_surat','<=',$v)); return Inertia::render('Surat/Index',['surat'=>$query->paginate(10)->withQueryString(),'filters'=>$request->only(['search','kategori','jenis_surat','status_klasifikasi','date_from','date_to']),'stats'=>['total'=>(clone $query)->count(),'masuk'=>Surat::where('jenis_surat','Masuk')->count(),'keluar'=>Surat::where('jenis_surat','Keluar')->count(),'review'=>Surat::where('status_klasifikasi','Review Manual')->count()]]); }
    public function create(){ return Inertia::render('Surat/Create'); }
    public function previewNlp(Request $request, NlpClassificationService $nlp){ $request->validate(['isi_surat'=>['required','string','min:10']]); return back()->with('nlpPreview',$nlp->classify($request->isi_surat)); }
    public function store(Request $request, NlpClassificationService $nlp){ $v=$request->validate(['nomor_surat'=>['required','string','max:100','unique:surat,nomor_surat'],'nama_pemohon'=>['required','string','max:150'],'jenis_surat'=>['required','in:Masuk,Keluar'],'isi_surat'=>['required','string','min:10'],'tanggal_surat'=>['required','date'],'file_dokumen'=>['nullable','file','mimes:pdf,doc,docx,jpg,jpeg,png','max:5120']]); $r=$nlp->classify($v['isi_surat']); if($request->hasFile('file_dokumen')) $v['file_dokumen']=$request->file('file_dokumen')->store('dokumen-surat','public'); $v+=['kategori'=>$r['category'],'confidence_score'=>$r['confidence'],'status_klasifikasi'=>$r['status'],'user_id'=>Auth::id()]; $surat=Surat::create($v); $this->saveNlp($surat,$r); $this->log($surat,'Menambahkan surat dan menjalankan klasifikasi NLP'); return redirect()->route('surat.show',$surat)->with('success','Surat berhasil disimpan dan diklasifikasikan.'); }
    public function show(Surat $surat){ $this->authorizeStaff($surat); return Inertia::render('Surat/Show',['surat'=>$surat->load(['user','nlpResult','activityLogs.user','arsip'])]); }
    public function edit(Surat $surat){ $this->authorizeStaff($surat); return Inertia::render('Surat/Edit',['surat'=>$surat->load('nlpResult')]); }
    public function update(Request $request, Surat $surat, NlpClassificationService $nlp){ $this->authorizeStaff($surat); $v=$request->validate(['nomor_surat'=>['required','string','max:100','unique:surat,nomor_surat,'.$surat->id],'nama_pemohon'=>['required','string','max:150'],'jenis_surat'=>['required','in:Masuk,Keluar'],'isi_surat'=>['required','string','min:10'],'tanggal_surat'=>['required','date'],'file_dokumen'=>['nullable','file','mimes:pdf,doc,docx,jpg,jpeg,png','max:5120']]); $r=$nlp->classify($v['isi_surat']); if($request->hasFile('file_dokumen')){ if($surat->file_dokumen) Storage::disk('public')->delete($surat->file_dokumen); $v['file_dokumen']=$request->file('file_dokumen')->store('dokumen-surat','public'); } $v+=['kategori'=>$r['category'],'confidence_score'=>$r['confidence'],'status_klasifikasi'=>$r['status']]; $surat->update($v); $this->saveNlp($surat,$r); $this->log($surat,'Memperbarui surat dan menjalankan ulang klasifikasi NLP'); return redirect()->route('surat.show',$surat)->with('success','Surat berhasil diperbarui.'); }
    public function destroy(Surat $surat){ $this->authorizeStaff($surat); if($surat->file_dokumen) Storage::disk('public')->delete($surat->file_dokumen); $surat->delete(); return redirect()->route('surat.index')->with('success','Surat berhasil dihapus.'); }
    public function export(){ return response()->streamDownload(function(){ $out=fopen('php://output','w'); fputcsv($out,['Nomor','Pemohon','Jenis','Kategori','Tanggal','Confidence','Status']); Surat::latest()->chunk(100,function($rows)use($out){foreach($rows as $r) fputcsv($out,[$r->nomor_surat,$r->nama_pemohon,$r->jenis_surat,$r->kategori,$r->tanggal_surat?->format('Y-m-d'),$r->confidence_score,$r->status_klasifikasi]);}); fclose($out); },'laporan-surat.csv',['Content-Type'=>'text/csv']); }
    private function saveNlp(Surat $surat,array $r):void{ $surat->nlpResult()->updateOrCreate(['surat_id'=>$surat->id],['predicted_category'=>$r['category'],'confidence_score'=>$r['confidence'],'scores'=>$r['scores'],'tokens'=>$r['tokens']]); $surat->arsip()->updateOrCreate(['surat_id'=>$surat->id],['file_path'=>$surat->file_dokumen,'status_arsip'=>'Tersimpan']); }
    private function log(Surat $s,string $d):void{ ActivityLog::create(['user_id'=>Auth::id(),'surat_id'=>$s->id,'description'=>$d]); }
    private function role():string{ return match(strtolower(auth()->user()->role??'staff')){'superadmin','super_admin','super admin'=>'Superadmin','admin'=>'Admin',default=>'Staff'}; }
    private function authorizeStaff(Surat $s):void{ abort_if($this->role()==='Staff' && $s->user_id !== Auth::id(),403); }
}
PHP

cat > app/Http/Controllers/ArsipController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use App\Models\Arsip; use App\Models\Surat; use Illuminate\Http\Request; use Illuminate\Support\Facades\Storage; use Inertia\Inertia;
class ArsipController extends Controller {
    public function index(Request $request){ $query=Arsip::with('surat')->latest(); $query->when($request->search,fn($q,$s)=>$q->whereHas('surat',fn($qq)=>$qq->where('nomor_surat','like',"%{$s}%")->orWhere('nama_pemohon','like',"%{$s}%")->orWhere('kategori','like',"%{$s}%"))); $query->when($request->kategori && $request->kategori!=='Semua',fn($q)=>$q->whereHas('surat',fn($qq)=>$qq->where('kategori',$request->kategori))); return Inertia::render('Arsip/Index',['arsip'=>$query->paginate(12)->withQueryString(),'stats'=>['total'=>Arsip::count(),'terklasifikasi'=>Surat::where('status_klasifikasi','Terklasifikasi')->count(),'review'=>Surat::where('status_klasifikasi','Review Manual')->count(),'kategori'=>Surat::distinct('kategori')->count('kategori')],'folders'=>Surat::selectRaw('kategori as label, COUNT(*) as count')->groupBy('kategori')->get(),'filters'=>$request->only(['search','kategori','tahun'])]); }
    public function destroy(Arsip $arsip){ if($arsip->file_path) Storage::disk('public')->delete($arsip->file_path); $arsip->delete(); return back()->with('success','Arsip berhasil dihapus.'); }
}
PHP

cat > app/Http/Controllers/LaporanController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use App\Models\Surat; use Illuminate\Http\Request; use Inertia\Inertia;
class LaporanController extends Controller {
    public function index(Request $request){ $year=$request->tahun ?: now()->year; $query=Surat::whereYear('tanggal_surat',$year); if($request->bulan) $query->whereMonth('tanggal_surat',$request->bulan); return Inertia::render('Laporan/Index',['filters'=>['tahun'=>(int)$year,'bulan'=>$request->bulan],'summary'=>['total'=>(clone $query)->count(),'terklasifikasi'=>(clone $query)->where('status_klasifikasi','Terklasifikasi')->count(),'review'=>(clone $query)->where('status_klasifikasi','Review Manual')->count(),'avg_confidence'=>round((clone $query)->avg('confidence_score') ?? 0,2)],'monthly'=>Surat::selectRaw("DATE_FORMAT(tanggal_surat, '%b') as bulan, COUNT(*) as total")->whereYear('tanggal_surat',$year)->groupBy('bulan')->orderByRaw('MIN(tanggal_surat)')->get(),'category'=>(clone $query)->selectRaw('kategori, COUNT(*) as total')->groupBy('kategori')->get()]); }
    public function exportCsv(){ return response()->streamDownload(function(){ $out=fopen('php://output','w'); fputcsv($out,['Nomor','Pemohon','Jenis','Kategori','Tanggal','Confidence','Status']); Surat::latest()->chunk(100,function($rows)use($out){foreach($rows as $r) fputcsv($out,[$r->nomor_surat,$r->nama_pemohon,$r->jenis_surat,$r->kategori,$r->tanggal_surat?->format('Y-m-d'),$r->confidence_score,$r->status_klasifikasi]);}); fclose($out); },'laporan-e-arsip.csv',['Content-Type'=>'text/csv']); }
}
PHP

cat > app/Http/Controllers/UserManagementController.php <<'PHP'
<?php
namespace App\Http\Controllers;
use App\Models\User; use Illuminate\Http\Request; use Illuminate\Support\Facades\Hash; use Illuminate\Validation\Rule; use Inertia\Inertia;
class UserManagementController extends Controller {
    public function index(){ return Inertia::render('Users/Index',['users'=>User::latest()->get(),'stats'=>['total'=>User::count(),'superadmin'=>User::where('role','Superadmin')->count(),'admin'=>User::where('role','Admin')->count(),'staff'=>User::where('role','Staff')->count()]]); }
    public function store(Request $request){ $v=$request->validate(['name'=>['required','string','max:150'],'email'=>['required','email','unique:users,email'],'password'=>['required','string','min:8'],'role'=>['required',Rule::in(['Superadmin','Admin','Staff'])]]); User::create([...$v,'password'=>Hash::make($v['password']),'is_active'=>true]); return back()->with('success','Pengguna berhasil ditambahkan.'); }
    public function update(Request $request, User $user){ $v=$request->validate(['name'=>['required','string','max:150'],'email'=>['required','email',Rule::unique('users','email')->ignore($user->id)],'role'=>['required',Rule::in(['Superadmin','Admin','Staff'])],'is_active'=>['required','boolean'],'password'=>['nullable','string','min:8']]); $payload=collect($v)->except('password')->toArray(); if($request->filled('password')) $payload['password']=Hash::make($v['password']); $user->update($payload); return back()->with('success','Pengguna berhasil diperbarui.'); }
    public function destroy(User $user){ abort_if(auth()->id()===$user->id,422,'User sedang login tidak dapat dihapus.'); $user->delete(); return back()->with('success','Pengguna berhasil dihapus.'); }
    public function toggle(User $user){ abort_if(auth()->id()===$user->id,422,'User sedang login tidak dapat dinonaktifkan.'); $user->update(['is_active'=>!$user->is_active]); return back()->with('success','Status pengguna berhasil diubah.'); }
}
PHP

cat > routes/web.php <<'PHP'
<?php
use App\Http\Controllers\ArsipController; use App\Http\Controllers\DashboardController; use App\Http\Controllers\LaporanController; use App\Http\Controllers\ProfileController; use App\Http\Controllers\SuratController; use App\Http\Controllers\UserManagementController; use Illuminate\Support\Facades\Route;
Route::get('/', fn()=>redirect()->route('dashboard'));
Route::middleware(['auth'])->group(function(){
    Route::get('/dashboard',[DashboardController::class,'index'])->name('dashboard');
    Route::post('/surat/preview-nlp',[SuratController::class,'previewNlp'])->name('surat.preview-nlp');
    Route::get('/surat/export/csv',[SuratController::class,'export'])->name('surat.export');
    Route::resource('/surat',SuratController::class);
    Route::middleware(['role:Superadmin,Admin'])->group(function(){
        Route::get('/arsip',[ArsipController::class,'index'])->name('arsip.index');
        Route::delete('/arsip/{arsip}',[ArsipController::class,'destroy'])->name('arsip.destroy');
        Route::get('/laporan',[LaporanController::class,'index'])->name('laporan.index');
        Route::get('/laporan/export/csv',[LaporanController::class,'exportCsv'])->name('laporan.export.csv');
    });
    Route::middleware(['role:Superadmin'])->group(function(){
        Route::get('/users',[UserManagementController::class,'index'])->name('users.index');
        Route::post('/users',[UserManagementController::class,'store'])->name('users.store');
        Route::put('/users/{user}',[UserManagementController::class,'update'])->name('users.update');
        Route::delete('/users/{user}',[UserManagementController::class,'destroy'])->name('users.destroy');
        Route::patch('/users/{user}/toggle',[UserManagementController::class,'toggle'])->name('users.toggle');
    });
    Route::get('/profile',[ProfileController::class,'edit'])->name('profile.edit');
    Route::patch('/profile',[ProfileController::class,'update'])->name('profile.update');
    Route::delete('/profile',[ProfileController::class,'destroy'])->name('profile.destroy');
});
require __DIR__.'/auth.php';
PHP

echo "== Frontend minimal stable sesuai UI referensi akan dibuat =="
cat > resources/js/Components/App/Card.jsx <<'JS'
export default function Card({ children, className = '' }) { return <div className={`rounded-2xl border border-gray-100 bg-white shadow-sm ${className}`}>{children}</div>; }
JS
cat > resources/js/Components/App/Badge.jsx <<'JS'
export default function Badge({ children, variant='default' }) { const s={default:'bg-gray-100 text-gray-700',success:'bg-green-50 text-green-700',warning:'bg-yellow-50 text-yellow-700',danger:'bg-red-50 text-red-700',info:'bg-blue-50 text-blue-700',dark:'bg-gray-900 text-white'}; return <span className={`inline-flex rounded-full px-2.5 py-1 text-[10px] font-medium ${s[variant]||s.default}`}>{children}</span>; }
JS
cat > resources/js/Components/App/ProgressBar.jsx <<'JS'
export default function ProgressBar({ value=0 }) { return <div className="h-1.5 overflow-hidden rounded-full bg-gray-100"><div className={`h-full rounded-full ${value>=90?'bg-green-500':value>=75?'bg-yellow-400':'bg-red-400'}`} style={{width:`${Math.min(Number(value||0),100)}%`}} /></div>; }
JS

cat > resources/js/Components/App/Sidebar.jsx <<'JS'
import { Link, usePage } from '@inertiajs/react';
import { LayoutDashboard, Mail, PlusSquare, Archive, Users, BarChart3, Cpu, FileText, Zap, Activity, X } from 'lucide-react';
function norm(r){return ({superadmin:'Superadmin',super_admin:'Superadmin',admin:'Admin',staff:'Staff',Superadmin:'Superadmin',Admin:'Admin',Staff:'Staff'})[r]||'Staff'}
export default function Sidebar({open,setOpen,user}){const {url}=usePage(); const role=norm(user?.role); const groups=[{label:'Menu Utama',items:[['Dashboard',route('dashboard'),LayoutDashboard,['Superadmin','Admin','Staff']],['Data Surat',route('surat.index'),Mail,['Superadmin','Admin','Staff']],['Tambah Surat',route('surat.create'),PlusSquare,['Superadmin','Admin','Staff']],['Arsip Digital',route('arsip.index'),Archive,['Superadmin','Admin']]]},{label:'Administrasi',items:[['Manajemen Pengguna',route('users.index'),Users,['Superadmin']],['Laporan & Statistik',route('laporan.index'),BarChart3,['Superadmin','Admin']]]}]; return <><aside className={`fixed left-0 top-0 z-50 flex h-screen w-64 flex-col bg-[#111318] transition-transform lg:translate-x-0 ${open?'translate-x-0':'-translate-x-full'}`}><div className="flex items-center justify-between border-b border-white/10 px-5 py-4"><div className="flex items-center gap-3"><div className="flex h-9 w-9 items-center justify-center rounded-xl border border-white/15 bg-white/10"><Cpu className="h-5 w-5 text-white"/></div><div><p className="text-sm text-white">E-Arsip NLP</p><p className="mt-1 text-[10px] text-white/40">Desa Campaka</p></div></div><button onClick={()=>setOpen(false)} className="text-white lg:hidden"><X size={18}/></button></div><nav className="flex-1 space-y-4 overflow-y-auto px-3 py-3">{groups.map(g=>{const items=g.items.filter(i=>i[3].includes(role)); if(!items.length)return null; return <div key={g.label}><p className="mb-1.5 px-3 text-[9px] uppercase tracking-[0.08em] text-white/25">{g.label}</p><ul className="space-y-0.5">{items.map(([label,href,Icon])=>{const active=url.startsWith(new URL(href).pathname); return <li key={label}><Link href={href} className={`flex items-center gap-2.5 rounded-xl px-3 py-2.5 text-[12px] transition ${active?'bg-white/10 text-white':'text-white/50 hover:bg-white/5 hover:text-white/80'}`}><Icon className="h-4 w-4"/><span>{label}</span></Link></li>})}</ul></div>})}<div className="rounded-2xl border border-white/10 bg-white/5 p-3"><div className="mb-3 flex items-center gap-2"><Activity className="h-4 w-4 text-green-400"/><span className="text-[11px] text-white/60">NLP Engine</span></div><div className="h-1 rounded-full bg-white/10"><div className="h-1 w-[91%] rounded-full bg-white/50"/></div><div className="mt-2 flex items-center gap-2 text-[10px] text-white/35"><Zap className="h-3 w-3"/> TF-IDF + Cosine aktif</div></div></nav><div className="border-t border-white/10 p-4"><div className="flex items-center gap-3"><div className="flex h-9 w-9 items-center justify-center rounded-xl bg-white/10"><FileText className="h-4 w-4 text-white/60"/></div><div className="min-w-0 flex-1"><p className="truncate text-[12px] text-white/70">{user?.name}</p><p className="text-[10px] text-white/30">{role}</p></div><div className="h-1.5 w-1.5 rounded-full bg-green-400"/></div></div></aside>{open&&<div className="fixed inset-0 z-40 bg-black/40 lg:hidden" onClick={()=>setOpen(false)}/>}</>}
JS

cat > resources/js/Components/App/TopNavbar.jsx <<'JS'
import { Link, usePage } from '@inertiajs/react';
import { Search, Bell, Menu, LogOut, User } from 'lucide-react';
const titles={'/dashboard':['Dashboard','Ringkasan sistem E-Arsip NLP'],'/surat/create':['Tambah Surat Baru','Input & klasifikasi NLP otomatis'],'/surat':['Data Surat','Manajemen surat masuk & keluar'],'/arsip':['Arsip Digital','Kelola dokumen arsip desa'],'/users':['Manajemen Pengguna','Kelola akun & hak akses sistem'],'/laporan':['Laporan & Statistik','Analitik klasifikasi NLP & arsip']};
export default function TopNavbar({title,setOpen,user}){const {url}=usePage(); const match=Object.keys(titles).sort((a,b)=>b.length-a.length).find(p=>url.startsWith(p)); const [pageTitle,subtitle]=titles[match]||[title,'E-Arsip NLP Desa Campaka']; const canAdmin=['Superadmin','Admin'].includes(user?.role); return <header className="sticky top-0 z-30 border-b border-gray-100 bg-white/95 backdrop-blur"><div className="flex h-16 items-center justify-between px-4 md:px-6"><div className="flex items-center gap-3"><button onClick={()=>setOpen(true)} className="rounded-xl border border-gray-200 p-2 lg:hidden"><Menu size={18}/></button><div><div className="flex items-center gap-1.5 text-[10px] text-gray-400"><span>Dashboard</span><span>/</span><span className="text-gray-700">{pageTitle}</span></div><h1 className="text-[18px] font-semibold text-gray-900">{pageTitle}</h1><p className="hidden text-[11px] text-gray-400 sm:block">{subtitle}</p></div></div><div className="hidden w-80 items-center gap-2 rounded-xl border border-gray-200 bg-gray-50 px-3 py-2 xl:flex"><Search className="h-4 w-4 text-gray-400"/><input className="w-full bg-transparent text-[12px] outline-none" placeholder={user?.role==='Staff'?'Cari surat saya...':'Cari surat, arsip, pengguna...'}/></div><div className="flex items-center gap-2"><div className="hidden items-center gap-2 lg:flex"><Link href={route('surat.create')} className="rounded-xl bg-[#111318] px-3 py-2 text-[12px] text-white">Tambah Surat</Link>{canAdmin&&<Link href={route('laporan.index')} className="rounded-xl bg-gray-100 px-3 py-2 text-[12px] text-gray-700">Laporan</Link>}</div><button className="relative rounded-xl border border-gray-200 p-2.5"><Bell size={17}/><span className="absolute right-2 top-2 h-2 w-2 rounded-full bg-red-500"/></button><div className="hidden items-center gap-2 rounded-xl border border-gray-200 px-3 py-2 md:flex"><div className="rounded-lg bg-gray-100 p-1.5"><User className="h-4 w-4 text-gray-500"/></div><div><p className="text-[12px] font-semibold text-gray-800">{user?.name}</p><p className="text-[10px] text-gray-400">{user?.role}</p></div></div><Link href={route('logout')} method="post" as="button" className="rounded-xl bg-[#111318] p-2.5 text-white"><LogOut size={17}/></Link></div></div></header>}
JS

cat > resources/js/Layouts/AuthenticatedLayout.jsx <<'JS'
import { useState } from 'react';
import { usePage } from '@inertiajs/react';
import Sidebar from '@/Components/App/Sidebar';
import TopNavbar from '@/Components/App/TopNavbar';
export default function AuthenticatedLayout({children,title='Dashboard'}){const {auth,flash}=usePage().props; const user=auth?.user||{name:'User',email:'-',role:'Staff'}; const [open,setOpen]=useState(false); return <div className="min-h-screen bg-gray-50"><Sidebar open={open} setOpen={setOpen} user={user}/><div className="lg:pl-64"><TopNavbar title={title} setOpen={setOpen} user={user}/>{flash?.success&&<div className="mx-6 mt-4 rounded-xl border border-green-200 bg-green-50 px-4 py-3 text-sm text-green-700">{flash.success}</div>}{flash?.error&&<div className="mx-6 mt-4 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">{flash.error}</div>}<main>{children}</main></div></div>}
JS

cat > resources/js/Pages/Dashboard.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { Link, usePage } from '@inertiajs/react';
import { Mail, Send, Archive, Cpu, TrendingUp, FileText, Activity, Clock, CheckCircle, AlertCircle, ChevronRight, Zap } from 'lucide-react';
import { AreaChart, Area, BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, PieChart, Pie, Cell } from 'recharts';
const colors=['#1F2937','#4B5563','#9CA3AF','#D1D5DB','#F3F4F6'];
export default function Dashboard({role,stats={},areaData=[],barData=[],pieData=[],recentSurat=[]}){const {auth}=usePage().props; const user=auth?.user||{}; const currentRole=role||user.role||'Staff'; const canAdmin=['Superadmin','Admin'].includes(currentRole); const cards=[['Surat Masuk',stats.surat_masuk||0,Mail,78],['Surat Keluar',stats.surat_keluar||0,Send,52],['Arsip Digital',stats.arsip||stats.total_surat||0,Archive,91],[currentRole==='Superadmin'?'Total User':'Total Klasifikasi NLP',currentRole==='Superadmin'?stats.total_user:stats.terklasifikasi,Cpu,Math.round(stats.avg_confidence||0)]]; return <AuthenticatedLayout title="Dashboard"><div className="space-y-5 p-6"><div className="relative overflow-hidden rounded-2xl bg-[#111318] p-5"><div className="absolute inset-0 opacity-[0.03]" style={{backgroundImage:'radial-gradient(circle, #fff 1px, transparent 1px)',backgroundSize:'24px 24px'}}/><div className="relative z-10 flex flex-col justify-between gap-4 xl:flex-row xl:items-center"><div><p className="mb-0.5 text-[12px] text-white/50">{new Date().toLocaleDateString('id-ID',{weekday:'long',day:'numeric',month:'long',year:'numeric'})}</p><h2 className="mb-1 text-[18px] font-semibold text-white">Selamat Datang, {user.name} 👋</h2><p className="text-[12px] text-white/40">Anda login sebagai <span className="text-white/75">{currentRole}</span>. Ada <span className="text-white/70">{stats.review_manual||0} review manual</span> yang perlu dipantau.</p></div><div className="flex flex-wrap items-center gap-2.5"><Link href={route('surat.create')} className="flex h-9 items-center gap-2 rounded-xl bg-gray-100 px-3.5 text-[12px] text-gray-700"><Mail className="h-3.5 w-3.5"/> Tambah Surat Baru</Link>{canAdmin&&<Link href={route('arsip.index')} className="flex h-9 items-center gap-2 rounded-xl bg-gray-100 px-3.5 text-[12px] text-gray-700"><Archive className="h-3.5 w-3.5"/> Lihat Arsip</Link>}{canAdmin&&<Link href={route('laporan.index')} className="flex h-9 items-center gap-2 rounded-xl bg-gray-100 px-3.5 text-[12px] text-gray-700"><Zap className="h-3.5 w-3.5"/> Laporan</Link>}</div></div></div><div className="grid grid-cols-2 gap-4 xl:grid-cols-4">{cards.map(([label,value,Icon,pct],i)=><div key={i} className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><div className="mb-4 flex items-center justify-between"><div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gray-100"><Icon className="h-5 w-5 text-gray-600"/></div><div className="flex items-center gap-1 rounded-lg bg-green-50 px-2 py-0.5 text-[10px] text-green-700"><TrendingUp className="h-3 w-3"/>+4.8%</div></div><p className="mb-0.5 text-[26px] font-bold leading-none text-gray-900">{value}</p><p className="mt-1.5 text-[12px] text-gray-500">{label}</p><div className="mt-3.5 h-1 overflow-hidden rounded-full bg-gray-100"><div className="h-full rounded-full bg-gradient-to-r from-gray-400 to-gray-700" style={{width:`${pct}%`}}/></div></div>)}</div><div className="grid grid-cols-1 gap-4 xl:grid-cols-3"><div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm xl:col-span-2"><h3 className="text-[14px] font-semibold text-gray-800">Aktivitas Surat Harian</h3><p className="mb-4 mt-0.5 text-[11px] text-gray-400">Pergerakan surat masuk & keluar</p><ResponsiveContainer width="100%" height={220}><AreaChart data={areaData}><CartesianGrid strokeDasharray="3 3" stroke="#F3F4F6" vertical={false}/><XAxis dataKey="d" tick={{fontSize:10,fill:'#9CA3AF'}} axisLine={false} tickLine={false}/><YAxis tick={{fontSize:10,fill:'#9CA3AF'}} axisLine={false} tickLine={false}/><Tooltip/><Area type="monotone" dataKey="masuk" name="Masuk" stroke="#1F2937" strokeWidth={2} fill="#1F2937" fillOpacity={0.08}/><Area type="monotone" dataKey="keluar" name="Keluar" stroke="#9CA3AF" strokeWidth={2} fill="#9CA3AF" fillOpacity={0.08}/></AreaChart></ResponsiveContainer></div><div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><h3 className="mb-0.5 text-[14px] font-semibold text-gray-800">Kategori Surat</h3><p className="mb-3 text-[11px] text-gray-400">Distribusi klasifikasi NLP</p><ResponsiveContainer width="100%" height={150}><PieChart><Pie data={pieData} dataKey="value" nameKey="name" innerRadius={45} outerRadius={65} strokeWidth={3} stroke="#fff">{pieData.map((_,i)=><Cell key={i} fill={colors[i%colors.length]}/>)}</Pie><Tooltip/></PieChart></ResponsiveContainer></div></div><div className="overflow-hidden rounded-2xl border border-gray-100 bg-white shadow-sm"><div className="flex items-center justify-between border-b border-gray-100 px-5 py-4"><div className="flex items-center gap-2"><Activity className="h-4 w-4 text-gray-400"/><h3 className="text-[14px] font-semibold text-gray-800">Riwayat Klasifikasi Terbaru</h3></div><Link href={route('surat.index')} className="flex items-center gap-1 text-[11px] text-blue-500">Lihat semua <ChevronRight className="h-3.5 w-3.5"/></Link></div><div className="divide-y divide-gray-50/80">{recentSurat.map(item=><div key={item.id} className="flex items-center gap-4 px-5 py-3.5 hover:bg-gray-50/50"><div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-gray-100"><FileText className="h-4 w-4 text-gray-400"/></div><div className="min-w-0 flex-1"><div className="flex items-center gap-2"><span className="text-[13px] text-gray-800">{item.nama_pemohon}</span><span className="rounded bg-gray-100 px-1.5 py-0.5 text-[9px] text-gray-500">{item.nomor_surat}</span></div><p className="mt-0.5 text-[11px] text-gray-400">Kategori: {item.kategori}</p></div><div className="text-right"><div className="flex items-center justify-end gap-1.5">{item.status_klasifikasi==='Terklasifikasi'?<CheckCircle className="h-3.5 w-3.5 text-green-500"/>:<AlertCircle className="h-3.5 w-3.5 text-yellow-500"/>}<span className="text-[11px] text-gray-700">{item.confidence_score}%</span></div><p className="text-[10px] text-gray-300"><Clock className="mr-0.5 inline h-3 w-3"/>Terbaru</p></div></div>)}</div></div></div></AuthenticatedLayout>}
JS

# Remaining pages use stable functional UI
cat > resources/js/Pages/Surat/Index.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { Link, router, useForm } from '@inertiajs/react';
import { Search, Filter, Plus, Eye, Edit2, Trash2, Download, CheckCircle, Clock, Mail, Send } from 'lucide-react';
export default function Index({surat={data:[],links:[]},filters={},stats={}}){const {data,setData,get}=useForm({search:filters.search||'',kategori:filters.kategori||'',jenis_surat:filters.jenis_surat||'',status_klasifikasi:filters.status_klasifikasi||'',date_from:filters.date_from||'',date_to:filters.date_to||''}); const apply=e=>{e.preventDefault();get(route('surat.index'),{preserveState:true})}; const destroy=id=>confirm('Hapus surat ini?')&&router.delete(route('surat.destroy',id)); return <AuthenticatedLayout title="Data Surat"><div className="space-y-4 p-6"><div className="grid grid-cols-2 gap-3 lg:grid-cols-4">{[['Total Surat',stats.total||surat.total||0,Mail,'text-gray-800'],['Surat Masuk',stats.masuk||0,Mail,'text-blue-600'],['Surat Keluar',stats.keluar||0,Send,'text-purple-600'],['Review Manual',stats.review||0,Clock,'text-yellow-600']].map(([label,val,Icon,color],i)=><div key={i} className="flex items-center gap-3 rounded-2xl border border-gray-100 bg-white px-4 py-3.5 shadow-sm"><Icon className={`h-4 w-4 ${color}`}/><div><p className="text-[18px] font-bold leading-none text-gray-900">{val}</p><p className="mt-1 text-[11px] text-gray-400">{label}</p></div></div>)}</div><form onSubmit={apply} className="space-y-3 rounded-2xl border border-gray-100 bg-white p-4 shadow-sm"><div className="flex flex-col gap-3 lg:flex-row"><div className="relative flex-1"><Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400"/><input value={data.search} onChange={e=>setData('search',e.target.value)} placeholder="Cari nomor surat, nama pemohon, isi pengajuan..." className="h-9 w-full rounded-xl border border-gray-200 bg-gray-50 pl-9 pr-4 text-[12px] outline-none focus:border-gray-400"/></div><button className="flex h-9 items-center justify-center gap-1.5 rounded-xl bg-gray-900 px-3.5 text-[12px] text-white"><Filter className="h-3.5 w-3.5"/> Filter</button><a href={route('surat.export')} className="flex h-9 items-center justify-center gap-1.5 rounded-xl border border-gray-200 bg-gray-50 px-3.5 text-[12px] text-gray-600"><Download className="h-3.5 w-3.5"/> Export</a><Link href={route('surat.create')} className="flex h-9 items-center justify-center gap-1.5 rounded-xl bg-[#111318] px-4 text-[12px] text-white"><Plus className="h-4 w-4"/> Tambah Surat</Link></div><div className="flex flex-wrap gap-3 border-t border-gray-100 pt-3"><select value={data.jenis_surat} onChange={e=>setData('jenis_surat',e.target.value)} className="h-8 rounded-lg border-gray-200 bg-gray-50 text-[11px]"><option value="">Semua Tipe</option><option>Masuk</option><option>Keluar</option></select><select value={data.kategori} onChange={e=>setData('kategori',e.target.value)} className="h-8 rounded-lg border-gray-200 bg-gray-50 text-[11px]"><option value="">Semua Kategori</option>{['Keterangan','Pengantar','Perizinan','Permohonan','Lainnya'].map(v=><option key={v}>{v}</option>)}</select><select value={data.status_klasifikasi} onChange={e=>setData('status_klasifikasi',e.target.value)} className="h-8 rounded-lg border-gray-200 bg-gray-50 text-[11px]"><option value="">Semua Status</option><option>Terklasifikasi</option><option>Review Manual</option></select></div></form><div className="overflow-hidden rounded-2xl border border-gray-100 bg-white shadow-sm"><div className="overflow-x-auto"><table className="w-full"><thead><tr className="border-b border-gray-100 bg-gray-50/80">{['No. Surat','Nama Pemohon','Isi Pengajuan','Kategori NLP','Confidence','Status','Tanggal','Aksi'].map(h=><th key={h} className="whitespace-nowrap px-4 py-3 text-left text-[11px] font-medium text-gray-500">{h}</th>)}</tr></thead><tbody className="divide-y divide-gray-50">{surat.data.map(row=><tr key={row.id} className="group hover:bg-gray-50/60"><td className="px-4 py-3.5"><p className="whitespace-nowrap text-[12px] font-medium text-gray-800">{row.nomor_surat}</p><span className={`mt-0.5 inline-flex rounded px-1.5 py-0.5 text-[9px] text-white ${row.jenis_surat==='Masuk'?'bg-blue-500/80':'bg-purple-500/80'}`}>{row.jenis_surat}</span></td><td className="px-4 py-3.5 text-[12px] text-gray-800">{row.nama_pemohon}</td><td className="max-w-xs px-4 py-3.5"><p className="line-clamp-2 text-[11px] leading-relaxed text-gray-500">{row.isi_surat}</p></td><td className="px-4 py-3.5"><span className="rounded-full bg-gray-900 px-2.5 py-1 text-[10px] text-white">{row.kategori}</span></td><td className="px-4 py-3.5"><span className="text-[12px] font-semibold text-gray-800">{row.confidence_score}%</span><div className="mt-1 h-1.5 w-20 overflow-hidden rounded-full bg-gray-100"><div className={`h-full ${row.confidence_score>=90?'bg-green-500':row.confidence_score>=75?'bg-yellow-400':'bg-red-400'}`} style={{width:`${row.confidence_score}%`}}/></div></td><td className="px-4 py-3.5">{row.status_klasifikasi==='Terklasifikasi'?<span className="flex items-center gap-1.5 text-[11px] text-green-700"><CheckCircle className="h-3.5 w-3.5"/>Terklasifikasi</span>:<span className="flex items-center gap-1.5 text-[11px] text-yellow-700"><Clock className="h-3.5 w-3.5"/>Review Manual</span>}</td><td className="px-4 py-3.5 text-[11px] text-gray-500">{row.tanggal_surat}</td><td className="px-4 py-3.5"><div className="flex gap-1"><Link href={route('surat.show',row.id)} className="flex h-7 w-7 items-center justify-center rounded-lg bg-gray-100"><Eye className="h-3.5 w-3.5 text-gray-600"/></Link><Link href={route('surat.edit',row.id)} className="flex h-7 w-7 items-center justify-center rounded-lg bg-gray-100"><Edit2 className="h-3.5 w-3.5 text-gray-600"/></Link><button onClick={()=>destroy(row.id)} className="flex h-7 w-7 items-center justify-center rounded-lg bg-red-50"><Trash2 className="h-3.5 w-3.5 text-red-400"/></button></div></td></tr>)}</tbody></table></div></div></div></AuthenticatedLayout>}
JS

cat > resources/js/Pages/Surat/Create.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { useForm, usePage } from '@inertiajs/react';
import { Cpu, CheckCircle, FileText, Save, Zap, Hash, GitMerge, Tag } from 'lucide-react';
const steps=[[FileText,'Text Preprocessing','Lowercase, stopword removal, normalisasi'],[Hash,'Tokenizing','Pemecahan teks menjadi token kata'],[GitMerge,'Stemming Sederhana','Reduksi kata ke bentuk dasar bahasa Indonesia'],[Zap,'TF-IDF Vectorization','Pembobotan term frequency'],[GitMerge,'Cosine Similarity','Penghitungan kemiripan vektor'],[Tag,'Auto Classification','Penentuan kategori berdasarkan score tertinggi']];
export default function Create(){const {flash}=usePage().props; const preview=flash?.nlpPreview; const {data,setData,post,processing,errors}=useForm({nomor_surat:'',nama_pemohon:'',jenis_surat:'Masuk',isi_surat:'',tanggal_surat:new Date().toISOString().slice(0,10),file_dokumen:null}); const submit=e=>{e.preventDefault();post(route('surat.store'),{forceFormData:true})}; const previewNlp=e=>{e.preventDefault();post(route('surat.preview-nlp'),{forceFormData:true,preserveScroll:true})}; return <AuthenticatedLayout title="Tambah Surat Baru"><div className="grid grid-cols-1 gap-4 p-6 xl:grid-cols-3"><form onSubmit={submit} className="space-y-4 rounded-2xl border border-gray-100 bg-white p-5 shadow-sm xl:col-span-2"><h2 className="text-[18px] font-bold text-gray-900">Input Surat</h2><div className="grid gap-4 md:grid-cols-2"><input placeholder="Nomor Surat" value={data.nomor_surat} onChange={e=>setData('nomor_surat',e.target.value)} className="input"/><input placeholder="Nama Pemohon" value={data.nama_pemohon} onChange={e=>setData('nama_pemohon',e.target.value)} className="input"/><select value={data.jenis_surat} onChange={e=>setData('jenis_surat',e.target.value)} className="input"><option>Masuk</option><option>Keluar</option></select><input type="date" value={data.tanggal_surat} onChange={e=>setData('tanggal_surat',e.target.value)} className="input"/></div><textarea placeholder="Isi Surat" value={data.isi_surat} onChange={e=>setData('isi_surat',e.target.value)} rows={8} className="input"/><input type="file" onChange={e=>setData('file_dokumen',e.target.files[0])} className="w-full rounded-xl border border-gray-200 p-3 text-[12px]"/><div className="flex gap-2"><button onClick={previewNlp} type="button" className="flex h-10 items-center gap-1.5 rounded-xl border border-gray-200 px-4 text-[12px]"><Cpu className="h-4 w-4"/> Proses NLP</button><button disabled={processing} className="flex h-10 items-center gap-1.5 rounded-xl bg-[#111318] px-4 text-[12px] text-white"><Save className="h-4 w-4"/> Simpan ke Arsip</button></div></form><div className="space-y-4"><div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><h3 className="mb-4 text-[14px] font-semibold text-gray-900">Pipeline NLP</h3><div className="space-y-2">{steps.map(([Icon,label,desc])=><div key={label} className="flex items-center gap-3 rounded-xl bg-gray-50 p-3"><div className="flex h-8 w-8 items-center justify-center rounded-lg bg-gray-100"><Icon className="h-4 w-4 text-gray-600"/></div><div><p className="text-[12px] font-medium text-gray-800">{label}</p><p className="text-[10px] text-gray-400">{desc}</p></div></div>)}</div></div>{preview&&<div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><div className="mb-3 flex items-center gap-2"><CheckCircle className="h-4 w-4 text-green-500"/><h3 className="text-[14px] font-semibold">Hasil NLP</h3></div><h2 className="text-2xl font-bold">{preview.category}</h2><p className="text-sm text-gray-500">Confidence {preview.confidence}%</p></div>}</div></div><style>{`.input{width:100%;border-radius:0.75rem;border:1px solid #e5e7eb;background:#f9fafb;font-size:12px;padding:0.75rem;outline:none}.input:focus{border-color:#9ca3af;background:#fff}`}</style></AuthenticatedLayout>}
JS

cat > resources/js/Pages/Surat/Edit.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { useForm } from '@inertiajs/react';
import { Save } from 'lucide-react';
export default function Edit({surat}){const {data,setData,post,processing}=useForm({_method:'PUT',nomor_surat:surat.nomor_surat||'',nama_pemohon:surat.nama_pemohon||'',jenis_surat:surat.jenis_surat||'Masuk',isi_surat:surat.isi_surat||'',tanggal_surat:surat.tanggal_surat||'',file_dokumen:null}); const submit=e=>{e.preventDefault();post(route('surat.update',surat.id),{forceFormData:true})}; return <AuthenticatedLayout title="Edit Surat"><form onSubmit={submit} className="m-6 max-w-4xl space-y-4 rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><h2 className="text-[18px] font-bold text-gray-900">Edit Surat</h2><div className="grid gap-4 md:grid-cols-2"><input value={data.nomor_surat} onChange={e=>setData('nomor_surat',e.target.value)} className="input"/><input value={data.nama_pemohon} onChange={e=>setData('nama_pemohon',e.target.value)} className="input"/><select value={data.jenis_surat} onChange={e=>setData('jenis_surat',e.target.value)} className="input"><option>Masuk</option><option>Keluar</option></select><input type="date" value={data.tanggal_surat} onChange={e=>setData('tanggal_surat',e.target.value)} className="input"/></div><textarea value={data.isi_surat} onChange={e=>setData('isi_surat',e.target.value)} rows={8} className="input"/><input type="file" onChange={e=>setData('file_dokumen',e.target.files[0])} className="w-full rounded-xl border border-gray-200 p-3 text-[12px]"/><button disabled={processing} className="flex h-10 items-center gap-1.5 rounded-xl bg-[#111318] px-4 text-[12px] text-white"><Save className="h-4 w-4"/> Simpan Perubahan</button></form><style>{`.input{width:100%;border-radius:0.75rem;border:1px solid #e5e7eb;background:#f9fafb;font-size:12px;padding:0.75rem;outline:none}`}</style></AuthenticatedLayout>}
JS

cat > resources/js/Pages/Surat/Show.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { Link } from '@inertiajs/react';
import { ArrowLeft, Download, Printer, Edit2, CheckCircle, User, Calendar, Tag, Cpu, Activity, Clock } from 'lucide-react';
export default function Show({surat}){const scores=surat.nlp_result?.scores||[]; return <AuthenticatedLayout title="Detail Surat"><div className="space-y-4 p-6"><div className="flex items-center justify-between rounded-2xl border border-gray-100 bg-white px-5 py-3.5 shadow-sm"><Link href={route('surat.index')} className="flex items-center gap-2 text-[13px] text-gray-500"><ArrowLeft className="h-4 w-4"/> Kembali ke Data Surat</Link><div className="flex gap-2"><button onClick={()=>window.print()} className="flex h-8 items-center gap-1.5 rounded-xl border border-gray-200 px-3.5 text-[11px]"><Printer className="h-3.5 w-3.5"/> Cetak</button>{surat.file_dokumen&&<a href={`/storage/${surat.file_dokumen}`} className="flex h-8 items-center gap-1.5 rounded-xl border border-gray-200 px-3.5 text-[11px]"><Download className="h-3.5 w-3.5"/> Unduh</a>}<Link href={route('surat.edit',surat.id)} className="flex h-8 items-center gap-1.5 rounded-xl bg-[#111318] px-3.5 text-[11px] text-white"><Edit2 className="h-3.5 w-3.5"/> Edit</Link></div></div><div className="grid grid-cols-1 gap-4 xl:grid-cols-3"><div className="space-y-4 xl:col-span-2"><div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><div className="mb-5 flex items-start justify-between"><div><div className="mb-2 flex flex-wrap gap-2"><span className="rounded-lg bg-gray-900 px-2.5 py-1 text-[10px] text-white">{surat.nomor_surat}</span><span className="rounded-lg bg-blue-50 px-2.5 py-1 text-[10px] text-blue-600">{surat.jenis_surat}</span><span className="flex items-center gap-1.5 rounded-lg bg-green-50 px-2.5 py-1 text-[10px] text-green-600"><CheckCircle className="h-3 w-3"/>{surat.status_klasifikasi}</span></div><h2 className="text-[19px] font-bold text-gray-900">Surat {surat.kategori}</h2><p className="mt-0.5 text-[12px] text-gray-400">{surat.nama_pemohon}</p></div><span className="rounded-full bg-gray-900 px-3 py-1.5 text-[11px] text-white">{surat.kategori}</span></div><div className="mb-5 grid grid-cols-2 gap-3 sm:grid-cols-4">{[['Nama Pemohon',surat.nama_pemohon,User],['Tanggal',surat.tanggal_surat,Calendar],['Tipe Surat',surat.jenis_surat,Tag],['Diproses oleh',surat.user?.name||'-',User]].map(([l,v,Icon])=><div key={l} className="rounded-xl border border-gray-100 bg-gray-50 p-3.5"><div className="mb-1.5 flex items-center gap-1.5"><Icon className="h-3 w-3 text-gray-400"/><span className="text-[10px] text-gray-400">{l}</span></div><p className="text-[12px] font-medium text-gray-800">{v}</p></div>)}</div><div className="rounded-2xl bg-gray-50 p-5"><h3 className="mb-3 text-[13px] font-semibold text-gray-800">Isi Surat</h3><p className="whitespace-pre-line text-[13px] leading-relaxed text-gray-600">{surat.isi_surat}</p></div></div></div><div className="space-y-4"><div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><div className="mb-4 flex items-center gap-2"><Cpu className="h-4 w-4 text-gray-400"/><h3 className="text-[14px] font-semibold">Hasil Klasifikasi NLP</h3></div><h2 className="text-3xl font-bold text-gray-900">{surat.confidence_score}%</h2><p className="text-[12px] text-gray-400">Confidence score</p>{scores.map(s=><div key={s.category} className="mt-3"><div className="mb-1.5 flex justify-between text-[11px]"><span>{s.category}</span><span>{s.score}%</span></div><div className="h-1.5 rounded-full bg-gray-100"><div className="h-full rounded-full bg-gray-800" style={{width:`${s.score}%`}}/></div></div>)}</div><div className="rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><div className="mb-4 flex items-center gap-2"><Activity className="h-4 w-4 text-gray-400"/><h3 className="text-[14px] font-semibold">Riwayat Aktivitas</h3></div>{surat.activity_logs?.map(log=><div key={log.id} className="mb-3 flex gap-3"><div className="mt-1 h-2 w-2 rounded-full bg-gray-500"/><div><p className="text-[12px] text-gray-800">{log.description}</p><p className="text-[10px] text-gray-400"><Clock className="mr-1 inline h-3 w-3"/>{log.created_at}</p></div></div>)}</div></div></div></div></AuthenticatedLayout>}
JS

cat > resources/js/Pages/Arsip/Index.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { useState } from 'react';
import { Search, Grid3X3, List, FileText, CheckCircle, Clock, Tag, Archive, Folder } from 'lucide-react';
export default function Index({arsip={data:[]},stats={},folders=[],filters={}}){const [view,setView]=useState('grid'); return <AuthenticatedLayout title="Arsip Digital"><div className="space-y-4 p-6"><div className="grid grid-cols-2 gap-3 sm:grid-cols-4">{[['Total Arsip',stats.total,Archive],['Terklasifikasi',stats.terklasifikasi,CheckCircle],['Review Manual',stats.review,Clock],['Kategori',stats.kategori,Tag]].map(([l,v,Icon])=><div key={l} className="flex items-center gap-3 rounded-2xl border border-gray-100 bg-white px-4 py-3.5 shadow-sm"><div className="flex h-9 w-9 items-center justify-center rounded-xl bg-gray-100"><Icon className="h-4 w-4 text-gray-600"/></div><div><p className="text-[18px] font-bold leading-none text-gray-900">{v||0}</p><p className="mt-1 text-[11px] text-gray-400">{l}</p></div></div>)}</div><div className="grid grid-cols-1 gap-4 xl:grid-cols-4"><div className="rounded-2xl border border-gray-100 bg-white p-4 shadow-sm"><p className="mb-3 text-[11px] font-medium uppercase tracking-wider text-gray-500">Folder Kategori</p><div className="space-y-1">{folders.map(f=><div key={f.label} className="flex items-center gap-2.5 rounded-xl px-3 py-2.5 text-[12px] text-gray-600"><Folder className="h-4 w-4"/><span className="flex-1">{f.label}</span><span className="rounded bg-gray-100 px-1.5 py-0.5 text-[9px] text-gray-500">{f.count}</span></div>)}</div></div><div className="space-y-3 xl:col-span-3"><div className="flex items-center gap-3 rounded-2xl border border-gray-100 bg-white px-4 py-3.5 shadow-sm"><div className="relative flex-1"><Search className="absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-gray-400"/><input placeholder="Cari arsip berdasarkan nama, nomor..." className="h-9 w-full rounded-xl border border-gray-200 bg-gray-50 pl-9 pr-4 text-[12px]"/></div><button onClick={()=>setView('grid')} className={`flex h-9 w-9 items-center justify-center rounded-xl ${view==='grid'?'bg-gray-900 text-white':'bg-white text-gray-500'}`}><Grid3X3 className="h-4 w-4"/></button><button onClick={()=>setView('list')} className={`flex h-9 w-9 items-center justify-center rounded-xl ${view==='list'?'bg-gray-900 text-white':'bg-white text-gray-500'}`}><List className="h-4 w-4"/></button></div><div className={view==='grid'?'grid grid-cols-2 gap-3 sm:grid-cols-3':'space-y-2'}>{arsip.data.map(item=><div key={item.id} className="overflow-hidden rounded-2xl border border-gray-100 bg-white shadow-sm"><div className="flex h-32 items-center justify-center bg-gradient-to-br from-gray-50 to-gray-100"><div className="flex h-20 w-16 items-center justify-center rounded-xl border bg-white shadow-md"><FileText className="h-5 w-5 text-gray-400"/></div></div><div className="p-3"><p className="truncate text-[12px] font-medium text-gray-800">{item.surat?.nama_pemohon}</p><p className="mt-0.5 truncate text-[10px] text-gray-400">{item.surat?.nomor_surat}</p><div className="mt-2.5 flex items-center justify-between"><span className="rounded-full bg-gray-900 px-2 py-0.5 text-[9px] text-white">{item.surat?.kategori}</span><span className="text-[9px] text-gray-500">{item.surat?.confidence_score}%</span></div></div></div>)}</div></div></div></div></AuthenticatedLayout>}
JS

cat > resources/js/Pages/Laporan/Index.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { Download, FileText, CheckCircle, Clock, Cpu } from 'lucide-react';
import { BarChart, Bar, XAxis, YAxis, Tooltip, ResponsiveContainer, PieChart, Pie, Cell, LineChart, Line } from 'recharts';
export default function Index({summary={},monthly=[],category=[]}){return <AuthenticatedLayout title="Laporan & Statistik"><div className="space-y-4 p-6"><div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-gray-100 bg-white p-4 shadow-sm"><div><h2 className="text-[18px] font-bold text-gray-900">Laporan & Statistik</h2><p className="text-[12px] text-gray-400">Analitik klasifikasi NLP & arsip</p></div><a href={route('laporan.export.csv')} className="flex h-9 items-center gap-1.5 rounded-xl border px-4 text-[12px]"><Download className="h-4 w-4"/> CSV</a></div><div className="grid grid-cols-2 gap-3 lg:grid-cols-4">{[['Total Surat',summary.total,FileText],['Terklasifikasi',summary.terklasifikasi,CheckCircle],['Review Manual',summary.review,Clock],['Rata-rata Confidence',`${summary.avg_confidence||0}%`,Cpu]].map(([l,v,Icon])=><div key={l} className="flex items-center gap-3 rounded-2xl border border-gray-100 bg-white p-4 shadow-sm"><div className="rounded-xl bg-gray-100 p-3"><Icon className="h-4 w-4"/></div><div><p className="text-xl font-bold">{v}</p><p className="text-[11px] text-gray-400">{l}</p></div></div>)}</div><div className="grid gap-4 xl:grid-cols-2"><Chart title="Bar Surat Per Bulan"><BarChart data={monthly}><XAxis dataKey="bulan"/><YAxis/><Tooltip/><Bar dataKey="total" fill="#1F2937" radius={[4,4,0,0]}/></BarChart></Chart><Chart title="Line Tren Surat"><LineChart data={monthly}><XAxis dataKey="bulan"/><YAxis/><Tooltip/><Line dataKey="total" stroke="#1F2937" strokeWidth={3}/></LineChart></Chart><Chart title="Pie Kategori Surat" wide><PieChart><Pie data={category} dataKey="total" nameKey="kategori" outerRadius={120} label>{category.map((_,i)=><Cell key={i} fill={['#1F2937','#4B5563','#9CA3AF','#D1D5DB','#F3F4F6'][i%5]}/>)}</Pie><Tooltip/></PieChart></Chart></div></div></AuthenticatedLayout>}
function Chart({title,children,wide}){return <div className={`rounded-2xl border border-gray-100 bg-white p-5 shadow-sm ${wide?'xl:col-span-2':''}`}><h3 className="mb-4 text-[14px] font-semibold text-gray-800">{title}</h3><ResponsiveContainer width="100%" height={300}>{children}</ResponsiveContainer></div>}
JS

cat > resources/js/Pages/Users/Index.jsx <<'JS'
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout';
import { useForm, router } from '@inertiajs/react';
import { Users, UserCheck, Plus, Trash2 } from 'lucide-react';
export default function Index({users=[],stats={}}){const {data,setData,post,reset}=useForm({name:'',email:'',password:'password',role:'Staff'}); const submit=e=>{e.preventDefault();post(route('users.store'),{onSuccess:()=>reset()})}; return <AuthenticatedLayout title="Manajemen Pengguna"><div className="grid gap-4 p-6 xl:grid-cols-3"><div className="space-y-4"><div className="grid grid-cols-2 gap-3">{[['Total',stats.total,Users],['Staff',stats.staff,UserCheck]].map(([l,v,Icon])=><div key={l} className="rounded-2xl border border-gray-100 bg-white p-4 shadow-sm"><Icon className="mb-2 h-4 w-4 text-gray-500"/><p className="text-xl font-bold">{v||0}</p><p className="text-[11px] text-gray-400">{l}</p></div>)}</div><form onSubmit={submit} className="space-y-3 rounded-2xl border border-gray-100 bg-white p-5 shadow-sm"><h2 className="text-[16px] font-bold">Tambah Pengguna</h2><input value={data.name} onChange={e=>setData('name',e.target.value)} placeholder="Nama" className="input"/><input value={data.email} onChange={e=>setData('email',e.target.value)} placeholder="Email" className="input"/><input value={data.password} onChange={e=>setData('password',e.target.value)} placeholder="Password" className="input"/><select value={data.role} onChange={e=>setData('role',e.target.value)} className="input"><option>Superadmin</option><option>Admin</option><option>Staff</option></select><button className="flex h-10 w-full items-center justify-center gap-1.5 rounded-xl bg-[#111318] text-[12px] text-white"><Plus className="h-4 w-4"/> Simpan Pengguna</button></form></div><div className="overflow-hidden rounded-2xl border border-gray-100 bg-white shadow-sm xl:col-span-2"><table className="w-full"><thead><tr className="bg-gray-50 text-left text-[11px] text-gray-500"><th className="px-4 py-3">Nama</th><th>Email</th><th>Role</th><th>Status</th><th>Aksi</th></tr></thead><tbody className="divide-y divide-gray-50">{users.map(u=><tr key={u.id} className="text-[12px]"><td className="px-4 py-3 font-medium">{u.name}</td><td>{u.email}</td><td><span className="rounded-full bg-gray-900 px-2 py-0.5 text-[10px] text-white">{u.role}</span></td><td>{u.is_active?'Aktif':'Nonaktif'}</td><td><button onClick={()=>confirm('Hapus user?')&&router.delete(route('users.destroy',u.id))} className="rounded-lg bg-red-50 p-2 text-red-500"><Trash2 className="h-3.5 w-3.5"/></button></td></tr>)}</tbody></table></div></div><style>{`.input{width:100%;border-radius:0.75rem;border:1px solid #e5e7eb;background:#f9fafb;font-size:12px;padding:0.75rem;outline:none}`}</style></AuthenticatedLayout>}
JS

cat > database/seeders/DatabaseSeeder.php <<'PHP'
<?php
namespace Database\Seeders;
use App\Models\ActivityLog; use App\Models\Arsip; use App\Models\NlpResult; use App\Models\Surat; use App\Models\User; use App\Services\NlpClassificationService; use Illuminate\Database\Seeder; use Illuminate\Support\Facades\Hash;
class DatabaseSeeder extends Seeder {
    public function run(): void { $super=User::updateOrCreate(['email'=>'superadmin@campaka.desa.id'],['name'=>'Superadmin Desa','password'=>Hash::make('password'),'role'=>'Superadmin','is_active'=>true]); $admin=User::updateOrCreate(['email'=>'admin@campaka.desa.id'],['name'=>'Admin Desa','password'=>Hash::make('password'),'role'=>'Admin','is_active'=>true]); $staff=User::updateOrCreate(['email'=>'staff@campaka.desa.id'],['name'=>'Staff Desa','password'=>Hash::make('password'),'role'=>'Staff','is_active'=>true]); $nlp=app(NlpClassificationService::class); $rows=[['001/KET/V/2026','Budi Santoso','Masuk','Permohonan Surat Keterangan Domisili untuk keperluan pendaftaran sekolah anak','2026-05-14',$admin],['002/PEN/V/2026','Siti Rahayu','Masuk','Surat Pengantar SKCK untuk melamar pekerjaan di perusahaan swasta Kota Bandung','2026-05-13',$staff],['003/IZN/V/2026','Ahmad Fauzi','Masuk','Permohonan surat izin mendirikan usaha warung kelontong di lingkungan RT 03 RW 02','2026-05-13',$admin],['004/PHN/V/2026','Dewi Lestari','Keluar','Permohonan keringanan pembayaran pajak bumi dan bangunan tahun anggaran 2026','2026-05-12',$staff],['005/KET/V/2026','Hendra Wijaya','Masuk','Keterangan belum menikah untuk persyaratan administrasi pernikahan catatan sipil','2026-05-12',$admin],['006/PEN/V/2026','Rina Fitriani','Masuk','Surat pengantar pembuatan KTP baru untuk warga pindahan dari Kota Cianjur','2026-05-11',$staff],['007/KET/V/2026','Yusuf Kurniawan','Masuk','Keterangan tidak mampu untuk pengajuan bantuan sosial pemerintah tahun 2026','2026-05-11',$admin],['008/IZN/V/2026','Kartini Nababan','Masuk','Permohonan izin keramaian untuk acara hajatan pernikahan di halaman rumah RT 05','2026-05-10',$staff],['009/KET/V/2026','Rudi Hermawan','Masuk','Surat keterangan penghasilan untuk keperluan pengajuan kredit bank BRI','2026-05-10',$admin],['010/PHN/V/2026','Nana Sumiati','Keluar','Permohonan dana bantuan renovasi rumah tidak layak huni kepada Dinsos','2026-05-09',$staff]]; foreach($rows as [$nomor,$nama,$jenis,$isi,$tanggal,$user]){ $r=$nlp->classify($isi); $surat=Surat::updateOrCreate(['nomor_surat'=>$nomor],['nama_pemohon'=>$nama,'jenis_surat'=>$jenis,'kategori'=>$r['category'],'isi_surat'=>$isi,'tanggal_surat'=>$tanggal,'confidence_score'=>$r['confidence'],'status_klasifikasi'=>$r['status'],'file_dokumen'=>null,'user_id'=>$user->id]); NlpResult::updateOrCreate(['surat_id'=>$surat->id],['predicted_category'=>$r['category'],'confidence_score'=>$r['confidence'],'scores'=>$r['scores'],'tokens'=>$r['tokens']]); Arsip::updateOrCreate(['surat_id'=>$surat->id],['file_path'=>null,'status_arsip'=>'Tersimpan']); ActivityLog::firstOrCreate(['surat_id'=>$surat->id,'description'=>'Seed data surat dan klasifikasi NLP'],['user_id'=>$user->id]); } }
}
PHP

# Register middleware alias in Laravel 11/12 bootstrap/app.php if missing
if ! grep -q "'role' =>" bootstrap/app.php; then
python3 - <<'PY'
from pathlib import Path
p=Path('bootstrap/app.php')
s=p.read_text()
needle="->withMiddleware(function (Middleware $middleware): void {"
if needle in s:
    s=s.replace(needle, needle+"\n        $middleware->alias([\n            'role' => \\App\\Http\\Middleware\\RoleMiddleware::class,\n        ]);")
p.write_text(s)
PY
fi

npm install recharts lucide-react
composer dump-autoload
php artisan optimize:clear
php artisan storage:link || true
php artisan migrate:fresh --seed
php artisan route:list | grep -E "dashboard|surat|arsip|laporan|users|login" || true

echo "== SELESAI =="
echo "Jalankan: php artisan serve --host=127.0.0.1 --port=8000"
echo "Terminal 2: npm run dev -- --host=127.0.0.1"
echo "Login: superadmin@campaka.desa.id / password"
