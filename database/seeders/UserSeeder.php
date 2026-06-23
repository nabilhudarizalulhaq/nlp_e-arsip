<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'superadmin@campaka.desa.id'],
            [
                'name' => 'Super Admin',
                'email' => 'superadmin@campaka.desa.id',
                'password' => Hash::make('password'),
                'role' => 'superadmin',
                'is_active' => true,
            ]
        );

        User::updateOrCreate(
            ['email' => 'admin@campaka.desa.id'],
            [
                'name' => 'Admin Desa',
                'email' => 'admin@campaka.desa.id',
                'password' => Hash::make('password'),
                'role' => 'admin',
                'is_active' => true,
            ]
        );

        User::updateOrCreate(
            ['email' => 'staff@campaka.desa.id'],
            [
                'name' => 'Staff Desa',
                'email' => 'staff@campaka.desa.id',
                'password' => Hash::make('password'),
                'role' => 'staff',
                'is_active' => true,
            ]
        );
    }
}