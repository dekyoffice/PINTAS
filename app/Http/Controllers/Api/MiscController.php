<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BidangStaf;
use App\Support\ApiPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MiscController extends Controller
{
    public function priorities(): JsonResponse
    {
        return response()->json([
            'data' => [
                ['id' => 1, 'nama_prioritas' => 'Rendah', 'warna' => '#22C55E'],
                ['id' => 2, 'nama_prioritas' => 'Sedang', 'warna' => '#F59E0B'],
                ['id' => 3, 'nama_prioritas' => 'Tinggi', 'warna' => '#EF4444'],
            ],
        ]);
    }

    public function quickReplies(): JsonResponse
    {
        return response()->json(['data' => []]);
    }

    public function chatbotMessages(): JsonResponse
    {
        return response()->json(['data' => []]);
    }

    public function chatbotSettings(): JsonResponse
    {
        return response()->json([
            'data' => [
                'office_start' => '07:15',
                'office_end' => '15:45',
            ],
        ]);
    }

    public function updateChatbotSettings(Request $request): JsonResponse
    {
        $request->validate([
            'office_start' => ['nullable', 'string'],
            'office_end' => ['nullable', 'string'],
        ]);

        return $this->chatbotSettings();
    }

    /**
     * "Tim" pada mobile dipetakan ke tabel bidang_staf milik PINTAS,
     * karena aplikasi web PINTAS hanya memiliki satu tingkat unit kerja.
     */
    public function tims(): JsonResponse
    {
        $bidang = BidangStaf::withCount('users')->orderBy('nama_bidang')->get();

        return response()->json([
            'data' => $bidang->map(fn (BidangStaf $item) => [
                'id' => $item->id,
                'nama_tim' => $item->nama_bidang,
                'deskripsi' => null,
                'bidang' => [
                    'id' => $item->id,
                    'nama_bidang' => $item->nama_bidang,
                ],
                'jumlah_anggota' => $item->users_count,
            ])->values(),
        ]);
    }

    public function tim(BidangStaf $bidang): JsonResponse
    {
        $bidang->load(['users.bidangStaf']);

        return response()->json([
            'data' => [
                'id' => $bidang->id,
                'nama_tim' => $bidang->nama_bidang,
                'deskripsi' => null,
                'bidang' => [
                    'id' => $bidang->id,
                    'nama_bidang' => $bidang->nama_bidang,
                ],
                'jumlah_anggota' => $bidang->users->count(),
                'anggota' => $bidang->users
                    ->map(fn ($user) => ApiPresenter::adminUser($user))
                    ->values(),
            ],
        ]);
    }

    public function storeTim(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nama_tim' => ['required', 'string', 'max:255'],
        ]);

        $bidang = BidangStaf::create(['nama_bidang' => $data['nama_tim']]);

        return response()->json([
            'data' => ApiPresenter::tim($bidang->fresh()),
        ], 201);
    }

    public function updateTim(Request $request, BidangStaf $bidang): JsonResponse
    {
        $data = $request->validate([
            'nama_tim' => ['required', 'string', 'max:255'],
        ]);

        $bidang->update(['nama_bidang' => $data['nama_tim']]);

        return response()->json(['data' => ApiPresenter::tim($bidang->fresh())]);
    }

    public function destroyTim(BidangStaf $bidang): JsonResponse
    {
        $bidang->delete();

        return response()->json(['message' => 'Tim berhasil dihapus.']);
    }
}
