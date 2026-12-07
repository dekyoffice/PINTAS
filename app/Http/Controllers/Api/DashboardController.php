<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BidangStaf;
use App\Models\Layanan;
use App\Models\RiwayatTiket;
use App\Models\Ticket;
use App\Models\User;
use App\Support\ApiPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class DashboardController extends Controller
{
    public function summary(Request $request): JsonResponse
    {
        return response()->json(['data' => $this->summaryData()]);
    }

    public function daily(Request $request): JsonResponse
    {
        $days = min(max((int) $request->query('days', 7), 1), 90);
        $start = now()->subDays($days - 1)->startOfDay();

        $rows = Ticket::where('created_at', '>=', $start)
            ->selectRaw('DATE(created_at) as tanggal, COUNT(*) as total')
            ->groupBy('tanggal')
            ->pluck('total', 'tanggal');

        $data = [];
        for ($i = 0; $i < $days; $i++) {
            $date = $start->copy()->addDays($i)->toDateString();
            $data[] = [
                'tanggal' => $date,
                'total' => (int) ($rows[$date] ?? 0),
            ];
        }

        return response()->json(['data' => $data]);
    }

    public function weekly(): JsonResponse
    {
        $data = [];
        $start = now()->startOfWeek()->subWeeks(7);

        for ($i = 0; $i < 8; $i++) {
            $weekStart = $start->copy()->addWeeks($i);
            $weekEnd = $weekStart->copy()->endOfWeek();

            $data[] = [
                'minggu' => $weekStart->toDateString(),
                'total' => Ticket::whereBetween('created_at', [$weekStart, $weekEnd])->count(),
            ];
        }

        return response()->json(['data' => $data]);
    }

    public function monthly(): JsonResponse
    {
        $data = [];
        $start = now()->startOfMonth()->subMonths(11);

        for ($i = 0; $i < 12; $i++) {
            $monthStart = $start->copy()->addMonths($i);
            $monthEnd = $monthStart->copy()->endOfMonth();

            $data[] = [
                'bulan' => $monthStart->format('Y-m'),
                'total' => Ticket::whereBetween('created_at', [$monthStart, $monthEnd])->count(),
            ];
        }

        return response()->json(['data' => $data]);
    }

    public function yearly(): JsonResponse
    {
        $data = [];

        for ($i = 4; $i >= 0; $i--) {
            $year = now()->year - $i;
            $data[] = [
                'tahun' => (string) $year,
                'total' => Ticket::whereYear('created_at', $year)->count(),
            ];
        }

        return response()->json(['data' => $data]);
    }

    public function categories(): JsonResponse
    {
        $data = Layanan::withCount('tickets')
            ->orderByDesc('tickets_count')
            ->get()
            ->map(fn (Layanan $layanan) => [
                'nama' => $layanan->nama_layanan,
                'kategori' => $layanan->nama_layanan,
                'total' => $layanan->tickets_count,
            ])
            ->values();

        return response()->json(['data' => $data]);
    }

    public function teamPerformance(): JsonResponse
    {
        $data = BidangStaf::orderBy('nama_bidang')->get()->map(function (BidangStaf $bidang) {
            return [
                'tim' => $bidang->nama_bidang,
                'tim_id' => $bidang->id,
                'total' => Ticket::whereHas('user', fn ($q) => $q->where('bidang_id', $bidang->id))->count(),
            ];
        })->values();

        return response()->json(['data' => $data]);
    }

    public function userPerformance(): JsonResponse
    {
        $data = User::whereIn('role', ['staf_bidang', 'front_desk'])
            ->with('bidangStaf')
            ->orderBy('name')
            ->get()
            ->map(fn (User $user) => [
                'pegawai' => $user->name,
                'tim' => $user->bidangStaf?->nama_bidang,
                'total' => Ticket::where('user_id', $user->id)->count(),
            ])
            ->values();

        return response()->json(['data' => $data]);
    }

    public function overview(Request $request): JsonResponse
    {
        $user = $request->user();
        $days = min(max((int) $request->query('days', 7), 1), 90);

        $summary = $this->summaryData();

        $tiketBaru = Ticket::with(['layanan', 'user.bidangStaf'])
            ->where('status', 'open')
            ->latest()
            ->limit(10)
            ->get()
            ->map(fn (Ticket $ticket) => $this->overviewTicket($ticket))
            ->values();

        $perluPerhatian = Ticket::with(['layanan', 'user.bidangStaf'])
            ->whereIn('status', ['open', 'progress'])
            ->orderBy('created_at')
            ->limit(5)
            ->get()
            ->map(fn (Ticket $ticket) => $this->attentionTicket($ticket))
            ->values();

        $tiketSaya = Ticket::with(['layanan', 'user.bidangStaf'])
            ->where('user_id', $user->id)
            ->where('status', 'progress')
            ->latest('assigned_at')
            ->limit(10)
            ->get()
            ->map(fn (Ticket $ticket) => $this->overviewTicket($ticket))
            ->values();

        $tiketDialihkan = RiwayatTiket::with(['ticket', 'user.bidangStaf'])
            ->whereIn('aksi', ['dialihkan', 'didistribusikan'])
            ->latest()
            ->limit(5)
            ->get()
            ->map(fn (RiwayatTiket $riwayat) => [
                'id' => $riwayat->id,
                'ticket_id' => $riwayat->ticket_id,
                'nomor_tiket' => $riwayat->ticket_id ? ApiPresenter::nomorTiket($riwayat->ticket_id) : null,
                'nama_pemohon' => $riwayat->ticket?->nama_pemohon,
                'status' => $riwayat->ticket ? ApiPresenter::statusToApi($riwayat->ticket->status) : null,
                'dari_tim' => null,
                'ke_tim' => $riwayat->ticket?->user?->bidangStaf?->nama_bidang,
                'alasan' => null,
                'oleh' => $riwayat->user?->name,
                'created_at' => optional($riwayat->created_at)->toIso8601String(),
            ])
            ->values();

        $aktivitas = RiwayatTiket::with(['ticket', 'user.bidangStaf'])
            ->latest()
            ->limit(8)
            ->get()
            ->map(fn (RiwayatTiket $riwayat) => ApiPresenter::activity($riwayat))
            ->values();

        $ringkasanBidang = BidangStaf::orderBy('nama_bidang')->get()->map(function (BidangStaf $bidang) {
            $base = Ticket::whereHas('user', fn ($q) => $q->where('bidang_id', $bidang->id));

            return [
                'id' => $bidang->id,
                'nama_bidang' => $bidang->nama_bidang,
                'total' => (clone $base)->count(),
                'baru' => (clone $base)->where('status', 'open')->count(),
                'diproses' => (clone $base)->where('status', 'progress')->count(),
                'selesai' => (clone $base)->where('status', 'selesai')->count(),
            ];
        })->values();

        return response()->json([
            'data' => [
                'summary' => $summary,
                'selesai_hari_ini' => Ticket::where('status', 'selesai')->whereDate('updated_at', today())->count(),
                'tiket_saya_count' => Ticket::where('user_id', $user->id)->where('status', 'progress')->count(),
                'tiket_baru' => $tiketBaru,
                'perlu_perhatian' => $perluPerhatian,
                'tiket_saya' => $tiketSaya,
                'tiket_dialihkan' => $tiketDialihkan,
                'aktivitas' => $aktivitas,
                'ringkasan_bidang' => $ringkasanBidang,
                'tren' => $this->dailySeries($days),
            ],
        ]);
    }

    public function bidang(Request $request, BidangStaf $bidang): JsonResponse
    {
        $days = min(max((int) $request->query('days', 7), 1), 90);

        $base = fn () => Ticket::where(function ($q) use ($bidang) {
            $q->whereHas('user', fn ($u) => $u->where('bidang_id', $bidang->id))
                ->orWhere('status', 'open');
        });

        $summary = [
            'total_tiket' => $base()->count(),
            'tiket_baru' => (clone $base())->where('status', 'open')->count(),
            'tiket_belum_dikategorikan' => (clone $base())->where('status', 'open')->whereNull('id_layanan')->count(),
            'tiket_diproses' => (clone $base())->where('status', 'progress')->count(),
            'tiket_selesai' => (clone $base())->where('status', 'selesai')->count(),
            'rata_rata_waktu_respons' => ['detik' => 0, 'menit' => 0, 'jam' => 0],
            'rata_rata_waktu_penyelesaian' => ['detik' => 0, 'menit' => 0, 'jam' => 0],
        ];

        $tiketBaru = (clone $base())->with(['layanan', 'user.bidangStaf'])
            ->where('status', 'open')
            ->latest()
            ->limit(10)
            ->get()
            ->map(fn (Ticket $ticket) => $this->overviewTicket($ticket))
            ->values();

        $tiketAktif = (clone $base())->with(['layanan', 'user.bidangStaf'])
            ->where('status', 'progress')
            ->latest('assigned_at')
            ->limit(10)
            ->get()
            ->map(fn (Ticket $ticket) => $this->overviewTicket($ticket))
            ->values();

        $perluPerhatian = (clone $base())->with(['layanan', 'user.bidangStaf'])
            ->whereIn('status', ['open', 'progress'])
            ->orderBy('created_at')
            ->limit(5)
            ->get()
            ->map(fn (Ticket $ticket) => $this->attentionTicket($ticket))
            ->values();

        $performaPegawai = User::where('bidang_id', $bidang->id)
            ->where('role', 'staf_bidang')
            ->orderBy('name')
            ->get()
            ->map(function (User $user) use ($bidang) {
                $total = Ticket::where('user_id', $user->id)->count();
                $selesai = Ticket::where('user_id', $user->id)->where('status', 'selesai')->count();

                return [
                    'pegawai' => $user->name,
                    'tim' => $bidang->nama_bidang,
                    'tiket' => $total,
                    'selesai' => $selesai,
                    'progres' => $total > 0 ? round($selesai / $total * 100, 1) : 0,
                ];
            })
            ->values();

        $kategori = Layanan::withCount(['tickets' => function ($q) use ($bidang) {
            $q->whereHas('user', fn ($u) => $u->where('bidang_id', $bidang->id));
        }])
            ->orderByDesc('tickets_count')
            ->get()
            ->map(fn (Layanan $layanan) => [
                'kategori' => $layanan->nama_layanan,
                'total' => $layanan->tickets_count,
            ])
            ->values();

        // Satu bidang diperlakukan sebagai satu "tim" agar dashboard mobile
        // dapat menampilkan status dan performa unit kerja pengguna.
        $jumlahAnggota = User::where('bidang_id', $bidang->id)
            ->where('role', 'staf_bidang')
            ->count();
        $anggotaAktif = User::where('bidang_id', $bidang->id)
            ->where('role', 'staf_bidang')
            ->whereIn(
                'id',
                Ticket::where('status', 'progress')
                    ->whereNotNull('user_id')
                    ->select('user_id')
            )
            ->count();
        $totalBidang = (clone $base())->count();
        $selesaiBidang = (clone $base())->where('status', 'selesai')->count();

        return response()->json([
            'data' => [
                'bidang' => [
                    'id' => $bidang->id,
                    'nama_bidang' => $bidang->nama_bidang,
                ],
                'ringkasan' => $summary,
                'tiket_saya_count' => Ticket::where('user_id', $request->user()->id)
                    ->where('status', 'progress')
                    ->count(),
                'tiket_baru' => $tiketBaru,
                'tiket_aktif' => $tiketAktif,
                'perlu_perhatian' => $perluPerhatian,
                'status_tim' => [
                    [
                        'id' => $bidang->id,
                        'nama_tim' => $bidang->nama_bidang,
                        'jumlah_anggota' => $jumlahAnggota,
                        'anggota_aktif' => $anggotaAktif,
                    ],
                ],
                'performa_tim' => [
                    [
                        'tim' => $bidang->nama_bidang,
                        'tim_id' => $bidang->id,
                        'tiket' => $totalBidang,
                        'selesai' => $selesaiBidang,
                        'progres' => $totalBidang > 0
                            ? round($selesaiBidang / $totalBidang * 100, 1)
                            : 0,
                    ],
                ],
                'performa_pegawai' => $performaPegawai,
                'tren' => $this->dailySeries($days),
                'kategori' => $kategori,
            ],
        ]);
    }

    private function summaryData(): array
    {
        $responseMinutes = Ticket::whereNotNull('assigned_at')
            ->get(['created_at', 'assigned_at'])
            ->avg(fn (Ticket $ticket) => $ticket->created_at && $ticket->assigned_at
                ? $ticket->created_at->diffInMinutes($ticket->assigned_at)
                : 0);

        $finishMinutes = Ticket::where('status', 'selesai')
            ->get(['created_at', 'updated_at'])
            ->avg(fn (Ticket $ticket) => $ticket->created_at && $ticket->updated_at
                ? $ticket->created_at->diffInMinutes($ticket->updated_at)
                : 0);

        return [
            'total_tiket' => Ticket::count(),
            'tiket_baru' => Ticket::where('status', 'open')->count(),
            'tiket_belum_dikategorikan' => Ticket::where('status', 'open')->whereNull('id_layanan')->count(),
            'tiket_diproses' => Ticket::where('status', 'progress')->count(),
            'tiket_selesai' => Ticket::where('status', 'selesai')->count(),
            'rata_rata_waktu_respons' => $this->durationInfo((int) round($responseMinutes ?? 0)),
            'rata_rata_waktu_penyelesaian' => $this->durationInfo((int) round($finishMinutes ?? 0)),
        ];
    }

    private function dailySeries(int $days): array
    {
        $start = now()->subDays($days - 1)->startOfDay();

        $rows = Ticket::where('created_at', '>=', $start)
            ->selectRaw('DATE(created_at) as tanggal, COUNT(*) as total')
            ->groupBy('tanggal')
            ->pluck('total', 'tanggal');

        $data = [];
        for ($i = 0; $i < $days; $i++) {
            $date = $start->copy()->addDays($i)->toDateString();
            $data[] = ['tanggal' => $date, 'total' => (int) ($rows[$date] ?? 0)];
        }

        return $data;
    }

    private function durationInfo(int $minutes): array
    {
        return [
            'detik' => $minutes * 60,
            'menit' => $minutes,
            'jam' => round($minutes / 60, 1),
        ];
    }

    private function overviewTicket(Ticket $ticket): array
    {
        return [
            'id' => $ticket->id,
            'nomor_tiket' => ApiPresenter::nomorTiket($ticket->id),
            'nama_pemohon' => $ticket->nama_pemohon ?: 'Pemohon',
            'opd' => null,
            'status' => ApiPresenter::statusToApi($ticket->status),
            'kategori' => $ticket->layanan?->nama_layanan,
            'tim' => $ticket->user?->bidangStaf?->nama_bidang,
            'pegawai' => $ticket->user?->name,
            'created_at' => optional($ticket->created_at)->toIso8601String(),
        ];
    }

    private function attentionTicket(Ticket $ticket): array
    {
        $minutes = $ticket->created_at ? (int) $ticket->created_at->diffInMinutes(Carbon::now()) : 0;

        return $this->overviewTicket($ticket) + [
            'menit_tunggu' => $minutes,
            'level' => $minutes >= 120 ? 'mendesak' : ($minutes >= 60 ? 'perhatian' : 'normal'),
        ];
    }
}
