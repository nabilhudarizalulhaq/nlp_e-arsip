<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('surat', function (Blueprint $table) {
            $table->id();
            $table->string('nomor_surat')->unique();
            $table->string('nama_pemohon');
            $table->enum('jenis_surat', ['Masuk', 'Keluar']);
            $table->enum('kategori', ['Keterangan', 'Pengantar', 'Perizinan', 'Permohonan', 'Lainnya'])->default('Lainnya');
            $table->longText('isi_surat');
            $table->date('tanggal_surat')->nullable();
            $table->decimal('confidence_score', 5, 2)->default(0);
            $table->enum('status_klasifikasi', ['Terklasifikasi', 'Review Manual'])->default('Review Manual');
            $table->string('file_dokumen')->nullable();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('surat');
    }
};
