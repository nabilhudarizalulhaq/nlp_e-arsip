<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Database\Seeders\UserSeeder;
use Database\Seeders\ActivityLogSeeder;
use Database\Seeders\SuratSeeder;
use Database\Seeders\ArsipSeeder;
use Database\Seeders\NlpResultSeeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            UserSeeder::class,
            // ActivityLogSeeder::class,
            // SuratSeeder::class,
            // ArsipSeeder::class,
            // NlpResultSeeder::class,
        ]);
    }
}