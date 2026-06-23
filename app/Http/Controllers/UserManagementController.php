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
