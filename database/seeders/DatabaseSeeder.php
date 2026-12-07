<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\DB;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        // Insert Bidang Staf
        DB::table('bidang_staf')->insert([
            ['id' => 1, 'nama_bidang' => 'Bidang Informasi Publik', 'created_at' => now(), 'updated_at' => now()],
            ['id' => 2, 'nama_bidang' => 'Bidang Komunikasi Publik', 'created_at' => now(), 'updated_at' => now()],
            ['id' => 3, 'nama_bidang' => 'Bidang Aplikasi Informatika', 'created_at' => now(), 'updated_at' => now()],
            ['id' => 4, 'nama_bidang' => 'Bidang Persandian dan Statistik', 'created_at' => now(), 'updated_at' => now()],
        ]);

        // Insert Master Layanan
        DB::table('layanan')->insert([
            ['nama_layanan' => 'Perbaikan Jaringan', 'status_aktif' => true, 'created_at' => now(), 'updated_at' => now()],
            ['nama_layanan' => 'Pembuatan Akun', 'status_aktif' => true, 'created_at' => now(), 'updated_at' => now()],
        ]);

        // Akun Admin
        User::create([
            'name' => 'Administrator',
            'username' => 'admin',
            'email' => 'admin@pintas.com',
            'password' => Hash::make('password123'),
            'role' => 'admin',
        ]);

        // Akun Front Desk
        User::create([
            'name' => 'Petugas Front Desk',
            'username' => 'frontdesk',
            'email' => 'frontdesk@pintas.com',
            'password' => Hash::make('password123'),
            'role' => 'front_desk',
        ]);

        // Staf Bidang Aplikasi Informatika
        User::create([
            'name' => 'Staf Bidang Aplikasi Informatika',
            'username' => 'staf',
            'email' => 'staf@pintas.com',
            'password' => Hash::make('password123'),
            'role' => 'staf_bidang',
            'bidang_id' => 3,
        ]);

        // Staf 2 Bidang Aplikasi Informatika
        User::create([
            'name' => 'Staf 2 Bidang Aplikasi Informatika',
            'username' => 'staf2',
            'email' => 'staf2@pintas.com',
            'password' => Hash::make('password123'),
            'role' => 'staf_bidang',
            'bidang_id' => 3,
        ]);
    }
}
