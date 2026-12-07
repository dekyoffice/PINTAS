<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Layanan extends Model
{
    protected $table = 'layanan';

    protected $fillable = [
        'nama_layanan',
        'status_aktif',
    ];

    protected $casts = [
        'status_aktif' => 'boolean',
    ];

    /**
     * Relasi ke tiket pengaduan
     */
    public function tickets(): HasMany
    {
        return $this->hasMany(Ticket::class, 'id_layanan');
    }

    /**
     * Scope untuk mengambil hanya layanan yang aktif
     */
    public function scopeAktif($query)
    {
        return $query->where('status_aktif', true);
    }

    /**
     * Mengambil seluruh layanan yang aktif terurut abjad (sesuai Class Diagram UML)
     *
     * @return \Illuminate\Database\Eloquent\Collection<int, static>
     */
    public static function getLayananAktif()
    {
        return static::where('status_aktif', true)->orderBy('nama_layanan', 'asc')->get();
    }

    /**
     * Membalik status aktif/nonaktif layanan (sesuai Class Diagram UML)
     */
    public function toggleStatusAktif(): bool
    {
        $this->status_aktif = !$this->status_aktif;
        return $this->save();
    }
}
