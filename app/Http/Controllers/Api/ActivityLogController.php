<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\RiwayatTiket;
use App\Support\ApiPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ActivityLogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = RiwayatTiket::with(['ticket', 'user.bidangStaf']);

        if ($search = trim((string) $request->query('search'))) {
            $query->where(function ($q) use ($search) {
                $q->where('aksi', 'like', "%{$search}%")
                    ->orWhere('ticket_id', 'like', "%{$search}%")
                    ->orWhereHas('user', fn ($u) => $u->where('name', 'like', "%{$search}%"));
            });
        }

        if ($jenis = $request->query('jenis')) {
            $query->where('aksi', $jenis);
        }

        if ($dateFrom = $request->query('date_from')) {
            $query->whereDate('created_at', '>=', $dateFrom);
        }

        if ($dateTo = $request->query('date_to')) {
            $query->whereDate('created_at', '<=', $dateTo);
        }

        if ($pegawaiId = $request->query('pegawai_id')) {
            $query->where('user_id', $pegawaiId);
        }

        if ($bidangId = $request->query('bidang_id')) {
            $query->whereHas('user', fn ($u) => $u->where('bidang_id', $bidangId));
        }

        $sort = strtolower((string) $request->query('sort', 'desc')) === 'asc' ? 'asc' : 'desc';
        $perPage = min(max((int) $request->query('per_page', 20), 1), 100);

        $paginator = $query->orderBy('created_at', $sort)->paginate($perPage);

        return response()->json([
            'data' => collect($paginator->items())
                ->map(fn (RiwayatTiket $riwayat) => ApiPresenter::activity($riwayat))
                ->values(),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }

    public function export(Request $request): StreamedResponse
    {
        $rows = RiwayatTiket::with(['ticket', 'user.bidangStaf'])
            ->orderByDesc('created_at')
            ->limit(5000)
            ->get();

        return response()->streamDownload(function () use ($rows) {
            $handle = fopen('php://output', 'w');
            fputcsv($handle, ['ID', 'Waktu', 'Aktivitas', 'Deskripsi', 'Pegawai', 'Bidang', 'Tiket']);

            foreach ($rows as $row) {
                $item = ApiPresenter::activity($row);
                fputcsv($handle, [
                    $item['id'],
                    $item['created_at'],
                    $item['aktivitas'],
                    $item['deskripsi'],
                    $item['pegawai'],
                    $item['bidang'],
                    $item['tiket'],
                ]);
            }

            fclose($handle);
        }, 'log-aktivitas-pintas.csv', [
            'Content-Type' => 'text/csv',
        ]);
    }
}
