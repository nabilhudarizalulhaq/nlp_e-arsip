<?php

namespace Database\Seeders;

use App\Models\NlpResult;
use App\Models\Surat;
use Illuminate\Database\Seeder;

class NlpResultSeeder extends Seeder
{
    public function run(): void
    {
        foreach (Surat::all() as $surat) {
            NlpResult::updateOrCreate(
                ['surat_id' => $surat->id],
                [
                    'predicted_category' => $surat->kategori,
                    'confidence_score' => $surat->confidence_score,
                    'scores' => [
                        ['category' => 'Keterangan', 'score' => $surat->kategori === 'Keterangan' ? $surat->confidence_score : 42.1],
                        ['category' => 'Pengantar', 'score' => $surat->kategori === 'Pengantar' ? $surat->confidence_score : 36.4],
                        ['category' => 'Perizinan', 'score' => $surat->kategori === 'Perizinan' ? $surat->confidence_score : 28.7],
                        ['category' => 'Permohonan', 'score' => $surat->kategori === 'Permohonan' ? $surat->confidence_score : 21.5],
                        ['category' => 'Lainnya', 'score' => 8.2],
                    ],
                    'tokens' => explode(' ', strtolower($surat->isi_surat)),
                ]
            );
        }
    }
}
