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
