<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BidangStaf;
use App\Support\ApiPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class BidangController extends Controller
{
    public function index(): JsonResponse
    {
        $bidang = BidangStaf::withCount('users')->orderBy('nama_bidang')->get();

        return response()->json([
            'data' => $bidang->map(fn (BidangStaf $item) => [
                'id' => $item->id,
                'nama_bidang' => $item->nama_bidang,
                'jumlah_tim' => 0,
                'jumlah_anggota' => $item->users_count,
            ])->values(),
        ]);
    }

    public function show(BidangStaf $bidang): JsonResponse
    {
        $bidang->load(['users.bidangStaf']);

        $anggota = $bidang->users
            ->map(fn ($user) => ApiPresenter::adminUser($user))
            ->values();

        return response()->json([
            'data' => [
                'id' => $bidang->id,
                'nama_bidang' => $bidang->nama_bidang,
                'jumlah_tim' => 1,
                'jumlah_anggota' => $bidang->users->count(),
                'tims' => [
                    [
                        'id' => $bidang->id,
                        'nama_tim' => $bidang->nama_bidang,
                        'deskripsi' => null,
                        'jumlah_anggota' => $bidang->users->count(),
                        'anggota' => $anggota,
                    ],
                ],
                'anggota' => $anggota,
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nama_bidang' => ['required', 'string', 'max:255'],
        ]);

        $bidang = BidangStaf::create($data);

        return response()->json(['data' => ApiPresenter::bidang($bidang)], 201);
    }

    public function update(Request $request, BidangStaf $bidang): JsonResponse
    {
        $data = $request->validate([
            'nama_bidang' => ['required', 'string', 'max:255'],
        ]);

        $bidang->update($data);

        return response()->json(['data' => ApiPresenter::bidang($bidang->fresh())]);
    }

    public function destroy(BidangStaf $bidang): JsonResponse
    {
        $bidang->delete();

        return response()->json(['message' => 'Bidang berhasil dihapus.']);
    }
}
