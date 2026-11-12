<?php

namespace App\Models;

/**
 * Class KategoriLayanan
 * 
 * Alias kompatibilitas transisi ke model Layanan.
 * Menggunakan tabel 'layanan' dan mewarisi seluruh method Layanan.
 */
class KategoriLayanan extends Layanan
{
    protected $table = 'layanan';
}
