<?php

namespace App\Services;

use App\Models\Layanan;

class CatalogResolver
{
    /**
     * Menghasilkan teks daftar katalog layanan yang aktif untuk pesan WhatsApp
     *
     * @return string
     */
    public static function getFormattedCatalogText(): string
    {
        $activeServices = Layanan::getLayananAktif();

        if ($activeServices->isEmpty()) {
            return "1. Layanan Umum";
        }

        $lines = [];
        foreach ($activeServices->values() as $index => $layanan) {
            $num = $index + 1;
            $lines[] = "{$num}. {$layanan->nama_layanan}";
        }

        return implode("\n", $lines);
    }

    /**
     * Mengambil model Layanan berdasarkan input nomor katalog urutan / nama layanan
     *
     * @param string|int $input
     * @return Layanan
     */
    public static function resolveCategory(string|int $input): Layanan
    {
        $inputStr = trim((string)$input);
        $activeServices = Layanan::getLayananAktif()->values();

        // 1. Cek nomor urut indeks katalog pada pesan WhatsApp (1 s.d. N)
        if (is_numeric($inputStr)) {
            $index = (int)$inputStr;
            if ($index >= 1 && $index <= $activeServices->count()) {
                return $activeServices->get($index - 1);
            }

            // Jika nomor berupa ID database langsung
            $byId = Layanan::find($index);
            if ($byId) {
                return $byId;
            }
        }

        // 2. Cek pencarian berdasarkan kemiripan nama dari layanan aktif
        foreach ($activeServices as $layanan) {
            if (stripos($inputStr, $layanan->nama_layanan) !== false || stripos($layanan->nama_layanan, $inputStr) !== false) {
                return $layanan;
            }
        }

        // 3. Cek pencarian teks di database umum
        $existing = Layanan::where('nama_layanan', 'like', "%{$inputStr}%")->first();
        if ($existing) {
            return $existing;
        }

        // 4. Fallback ke layanan aktif pertama atau buat otomatis
        return $activeServices->first()
            ?? Layanan::where('status_aktif', true)->first()
            ?? Layanan::firstOrCreate(['nama_layanan' => 'Layanan Umum'], ['status_aktif' => true]);
    }
}
