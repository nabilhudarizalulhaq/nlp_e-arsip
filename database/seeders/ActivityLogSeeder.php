<?php

namespace Database\Seeders;

use App\Models\ActivityLog;
use App\Models\Surat;
use Illuminate\Database\Seeder;

class ActivityLogSeeder extends Seeder
{
    public function run(): void
    {
        foreach (Surat::with('user')->get() as $surat) {
            ActivityLog::updateOrCreate(
                [
                    'surat_id' => $surat->id,
                    'description' => 'Surat diinput ke sistem dan diklasifikasikan oleh NLP Engine',
                ],
                [
                    'user_id' => $surat->user_id,
                ]
            );

            ActivityLog::updateOrCreate(
                [
                    'surat_id' => $surat->id,
                    'description' => 'Surat disimpan ke arsip digital',
                ],
                [
                    'user_id' => $surat->user_id,
                ]
            );
        }
    }
}
