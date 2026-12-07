<?php

namespace App\Support;

use App\Models\NotifikasiInternal;
use App\Models\RiwayatTiket;
use App\Models\Ticket;
use App\Models\User;
use App\Models\WaLog;

/**
 * Presenter JSON untuk kontrak API aplikasi mobile PINTAS.
 *
 * Backend web milik PINTAS memakai skema & istilah yang berbeda
 * (bidang_staf, layanan, wa_logs, status open/progress/selesai).
 * Kelas ini memetakan data tersebut ke bentuk yang dibaca aplikasi mobile
 * tanpa mengubah tabel, model, atau tampilan web yang sudah ada.
 */
class ApiPresenter
{
    public const STATUS_TO_API = [
        'open' => 'menunggu',
        'progress' => 'diproses',
        'selesai' => 'selesai',
    ];

    public const STATUS_FROM_API = [
        'menunggu' => 'open',
        'open' => 'open',
        'diproses' => 'progress',
        'progress' => 'progress',
        'selesai' => 'selesai',
        'belum_dikategorikan' => 'open',
    ];

    public const ROLE_TO_API = [
        'admin' => 'super_admin',
        'front_desk' => 'pegawai',
        'staf_bidang' => 'anggota_tim',
    ];

    public static function statusToApi(?string $status): string
    {
        return self::STATUS_TO_API[$status] ?? (string) $status;
    }

    public static function statusFromApi(?string $status): ?string
    {
        if ($status === null || $status === '') {
            return null;
        }

        return self::STATUS_FROM_API[$status] ?? $status;
    }

    public static function roleToApi(?string $role): string
    {
        return self::ROLE_TO_API[$role] ?? (string) $role;
    }

    public static function roleFromApi(?string $role): string
    {
        return match ($role) {
            'super_admin', 'admin' => 'admin',
            'pegawai', 'front_desk' => 'front_desk',
            'anggota_tim', 'staf_bidang' => 'staf_bidang',
            default => 'staf_bidang',
        };
    }

    public static function user(?User $user): array
    {
        if (! $user) {
            return [];
        }

        $user->loadMissing('bidangStaf');

        return [
            'id' => $user->id,
            'nama' => $user->name,
            'name' => $user->name,
            'email' => $user->email,
            'username' => $user->username,
            'nip' => null,
            'jabatan' => null,
            'role' => self::roleToApi($user->role),
            'role_asli' => $user->role,
            'tim' => $user->bidangStaf?->nama_bidang,
            'bidang' => $user->bidangStaf?->nama_bidang,
            'tim_id' => $user->bidang_id,
            'bidang_id' => $user->bidang_id,
        ];
    }

    public static function adminUser(?User $user): array
    {
        if (! $user) {
            return [];
        }

        $user->loadMissing('bidangStaf');

        return [
            'id' => $user->id,
            'nama' => $user->name,
            'name' => $user->name,
            'email' => $user->email,
            'username' => $user->username,
            'nip' => null,
            'jabatan' => null,
            'role' => self::roleToApi($user->role),
            'role_asli' => $user->role,
            'status_aktif' => true,
            'tim' => $user->bidang_id ? [
                'id' => $user->bidang_id,
                'nama_tim' => $user->bidangStaf?->nama_bidang ?? ('Bidang #'.$user->bidang_id),
                'nama_bidang' => $user->bidangStaf?->nama_bidang ?? ('Bidang #'.$user->bidang_id),
            ] : null,
            'bidang' => $user->bidang_id ? [
                'id' => $user->bidang_id,
                'nama_bidang' => $user->bidangStaf?->nama_bidang ?? ('Bidang #'.$user->bidang_id),
            ] : null,
            'tim_id' => $user->bidang_id,
            'bidang_id' => $user->bidang_id,
        ];
    }

    public static function bidang(\App\Models\BidangStaf $bidang): array
    {
        return [
            'id' => $bidang->id,
            'nama_bidang' => $bidang->nama_bidang,
            'jumlah_tim' => 0,
            'jumlah_anggota' => $bidang->users()->count(),
        ];
    }

    public static function tim(\App\Models\BidangStaf $bidang): array
    {
        return [
            'id' => $bidang->id,
            'nama_tim' => $bidang->nama_bidang,
            'deskripsi' => null,
            'bidang' => [
                'id' => $bidang->id,
                'nama_bidang' => $bidang->nama_bidang,
            ],
            'jumlah_anggota' => $bidang->users()->count(),
        ];
    }

    public static function kategori(?\App\Models\Layanan $layanan): ?array
    {
        if (! $layanan) {
            return null;
        }

        return [
            'id' => $layanan->id,
            'nama_kategori' => $layanan->nama_layanan,
            'nama_layanan' => $layanan->nama_layanan,
            'status_aktif' => (bool) $layanan->status_aktif,
            'bidang' => null,
            'default_tim' => null,
        ];
    }

    public static function label(?\App\Models\Layanan $layanan): ?array
    {
        if (! $layanan) {
            return null;
        }

        return [
            'id' => $layanan->id,
            'nama_label' => $layanan->nama_layanan,
            'label' => $layanan->nama_layanan,
            'warna' => '#2563EB',
        ];
    }

    public static function ticket(Ticket $ticket): array
    {
        $ticket->loadMissing(['layanan', 'user.bidangStaf', 'waLogs']);

        $logs = $ticket->waLogs;
        $lastLog = $logs->sortByDesc('id')->first();
        $lastPegawaiId = (int) ($logs->where('sender_type', 'pegawai')->max('id') ?? 0);
        $unread = $logs->where('sender_type', 'pemohon')->where('id', '>', $lastPegawaiId)->count();

        $user = $ticket->user;
        $currentTim = null;
        if ($user && $user->bidang_id) {
            $currentTim = [
                'id' => $user->bidang_id,
                'nama_tim' => $user->bidangStaf?->nama_bidang ?? ('Bidang #'.$user->bidang_id),
            ];
        }

        [$jabatan, $opd] = self::parseKeluhan($ticket->keluhan);

        $labels = [];
        if ($ticket->layanan) {
            $labels[] = self::label($ticket->layanan);
        }

        return [
            'id' => $ticket->id,
            'nomor_tiket' => self::nomorTiket($ticket->id),
            'nama_pemohon' => $ticket->nama_pemohon ?: 'Pemohon',
            'nip' => null,
            'jabatan' => $jabatan,
            'opd' => $opd,
            'kabupaten_kota' => '',
            'nomor_hp' => (string) $ticket->nomor_wa,
            'email' => null,
            'kategori' => self::kategori($ticket->layanan),
            'current_tim' => $currentTim,
            'current_pegawai' => $user ? [
                'id' => $user->id,
                'nama' => $user->name,
            ] : null,
            'status' => self::statusToApi($ticket->status),
            'status_asli' => $ticket->status,
            'unread_count' => $unread,
            'last_message' => $lastLog ? self::cleanMessage($lastLog->message) : null,
            'last_message_at' => optional($lastLog?->created_at)->toIso8601String(),
            'closed_at' => $ticket->status === 'selesai'
                ? optional($ticket->updated_at)->toIso8601String()
                : null,
            'created_at' => optional($ticket->created_at)->toIso8601String(),
            'updated_at' => optional($ticket->updated_at)->toIso8601String(),
            'labels' => array_values(array_filter($labels)),
            'priority' => null,
            'has_read' => false,
            'keluhan' => $ticket->keluhan,
            'assigned_at' => optional($ticket->assigned_at)->toIso8601String(),
        ];
    }

    public static function message(WaLog $log, ?Ticket $ticket = null): array
    {
        $foto = self::fotoPath($log->message);
        $pegawai = null;

        if ($log->sender_type === 'pegawai') {
            $user = $ticket?->user;
            $pegawai = $user ? ['id' => $user->id, 'nama' => $user->name] : null;
        }

        return [
            'id' => $log->id,
            'ticket_id' => $log->ticket_id,
            'sender_type' => $log->sender_type,
            'pegawai' => $pegawai,
            'isi_pesan' => self::cleanMessage($log->message),
            'lampiran' => $foto ? url('storage/'.$foto) : null,
            'created_at' => optional($log->created_at)->toIso8601String(),
            'delivered_at' => null,
            'read_at' => null,
        ];
    }

    public static function notification(NotifikasiInternal $notif): array
    {
        $ticketId = null;
        if (preg_match('/#([0-9]+)/', (string) $notif->judul, $m)) {
            $ticketId = (int) $m[1];
        }

        return [
            'id' => $notif->id,
            'type' => 'ticket_assigned',
            'title' => $notif->judul,
            'body' => $notif->judul,
            'ticket_id' => $ticketId,
            'is_read' => (bool) $notif->is_read,
            'created_at' => optional($notif->created_at)->toIso8601String(),
        ];
    }

    public static function activity(RiwayatTiket $riwayat): array
    {
        $riwayat->loadMissing(['ticket', 'user.bidangStaf']);

        return [
            'id' => $riwayat->id,
            'aktivitas' => $riwayat->aksi,
            'deskripsi' => self::aksiLabel($riwayat->aksi).' tiket #'.($riwayat->ticket_id ?? '-'),
            'pegawai' => $riwayat->user?->name,
            'pegawai_id' => $riwayat->user_id,
            'pegawai_role' => $riwayat->user ? self::roleToApi($riwayat->user->role) : null,
            'bidang' => $riwayat->user?->bidangStaf?->nama_bidang,
            'tim' => null,
            'tiket' => $riwayat->ticket_id ? self::nomorTiket($riwayat->ticket_id) : null,
            'ip_address' => null,
            'user_agent' => null,
            'metadata' => null,
            'created_at' => optional($riwayat->created_at)->toIso8601String(),
            'waktu' => optional($riwayat->created_at)->format('H:i'),
        ];
    }

    public static function nomorTiket(int $id): string
    {
        return 'TIK-'.str_pad((string) $id, 5, '0', STR_PAD_LEFT);
    }

    public static function cleanMessage(?string $message): string
    {
        $message = (string) $message;

        return trim((string) preg_replace('/\[FOTO:.*?\]/', '', $message));
    }

    public static function fotoPath(?string $message): ?string
    {
        if (preg_match('/\[FOTO:(.*?)\]/', (string) $message, $m)) {
            return trim($m[1]);
        }

        return null;
    }

    /**
     * Ubah URL/path lampiran dari mobile menjadi path relatif disk public.
     */
    public static function lampiranPath(?string $value): ?string
    {
        if (! $value) {
            return null;
        }

        $value = trim($value);

        if (str_contains($value, '/storage/')) {
            $value = substr($value, strpos($value, '/storage/') + strlen('/storage/'));
        }

        $value = ltrim($value, '/');

        return $value !== '' ? $value : null;
    }

    private static function parseKeluhan(?string $keluhan): array
    {
        $jabatan = null;
        $opd = '';

        if (preg_match('/^Jabatan:\s*(.*)$/mi', (string) $keluhan, $m)) {
            $jabatan = trim($m[1]) ?: null;
        }
        if (preg_match('/^OPD:\s*(.*)$/mi', (string) $keluhan, $m)) {
            $opd = trim($m[1]);
            if ($opd === '-') {
                $opd = '';
            }
        }

        return [$jabatan, $opd];
    }

    private static function aksiLabel(?string $aksi): string
    {
        return match ($aksi) {
            'dibuat' => 'Tiket dibuat',
            'diambil' => 'Tiket diambil',
            'dialihkan' => 'Tiket dialihkan',
            'didistribusikan' => 'Tiket didistribusikan',
            'update_label' => 'Layanan diperbarui',
            'selesai' => 'Tiket diselesaikan',
            'ditarik_manual' => 'Tiket ditarik',
            default => ucfirst((string) $aksi),
        };
    }
}
