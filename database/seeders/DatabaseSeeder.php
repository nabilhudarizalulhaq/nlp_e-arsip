<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            UserSeeder::class,
            SuratSeeder::class,
            NlpResultSeeder::class,
            ArsipSeeder::class,
            ActivityLogSeeder::class,
        ]);
    }
}
