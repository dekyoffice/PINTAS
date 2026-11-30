<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Layanan;
use App\Support\ApiPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class LayananController extends Controller
{
    /**
     * Master layanan (dibaca mobile sebagai "kategori").
     */
    public function index(): JsonResponse
    {
        $layanan = Layanan::orderBy('nama_layanan')->get();

        return response()->json([
            'data' => $layanan
                ->map(fn (Layanan $item) => ApiPresenter::kategori($item))
                ->values(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nama_kategori' => ['nullable', 'string', 'max:255'],
            'nama_layanan' => ['nullable', 'string', 'max:255'],
        ]);

        $nama = $data['nama_kategori'] ?? $data['nama_layanan'] ?? null;

        if (! $nama) {
            return response()->json(['message' => 'Nama layanan wajib diisi.'], 422);
        }

        $layanan = Layanan::create([
            'nama_layanan' => $nama,
            'status_aktif' => true,
        ]);

        return response()->json(['data' => ApiPresenter::kategori($layanan)], 201);
    }

    public function update(Request $request, Layanan $layanan): JsonResponse
    {
        $data = $request->validate([
            'nama_kategori' => ['nullable', 'string', 'max:255'],
            'nama_layanan' => ['nullable', 'string', 'max:255'],
            'status_aktif' => ['nullable', 'boolean'],
        ]);

        $nama = $data['nama_kategori'] ?? $data['nama_layanan'] ?? null;

        $payload = [];
        if ($nama) {
            $payload['nama_layanan'] = $nama;
        }
        if (array_key_exists('status_aktif', $data)) {
            $payload['status_aktif'] = (bool) $data['status_aktif'];
        }

        if ($payload) {
            $layanan->update($payload);
        }

        return response()->json(['data' => ApiPresenter::kategori($layanan->fresh())]);
    }

    public function destroy(Layanan $layanan): JsonResponse
    {
        $layanan->delete();

        return response()->json(['message' => 'Layanan berhasil dihapus.']);
    }

    /**
     * Label pada mobile dipetakan ke master layanan (satu tiket satu layanan).
     */
    public function labels(): JsonResponse
    {
        $layanan = Layanan::orderBy('nama_layanan')->get();

        return response()->json([
            'data' => $layanan
                ->map(fn (Layanan $item) => ApiPresenter::label($item))
                ->values(),
        ]);
    }
}
