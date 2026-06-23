<?php

namespace Database\Seeders;

use App\Models\Surat;
use App\Models\User;
use Illuminate\Database\Seeder;

class SuratSeeder extends Seeder
{
    public function run(): void
    {
        $admin = User::query()
            ->where('role', 'admin')
            ->first();

        $staff = User::query()
            ->where('role', 'staff')
            ->first();

        $fallbackUser = User::query()->first();

        if ($fallbackUser === null) {
            return;
        }

        $adminId = $admin !== null ? $admin->id : $fallbackUser->id;
        $staffId = $staff !== null ? $staff->id : $fallbackUser->id;

        $data = [
            [
                'nomor_surat' => '001/KET/V/2026',
                'nama_pemohon' => 'Budi Santoso',
                'jenis_surat' => 'Masuk',
                'kategori' => 'Keterangan',
                'isi_surat' => 'Permohonan Surat Keterangan Domisili untuk keperluan pendaftaran sekolah anak.',
                'tanggal_surat' => '2026-05-14',
                'confidence_score' => 97.3,
                'status_klasifikasi' => 'Terklasifikasi',
                'file_dokumen' => null,
                'user_id' => $adminId,
            ],
            [
                'nomor_surat' => '002/PEN/V/2026',
                'nama_pemohon' => 'Siti Rahayu',
                'jenis_surat' => 'Masuk',
                'kategori' => 'Pengantar',
                'isi_surat' => 'Surat Pengantar SKCK untuk melamar pekerjaan di perusahaan swasta.',
                'tanggal_surat' => '2026-05-13',
                'confidence_score' => 94.1,
                'status_klasifikasi' => 'Terklasifikasi',
                'file_dokumen' => null,
                'user_id' => $staffId,
            ],
            [
                'nomor_surat' => '003/IZN/V/2026',
                'nama_pemohon' => 'Ahmad Fauzi',
                'jenis_surat' => 'Masuk',
                'kategori' => 'Perizinan',
                'isi_surat' => 'Permohonan surat izin mendirikan usaha warung kelontong di lingkungan RT 03 RW 02.',
                'tanggal_surat' => '2026-05-13',
                'confidence_score' => 88.5,
                'status_klasifikasi' => 'Review Manual',
                'file_dokumen' => null,
                'user_id' => $adminId,
            ],
            [
                'nomor_surat' => '004/PHN/V/2026',
                'nama_pemohon' => 'Dewi Lestari',
                'jenis_surat' => 'Keluar',
                'kategori' => 'Permohonan',
                'isi_surat' => 'Permohonan keringanan pembayaran pajak bumi dan bangunan tahun anggaran 2026.',
                'tanggal_surat' => '2026-05-12',
                'confidence_score' => 95.2,
                'status_klasifikasi' => 'Terklasifikasi',
                'file_dokumen' => null,
                'user_id' => $staffId,
            ],
        ];

        foreach ($data as $item) {
            Surat::query()->updateOrCreate(
                ['nomor_surat' => $item['nomor_surat']],
                $item
            );
        }
    }
}