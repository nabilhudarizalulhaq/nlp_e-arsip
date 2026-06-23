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
