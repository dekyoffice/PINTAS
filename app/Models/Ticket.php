<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Ticket extends Model
{
    protected $fillable = [
        'user_id',
        'nomor_wa',
        'nama_pemohon',
        'keluhan',
        'id_layanan',
        'id_kategori_api',
        'status',
        'assigned_at',
    ];

    protected $casts = [
        'assigned_at' => 'datetime',
    ];

    /**
     * Accessor untuk kompatibilitas transisi kode yang membaca id_kategori_api
     */
    public function getIdKategoriApiAttribute()
    {
        return $this->attributes['id_layanan'] ?? null;
    }

    /**
     * Mutator untuk kompatibilitas transisi kode yang mengisi id_kategori_api
     */
    public function setIdKategoriApiAttribute($value): void
    {
        $this->attributes['id_layanan'] = $value;
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    /**
     * Relasi ke master Layanan (Sesuai Class Diagram UML)
     */
    public function layanan(): BelongsTo
    {
        return $this->belongsTo(Layanan::class, 'id_layanan');
    }

    /**
     * Alias kompatibilitas transisi ke relasi layanan()
     */
    public function kategori(): BelongsTo
    {
        return $this->layanan();
    }

    public function riwayat(): HasMany
    {
        return $this->hasMany(RiwayatTiket::class, 'ticket_id');
    }

    public function waLogs(): HasMany
    {
        return $this->hasMany(WaLog::class, 'ticket_id')->orderBy('created_at', 'asc');
    }

    public function lampiran(): HasMany
    {
        return $this->hasMany(LampiranTiket::class, 'ticket_id');
    }
}
