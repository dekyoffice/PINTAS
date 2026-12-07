<?php

namespace App\Http\Controllers\Api;

use App\Events\MessageCreated;
use App\Events\TicketUpdated;
use App\Http\Controllers\Controller;
use App\Models\LampiranTiket;
use App\Models\NotifikasiInternal;
use App\Models\RiwayatTiket;
use App\Models\Ticket;
use App\Models\User;
use App\Models\WaLog;
use App\Support\ApiPresenter;
use App\Support\Broadcast;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class TicketController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        $query = Ticket::with(['layanan', 'user.bidangStaf', 'waLogs']);

        $status = $request->query('status');
        if ($status) {
            if ($status === 'belum_dikategorikan') {
                $query->whereNull('id_layanan')->where('status', 'open');
            } else {
                $query->where('status', ApiPresenter::statusFromApi($status));
            }
        }

        if ($request->boolean('mine')) {
            $query->where('user_id', $user->id);
        }

        if ($request->boolean('unassigned')) {
            $query->whereNull('user_id')->where('status', 'open');
        }

        if ($kategori = $request->query('kategori')) {
            $query->where('id_layanan', $kategori);
        }

        if ($tim = $request->query('tim')) {
            $query->whereHas('user', fn ($q) => $q->where('bidang_id', $tim));
        }

        if ($bidang = $request->query('bidang')) {
            // Antrean menunggu belum memiliki petugas, tetapi tetap harus
            // terlihat pada dashboard bidang (sama seperti ringkasannya).
            $query->where(function ($q) use ($bidang) {
                $q->whereHas('user', fn ($u) => $u->where('bidang_id', $bidang))
                    ->orWhereNull('user_id');
            });
        }

        if ($search = trim((string) $request->query('search'))) {
            $query->where(function ($q) use ($search) {
                $q->where('id', 'like', "%{$search}%")
                    ->orWhere('nama_pemohon', 'like', "%{$search}%")
                    ->orWhere('keluhan', 'like', "%{$search}%")
                    ->orWhere('nomor_wa', 'like', "%{$search}%");
            });
        }

        if ($opd = trim((string) $request->query('opd'))) {
            $query->where('keluhan', 'like', "%OPD: {$opd}%");
        }

        if ($tanggal = $request->query('tanggal')) {
            $query->whereDate('created_at', $tanggal);
        }

        if ($startDate = $request->query('start_date')) {
            $query->whereDate('created_at', '>=', $startDate);
        }

        if ($endDate = $request->query('end_date')) {
            $query->whereDate('created_at', '<=', $endDate);
        }

        $sort = strtolower((string) $request->query('sort', 'desc')) === 'asc' ? 'asc' : 'desc';
        $perPage = min(max((int) $request->query('per_page', 20), 1), 100);

        $paginator = $query->orderBy('created_at', $sort)->paginate($perPage);

        return response()->json([
            'data' => collect($paginator->items())
                ->map(fn (Ticket $ticket) => ApiPresenter::ticket($ticket))
                ->values(),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }

    public function show(Request $request, Ticket $ticket): JsonResponse
    {
        return response()->json(['data' => ApiPresenter::ticket($ticket)]);
    }

    public function update(Request $request, Ticket $ticket): JsonResponse
    {
        $data = $request->validate([
            'kategori_id' => ['nullable', 'exists:layanan,id'],
            'id_layanan' => ['nullable', 'exists:layanan,id'],
            'nama_pemohon' => ['nullable', 'string', 'max:255'],
            'nomor_hp' => ['nullable', 'string', 'max:30'],
            'nomor_wa' => ['nullable', 'string', 'max:30'],
            'keluhan' => ['nullable', 'string'],
        ]);

        $payload = [];
        $layananId = $data['kategori_id'] ?? $data['id_layanan'] ?? null;
        if ($layananId) {
            $payload['id_layanan'] = $layananId;
        }
        if (array_key_exists('nama_pemohon', $data)) {
            $payload['nama_pemohon'] = $data['nama_pemohon'];
        }
        if (array_key_exists('nomor_hp', $data) || array_key_exists('nomor_wa', $data)) {
            $payload['nomor_wa'] = $data['nomor_hp'] ?? $data['nomor_wa'];
        }
        if (array_key_exists('keluhan', $data)) {
            $payload['keluhan'] = $data['keluhan'];
        }

        if ($payload) {
            DB::transaction(function () use ($ticket, $payload, $request) {
                $ticket->update($payload);
                if (array_key_exists('id_layanan', $payload)) {
                    RiwayatTiket::create([
                        'ticket_id' => $ticket->id,
                        'user_id' => $request->user()->id,
                        'aksi' => 'update_label',
                    ]);
                }
            });

            Broadcast::safe(new TicketUpdated($ticket->fresh(), 'update'));
        }

        return response()->json(['data' => ApiPresenter::ticket($ticket->fresh())]);
    }

    public function takeover(Request $request, Ticket $ticket): JsonResponse
    {
        $user = $request->user();

        if ($ticket->status !== 'open' && $ticket->user_id !== $user->id) {
            return response()->json([
                'message' => 'Tiket ini sudah ditangani petugas lain.',
            ], 422);
        }

        DB::transaction(function () use ($ticket, $user) {
            $ticket->update([
                'user_id' => $user->id,
                'status' => 'progress',
                'assigned_at' => now(),
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => $user->id,
                'aksi' => 'diambil',
            ]);
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'takeover'));

        return response()->json(['data' => ApiPresenter::ticket($ticket->fresh())]);
    }

    public function transfer(Request $request, Ticket $ticket): JsonResponse
    {
        $data = $request->validate([
            'to_tim_id' => ['nullable', 'exists:bidang_staf,id'],
            'to_pegawai_id' => ['nullable', 'exists:users,id'],
            'alasan_oper' => ['nullable', 'string', 'max:500'],
            'kategori_id' => ['nullable', 'exists:layanan,id'],
            'id_layanan' => ['nullable', 'exists:layanan,id'],
        ]);

        $target = null;

        if (! empty($data['to_pegawai_id'])) {
            $target = User::find($data['to_pegawai_id']);
        } elseif (! empty($data['to_tim_id'])) {
            $target = User::where('bidang_id', $data['to_tim_id'])
                ->where('role', 'staf_bidang')
                ->orderBy('id')
                ->first();
        }

        if (! $target) {
            throw ValidationException::withMessages([
                'to_tim_id' => 'Tidak ada pegawai pada bidang tujuan.',
            ]);
        }

        $actor = $request->user();
        $notification = null;

        $layananId = $data['kategori_id'] ?? $data['id_layanan'] ?? null;

        DB::transaction(function () use ($ticket, $target, $actor, $data, &$notification, $layananId) {
            $payload = [
                'user_id' => $target->id,
                'status' => 'progress',
                'assigned_at' => now(),
            ];
            if ($layananId) {
                $payload['id_layanan'] = $layananId;
            }
            $ticket->update($payload);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => $actor->id,
                'aksi' => 'dialihkan',
            ]);

            $notification = NotifikasiInternal::create([
                'user_id' => $target->id,
                'judul' => "Tiket #{$ticket->id} telah dialihkan kepada Anda oleh {$actor->name}"
                    .(! empty($data['alasan_oper']) ? ". Catatan: {$data['alasan_oper']}" : ''),
                'is_read' => false,
            ]);
        });

        $fresh = $ticket->fresh();
        Broadcast::safe(new TicketUpdated($fresh, 'transfer'));
        if ($notification) {
            Broadcast::safe(new \App\Events\NotificationCreated($notification));
        }

        return response()->json(['data' => ApiPresenter::ticket($fresh)]);
    }

    public function close(Request $request, Ticket $ticket): JsonResponse
    {
        $user = $request->user();

        if ($ticket->user_id !== $user->id && $user->role !== 'admin') {
            return response()->json([
                'message' => 'Anda hanya dapat menyelesaikan tiket yang sedang Anda tangani.',
            ], 422);
        }

        DB::transaction(function () use ($ticket, $user) {
            $ticket->update(['status' => 'selesai']);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => $user->id,
                'aksi' => 'selesai',
            ]);
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'close'));

        return response()->json(['data' => ApiPresenter::ticket($ticket->fresh())]);
    }

    public function returnToQueue(Request $request, Ticket $ticket): JsonResponse
    {
        $user = $request->user();
        $previousUserId = $ticket->user_id;
        $notification = null;

        DB::transaction(function () use ($ticket, $user, $previousUserId, &$notification) {
            $ticket->update([
                'user_id' => null,
                'status' => 'open',
                'assigned_at' => null,
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => $user->id,
                'aksi' => 'ditarik_manual',
            ]);

            if ($previousUserId) {
                $notification = NotifikasiInternal::create([
                    'user_id' => $previousUserId,
                    'judul' => "Tiket #{$ticket->id} telah ditarik kembali ke antrean oleh {$user->name}",
                    'is_read' => false,
                ]);
            }
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'return'));
        if ($notification) {
            Broadcast::safe(new \App\Events\NotificationCreated($notification));
        }

        return response()->json(['data' => ApiPresenter::ticket($ticket->fresh())]);
    }

    public function messages(Request $request, Ticket $ticket): JsonResponse
    {
        $messages = $ticket->waLogs()
            ->orderBy('id')
            ->get()
            ->map(fn (WaLog $log) => ApiPresenter::message($log, $ticket))
            ->values();

        return response()->json(['data' => $messages]);
    }

    public function sendMessage(Request $request, Ticket $ticket): JsonResponse
    {
        $user = $request->user();

        if ($ticket->status !== 'progress' || $ticket->user_id !== $user->id) {
            $message = match ($ticket->status) {
                'open' => 'Pesan tidak dapat dikirim karena tiket masih di antrean. Ambil tiket terlebih dahulu.',
                'selesai' => 'Pesan tidak dapat dikirim karena tiket telah selesai.',
                default => 'Pesan tidak dapat dikirim karena Anda bukan petugas penanggung jawab tiket ini.',
            };

            return response()->json(['message' => $message], 422);
        }

        $data = $request->validate([
            'isi_pesan' => ['nullable', 'string', 'max:3000', 'required_without:lampiran'],
            'lampiran' => ['nullable', 'string'],
        ]);

        $text = trim((string) ($data['isi_pesan'] ?? ''));
        $path = ApiPresenter::lampiranPath($data['lampiran'] ?? null);

        if ($path) {
            LampiranTiket::create([
                'ticket_id' => $ticket->id,
                'file_path' => $path,
            ]);
        }

        $content = $path
            ? ($text !== '' ? $text."\n[FOTO:".$path.']' : '[FOTO:'.$path.']')
            : $text;

        $log = WaLog::create([
            'ticket_id' => $ticket->id,
            'sender_type' => 'pegawai',
            'message' => $content,
        ]);

        Broadcast::safe(new MessageCreated($ticket, $log));

        return response()->json(['data' => ApiPresenter::message($log, $ticket)]);
    }

    public function attachLabels(Request $request, Ticket $ticket): JsonResponse
    {
        $data = $request->validate([
            'label_ids' => ['required', 'array'],
            'label_ids.*' => ['integer', 'exists:layanan,id'],
        ]);

        $layananId = $data['label_ids'][0] ?? null;

        if ($layananId) {
            DB::transaction(function () use ($ticket, $layananId, $request) {
                $ticket->update(['id_layanan' => $layananId]);

                RiwayatTiket::create([
                    'ticket_id' => $ticket->id,
                    'user_id' => $request->user()->id,
                    'aksi' => 'update_label',
                ]);
            });

            Broadcast::safe(new TicketUpdated($ticket->fresh(), 'label_added'));
        }

        return response()->json(['data' => ApiPresenter::ticket($ticket->fresh())]);
    }

    public function detachLabel(Request $request, Ticket $ticket, int $label): JsonResponse
    {
        if ((int) $ticket->id_layanan === $label) {
            $ticket->update(['id_layanan' => null]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => $request->user()->id,
                'aksi' => 'update_label',
            ]);

            Broadcast::safe(new TicketUpdated($ticket->fresh(), 'label_removed'));
        }

        return response()->json(['data' => ApiPresenter::ticket($ticket->fresh())]);
    }
}
