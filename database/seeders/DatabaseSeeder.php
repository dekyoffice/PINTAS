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
<<<<<<< HEAD
            ['id' => 1, 'nama_bidang' => 'Bidang Informasi Publik', 'created_at' => now(), 'updated_at' => now()],
            ['id' => 2, 'nama_bidang' => 'Bidang Komunikasi Publik', 'created_at' => now(), 'updated_at' => now()],
            ['id' => 3, 'nama_bidang' => 'Bidang Aplikasi Informatika', 'created_at' => now(), 'updated_at' => now()],
            ['id' => 4, 'nama_bidang' => 'Bidang Persandian dan Statistik', 'created_at' => now(), 'updated_at' => now()],
=======
            ['nama_bidang' => 'Bidang Jaringan'],
            ['nama_bidang' => 'Bidang Aplikasi'],
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
        ]);

        // Insert Master Layanan
        DB::table('layanan')->insert([
<<<<<<< HEAD
            ['nama_layanan' => 'Perbaikan Jaringan', 'status_aktif' => true, 'created_at' => now(), 'updated_at' => now()],
            ['nama_layanan' => 'Pembuatan Akun', 'status_aktif' => true, 'created_at' => now(), 'updated_at' => now()],
        ]);

        // Akun Admin
=======
            ['nama_layanan' => 'Perbaikan Jaringan', 'status_aktif' => true],
            ['nama_layanan' => 'Pembuatan Akun', 'status_aktif' => true],
        ]);

        // Membuat akun perdana untuk Admin
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
        User::create([
            'name' => 'Administrator',
            'username' => 'admin',
            'email' => 'admin@pintas.com',
            'password' => Hash::make('password123'),
            'role' => 'admin',
        ]);
<<<<<<< HEAD

        // Akun Front Desk
=======
        
        // Opsional: Membuat akun dummy untuk Front Desk dan Staf
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
        User::create([
            'name' => 'Petugas Front Desk',
            'username' => 'frontdesk',
            'email' => 'frontdesk@pintas.com',
            'password' => Hash::make('password123'),
            'role' => 'front_desk',
        ]);
<<<<<<< HEAD

        // Staf Bidang Aplikasi Informatika
        User::create([
            'name' => 'Staf Bidang Aplikasi Informatika',
=======
        
        User::create([
            'name' => 'Staf Bidang Jaringan',
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
            'username' => 'staf',
            'email' => 'staf@pintas.com',
            'password' => Hash::make('password123'),
            'role' => 'staf_bidang',
<<<<<<< HEAD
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
=======
            'bidang_id' => 1,
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
        ]);
    }
}
