<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Surat extends Model
{
    use HasFactory;

    protected $table = 'surat';

    protected $fillable = [
        'nomor_surat',
        'nama_pemohon',
        'jenis_surat',
        'kategori',
        'isi_surat',
        'tanggal_surat',
        'confidence_score',
        'status_klasifikasi',
        'file_dokumen',
        'user_id',
    ];

    protected $casts = [
        'tanggal_surat' => 'date:Y-m-d',
        'confidence_score' => 'float',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function nlpResult()
    {
        return $this->hasOne(NlpResult::class);
    }

    public function activityLogs()
    {
        return $this->hasMany(ActivityLog::class);
    }

    public function arsip()
    {
        return $this->hasOne(Arsip::class);
    }
}