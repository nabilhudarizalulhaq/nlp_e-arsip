<?php

namespace Database\Seeders;

use App\Models\Arsip;
use App\Models\Surat;
use Illuminate\Database\Seeder;

class ArsipSeeder extends Seeder
{
    public function run(): void
    {
        foreach (Surat::all() as $surat) {
            Arsip::updateOrCreate(
                ['surat_id' => $surat->id],
                [
                    'file_path' => $surat->file_dokumen,
                    'status_arsip' => 'Tersimpan',
                ]
            );
        }
    }
}
