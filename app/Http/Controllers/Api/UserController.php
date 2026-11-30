<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Support\ApiPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class UserController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = User::with('bidangStaf')->orderBy('name');

        if ($search = trim((string) $request->query('search'))) {
            $query->where(function ($q) use ($search) {
                $q->where('name', 'like', "%{$search}%")
                    ->orWhere('email', 'like', "%{$search}%")
                    ->orWhere('username', 'like', "%{$search}%");
            });
        }

        $perPage = min(max((int) $request->query('per_page', 100), 1), 200);
        $paginator = $query->paginate($perPage);

        return response()->json([
            'data' => collect($paginator->items())
                ->map(fn (User $user) => ApiPresenter::adminUser($user))
                ->values(),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $this->validated($request);

        $role = ApiPresenter::roleFromApi($data['role']);
        $bidangId = $role === 'staf_bidang'
            ? ($data['tim_id'] ?? $data['bidang_id'] ?? null)
            : null;

        $user = User::create([
            'name' => $data['name'],
            'username' => $this->uniqueUsername($data['email']),
            'email' => $data['email'],
            'password' => Hash::make($data['password']),
            'role' => $role,
            'bidang_id' => $bidangId,
        ]);

        return response()->json(['data' => ApiPresenter::adminUser($user->fresh())], 201);
    }

    public function update(Request $request, User $user): JsonResponse
    {
        $data = $this->validated($request, $user->id);

        $role = ApiPresenter::roleFromApi($data['role']);
        $bidangId = $role === 'staf_bidang'
            ? ($data['tim_id'] ?? $data['bidang_id'] ?? null)
            : null;

        $payload = [
            'name' => $data['name'],
            'email' => $data['email'],
            'role' => $role,
            'bidang_id' => $bidangId,
        ];

        if (! empty($data['password'])) {
            $payload['password'] = Hash::make($data['password']);
        }

        $user->update($payload);

        return response()->json(['data' => ApiPresenter::adminUser($user->fresh())]);
    }

    public function destroy(Request $request, User $user): JsonResponse
    {
        if ($request->user()->id === $user->id) {
            return response()->json([
                'message' => 'Anda tidak dapat menghapus akun sendiri.',
            ], 422);
        }

        $user->delete();

        return response()->json(['message' => 'Pengguna berhasil dihapus.']);
    }

    private function validated(Request $request, ?int $ignoreId = null): array
    {
        $data = $request->validate([
            'name' => ['nullable', 'string', 'max:255'],
            'nama' => ['nullable', 'string', 'max:255'],
            'email' => [
                'required',
                'email',
                'max:255',
                Rule::unique('users', 'email')->ignore($ignoreId),
            ],
            'password' => [$ignoreId ? 'nullable' : 'required', 'string', 'min:6'],
            'role' => ['required', 'string'],
            'tim_id' => ['nullable', 'exists:bidang_staf,id'],
            'bidang_id' => ['nullable', 'exists:bidang_staf,id'],
            'nip' => ['nullable', 'string', 'max:50'],
            'jabatan' => ['nullable', 'string', 'max:255'],
            'status_aktif' => ['nullable', 'boolean'],
        ]);

        $name = $data['name'] ?? $data['nama'] ?? null;

        if (! $name) {
            throw ValidationException::withMessages([
                'name' => 'Nama wajib diisi.',
            ]);
        }

        $data['name'] = $name;

        return $data;
    }

    private function uniqueUsername(string $email): string
    {
        $base = Str::slug(Str::before($email, '@'), '.');
        $base = $base !== '' ? $base : 'pengguna';
        $username = $base;
        $i = 1;

        while (User::where('username', $username)->exists()) {
            $username = $base.$i;
            $i++;
        }

        return $username;
    }
}
