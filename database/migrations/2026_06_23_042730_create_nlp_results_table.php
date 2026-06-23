<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nlp_results', function (Blueprint $table) {
            $table->id();
            $table->foreignId('surat_id')->constrained('surat')->cascadeOnDelete();
            $table->longText('preprocessed_text')->nullable();
            $table->json('tokens')->nullable();
            $table->json('scores')->nullable();
            $table->string('predicted_category')->nullable();
            $table->decimal('confidence_score', 5, 2)->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('nlp_results');
    }
};
