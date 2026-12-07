<?php

namespace App\Http\Controllers\Staf;

use App\Events\MessageCreated;
use App\Events\NotificationCreated;
use App\Events\TicketUpdated;
use App\Http\Controllers\Controller;
use App\Support\Broadcast;
use Illuminate\Http\Request;
use App\Models\Ticket;
use App\Models\Layanan;
use App\Models\BidangStaf;
use App\Models\User;
use App\Models\RiwayatTiket;
use App\Models\NotifikasiInternal;
use App\Models\WaLog;
use App\Models\LampiranTiket;
use Symfony\Component\HttpFoundation\StreamedResponse;
use App\Services\SlaService;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

class StafController extends Controller
{
    /**
     * Menampilkan Dashboard Umum (Antrean Tiket Masuk)
     */
    public function dashboard(Request $request)
    {
        $search = $request->input('q');
        $layananId = $request->input('layanan');

        // Statistik KPI Sesuai Desain Stitch
        $statTotal = Ticket::count();
        $statOpen = Ticket::where('status', 'open')->count();
        $statClaimed = Ticket::where('status', 'progress')->count();

        // Query Tiket Masuk (Status Open)
        $query = Ticket::with(['layanan', 'user']);

        if ($search) {
            $query->where(function ($q) use ($search) {
                $q->where('id', 'like', "%{$search}%")
                    ->orWhere('nama_pemohon', 'like', "%{$search}%")
                    ->orWhere('keluhan', 'like', "%{$search}%")
                    ->orWhere('nomor_wa', 'like', "%{$search}%");
            });
        }

        if ($layananId) {
            $query->where('id_layanan', $layananId);
        }

        $tickets = $query->latest()->paginate(10)->withQueryString();
        $layanan = Layanan::getLayananAktif();

        return view('staf.dashboard', compact(
            'statTotal',
            'statOpen',
            'statClaimed',
            'tickets',
            'layanan',
            'search',
            'layananId'
        ));
    }

    /**
     * Mengambil Tugas (Self-Assign) dari Antrean
     */
    public function ambilTiket(Request $request, Ticket $ticket)
    {
        if ($ticket->status !== 'open') {
            return back()->with('error', 'Tiket ini sudah diambil atau tidak lagi berstatus open.');
        }

        DB::transaction(function () use ($ticket) {
            $ticket->update([
                'user_id' => Auth::id(),
                'status' => 'progress',
                'assigned_at' => now(),
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => Auth::id(),
                'aksi' => 'diambil',
            ]);
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'takeover'));

        return redirect()->route('staf.tiket-saya')->with('success', "Tiket #{$ticket->id} berhasil diambil dan dimasukkan ke tugas aktif Anda.");
    }

    /**
     * Menampilkan Dashboard Tugas Pribadi (Tiket Saya)
     */
    public function tiketSaya(Request $request)
    {
        $search = $request->input('q');

        // Statistik KPI Tiket Saya
        $statActive = Ticket::where('user_id', Auth::id())
            ->where('status', 'progress')
            ->count();

        $statCompletedToday = Ticket::where('user_id', Auth::id())
            ->where('status', 'selesai')
            ->whereDate('updated_at', today())
            ->count();

        // Query Tiket Ditugaskan ke Staf Ini
        $query = Ticket::with(['layanan', 'user'])
            ->where('user_id', Auth::id())
            ->where('status', 'progress');

        if ($search) {
            $query->where(function ($q) use ($search) {
                $q->where('id', 'like', "%{$search}%")
                    ->orWhere('nama_pemohon', 'like', "%{$search}%")
                    ->orWhere('keluhan', 'like', "%{$search}%")
                    ->orWhere('nomor_wa', 'like', "%{$search}%");
            });
        }

        $myTickets = $query->orderBy('assigned_at', 'desc')->get();
        $layanan = Layanan::getLayananAktif();
        $bidangList = BidangStaf::all();
        $otherStaff = User::where('role', 'staf_bidang')
            ->where('id', '!=', Auth::id())
            ->with('bidangStaf')
            ->get();

        return view('staf.tiket-saya', compact(
            'statActive',
            'statCompletedToday',
            'myTickets',
            'layanan',
            'bidangList',
            'otherStaff',
            'search'
        ));
    }

    /**
     * Mengalihkan / Disposisi Tugas & Mengubah Label Layanan
     */
    public function disposisi(Request $request, Ticket $ticket)
    {
        if ($ticket->user_id !== Auth::id()) {
            return back()->with('error', 'Anda hanya dapat mengalihkan tiket yang sedang Anda tangani.');
        }

        $request->validate([
            'id_layanan' => 'required|exists:layanan,id',
            'target_user_id' => 'required|exists:users,id',
        ], [
            'id_layanan.required' => 'Layanan wajib dipilih.',
            'id_layanan.exists' => 'Layanan yang dipilih tidak valid.',
            'target_user_id.required' => 'Staf bidang tujuan wajib dipilih.',
            'target_user_id.exists' => 'Staf bidang tujuan tidak valid.',
        ]);

        $notification = null;

        DB::transaction(function () use ($request, $ticket, &$notification) {
            $ticket->update([
                'id_layanan' => $request->id_layanan,
                'user_id' => $request->target_user_id,
                'status' => 'progress',
                'assigned_at' => now(),
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => Auth::id(),
                'aksi' => 'dialihkan',
            ]);

            // Kirim notifikasi ke staf penerima
            $notification = NotifikasiInternal::create([
                'user_id' => $request->target_user_id,
                'judul' => "Tiket #{$ticket->id} telah didisposisikan kepada Anda oleh " . Auth::user()->name,
                'is_read' => false,
            ]);
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'transfer'));
        if ($notification) {
            Broadcast::safe(new NotificationCreated($notification));
        }

        return redirect()->route('staf.tiket-saya')->with('success', "Tiket #{$ticket->id} berhasil dialihkan ke staf bidang tujuan.");
    }

    /**
     * Menyelesaikan Tugas
     */
    public function selesai(Request $request, Ticket $ticket)
    {
        if ($ticket->user_id !== Auth::id()) {
            return back()->with('error', 'Anda hanya dapat menyelesaikan tiket yang sedang Anda tangani.');
        }

        DB::transaction(function () use ($ticket) {
            $ticket->update([
                'status' => 'selesai',
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => Auth::id(),
                'aksi' => 'selesai',
            ]);
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'close'));

        return redirect()->route('staf.tiket-saya')->with('success', "Tiket #{$ticket->id} berhasil diselesaikan.");
    }

    /**
     * Tampilan Ruang Kerja Detail Tiket & Chat WhatsApp
     */
    public function chat(Ticket $ticket)
    {
        $ticket->load([
            'layanan',
            'user.bidangStaf',
            'riwayat' => fn($q) => $q->with('user')->latest(),
            'lampiran',
            'waLogs',
        ]);

        $workingMinutes = SlaService::getWorkingMinutesElapsed($ticket->assigned_at);
        $hoursHeld = round($workingMinutes / 60, 1);
        $isPastSla = SlaService::isPastSla($ticket->assigned_at);

        // Tentukan link kembali:
        // Tiket aktif milik staf diarahkan ke Tiket Saya.
        // Tiket selesai atau masih open diarahkan ke dashboard antrean.
        if ($ticket->user_id === Auth::id() && $ticket->status === 'progress') {
            $backRoute = route('staf.tiket-saya');
            $backLabel = 'Kembali ke Tiket Saya';
        } else {
            $backRoute = route('staf.dashboard');
            $backLabel = $ticket->status === 'selesai' ? 'Kembali ke Dashboard' : 'Kembali ke Antrean';
        }

        $canChat = ($ticket->status === 'progress' && $ticket->user_id === Auth::id());
        $initialLastMessageId = $ticket->waLogs->max('id') ?? 0;

        return view('tickets.chat', [
            'ticket' => $ticket,
            'workingMinutes' => $workingMinutes,
            'hoursHeld' => $hoursHeld,
            'isPastSla' => $isPastSla,
            'backRoute' => $backRoute,
            'backLabel' => $backLabel,
            'sendRoute' => route('staf.tickets.chat.send', $ticket->id),
            'liveRoute' => route('staf.tickets.live-messages', $ticket->id),
            'finishRoute' => route('staf.tickets.selesai', $ticket->id),
            'userRole' => 'staf_bidang',
            'canChat' => $canChat,
            'initialLastMessageId' => $initialLastMessageId,
        ]);
    }

    /**
     * Polling Pesan Live Chat WhatsApp (Staf Bidang)
     */
    public function liveMessages(Request $request, Ticket $ticket): \Illuminate\Http\JsonResponse
    {
        if ($request->user()->role === 'admin') {
            return response()->json(['error' => 'Akses ditolak.'], 403);
        }

        $afterId = (int) ($request->query('after_id') ?? $request->query('last_message_id', 0));

        $messages = $ticket->waLogs()
            ->where('id', '>', $afterId)
            ->orderBy('id', 'asc')
            ->get()
            ->map(function ($log) {
                $hasPhoto = preg_match('/\[FOTO:(.*?)\]/', $log->message, $photoMatches);
                $cleanMessage = trim(preg_replace('/\[FOTO:.*?\]/', '', $log->message));
                $photoPath = $hasPhoto ? trim($photoMatches[1]) : null;
                $photoUrl = $photoPath ? asset('storage/' . $photoPath) : null;

                return [
                    'id' => $log->id,
                    'sender_type' => $log->sender_type,
                    'message' => $cleanMessage,
                    'has_photo' => (bool) $hasPhoto,
                    'photo_url' => $photoUrl,
                    'time' => $log->created_at ? $log->created_at->format('H:i') : '-',
                    'is_me' => ($log->sender_type === 'pegawai'),
                ];
            });

        return response()->json([
            'ticket_status' => $ticket->status,
            'messages' => $messages,
        ]);
    }

    /**
     * Polling Update untuk Dashboard Antrean & Tiket Saya (Staf Bidang)
     */
    public function checkUpdates(Request $request): \Illuminate\Http\JsonResponse
    {
        $user = $request->user();
        $lastTicketId = (int) $request->query('last_ticket_id', 0);

        $counts = [
            'total' => Ticket::count(),
            'open' => Ticket::where('status', 'open')->count(),
            'claimed' => Ticket::where('status', 'progress')->count(),
            'antrean_bidang' => Ticket::where('status', 'open')->count(),
            'tugas_saya' => Ticket::where('user_id', $user->id)
                ->where('status', 'progress')
                ->count(),
            'selesai_saya' => Ticket::where('user_id', $user->id)
                ->where('status', 'selesai')
                ->whereDate('updated_at', today())
                ->count(),
            'unread_notif' => NotifikasiInternal::where('user_id', $user->id)
                ->where('is_read', false)
                ->count(),
        ];

        $newTickets = Ticket::with('layanan')
            ->where('id', '>', $lastTicketId)
            ->where('status', 'open')
            ->latest()
            ->get()
            ->map(function ($ticket) {
                return [
                    'id' => $ticket->id,
                    'nama_pemohon' => $ticket->nama_pemohon ?? 'Pemohon',
                    'nomor_wa' => $ticket->nomor_wa ?? '-',
                    'keluhan' => $ticket->keluhan,
                    'layanan' => $ticket->layanan->nama_layanan ?? 'Umum',
                    'id_layanan' => $ticket->id_layanan,
                    'status' => $ticket->status,
                    'created_at_human' => $ticket->created_at ? $ticket->created_at->diffForHumans() : 'baru saja',
                    'chat_url' => route('staf.tickets.chat', $ticket->id),
                    'ambil_url' => route('staf.tickets.ambil', $ticket->id),
                ];
            });

        $newAssigned = Ticket::where('user_id', $user->id)
            ->where('id', '>', $lastTicketId)
            ->where('status', 'progress')
            ->get();

        $myActiveTickets = Ticket::with('layanan')
            ->where('user_id', $user->id)
            ->where('status', 'progress')
            ->latest('assigned_at')
            ->get()
            ->map(function ($t) {
                return [
                    'id' => $t->id,
                    'nama_pemohon' => $t->nama_pemohon ?? 'Pemohon',
                    'nomor_wa' => $t->nomor_wa ?? '-',
                    'keluhan' => $t->keluhan,
                    'nama_layanan' => $t->layanan->nama_layanan ?? 'Umum',
                    'id_layanan' => $t->id_layanan,
                    'assigned_at_diff' => $t->assigned_at ? $t->assigned_at->diffForHumans() : '-',
                    'assigned_at_formatted' => $t->assigned_at ? $t->assigned_at->format('d M Y, H:i') : '-',
                    'chat_url' => route('staf.tickets.chat', $t->id),
                    'selesai_url' => route('staf.tickets.selesai', $t->id),
                    'disposisi_data' => [
                        'id' => $t->id,
                        'keluhan' => $t->keluhan,
                        'id_layanan' => $t->id_layanan,
                    ],
                ];
            });

        $recentServiceUpdates = Ticket::with(['layanan', 'user.bidangStaf'])
            ->where('updated_at', '>=', now()->subMinutes(10))
            ->get(['id', 'id_layanan', 'status', 'user_id'])
            ->map(fn($t) => [
                'id' => $t->id,
                'id_layanan' => $t->id_layanan,
                'nama_layanan' => $t->layanan->nama_layanan ?? 'Umum',
                'status' => $t->status,
                'staff_name' => $t->user ? e($t->user->name) : null,
                'staff_initials' => $t->user ? e(strtoupper(substr($t->user->name, 0, 2))) : '--',
                'staff_bidang' => $t->user
                    ? e($t->user->bidangStaf->nama_bidang ?? ($t->user->role === 'front_desk' ? 'Front Desk' : 'Staf Bidang'))
                    : 'Antrean Masuk',
            ]);

        $reopenedTickets = Ticket::with('layanan')
            ->where('id', '<=', $lastTicketId)
            ->where('status', 'open')
            ->where('updated_at', '>=', now()->subMinutes(2))
            ->latest('updated_at')
            ->get()
            ->map(function ($ticket) {
                return [
                    'id' => $ticket->id,
                    'nama_pemohon' => $ticket->nama_pemohon ?? 'Pemohon',
                    'nomor_wa' => $ticket->nomor_wa ?? '-',
                    'keluhan' => $ticket->keluhan,
                    'layanan' => $ticket->layanan->nama_layanan ?? 'Umum',
                    'id_layanan' => $ticket->id_layanan,
                    'status' => $ticket->status,
                    'created_at_human' => $ticket->created_at ? $ticket->created_at->diffForHumans() : 'baru saja',
                    'chat_url' => route('staf.tickets.chat', $ticket->id),
                    'ambil_url' => route('staf.tickets.ambil', $ticket->id),
                ];
            });

        $recentProgressUpdates = Ticket::where('status', 'progress')
            ->where('assigned_at', '>=', now()->subMinutes(10))
            ->get(['id', 'status', 'user_id', 'id_layanan'])
            ->map(fn($t) => [
                'id' => $t->id,
                'status' => $t->status,
                'id_layanan' => $t->id_layanan,
            ]);

        return response()->json([
            'counts' => $counts,
            'has_new' => $newTickets->isNotEmpty(),
            'new_tickets' => $newTickets,
            'reopened_tickets' => $reopenedTickets,
            'my_active_tickets' => $myActiveTickets,
            'recent_service_updates' => $recentServiceUpdates,
            'recent_progress_updates' => $recentProgressUpdates,
            'has_new_assigned' => $newAssigned->isNotEmpty(),
            'new_assigned_count' => $newAssigned->count(),
        ]);
    }

    /**
     * Kirim Pesan Balasan Chat WhatsApp
     */
    public function kirimPesan(Request $request, Ticket $ticket): \Illuminate\Http\RedirectResponse
    {
        // Guard Clause: Hanya penanggung jawab pada tiket aktif (progress) yang berhak mengirim pesan
        if ($ticket->status !== 'progress' || $ticket->user_id !== Auth::id()) {
            $pesanError = match ($ticket->status) {
                'open' => 'Pesan tidak dapat dikirim karena tiket masih berstatus Open di antrean umum. Ambil tiket terlebih dahulu.',
                'selesai' => 'Pesan tidak dapat dikirim karena tiket telah selesai ditangani.',
                default => 'Pesan tidak dapat dikirim karena Anda bukan petugas penanggung jawab tiket ini (Mode Read-Only).',
            };

            return redirect()->route('staf.tickets.chat', $ticket->id)->with('error', $pesanError);
        }

        $request->validate([
            'message' => 'nullable|string|max:3000|required_without:lampiran',
            'lampiran' => 'nullable|image|mimes:jpeg,png,jpg,webp|max:5120',
        ], [
            'message.required_without' => 'Pesan teks atau foto lampiran wajib diisi.',
            'lampiran.image' => 'Berkas lampiran harus berupa gambar.',
            'lampiran.mimes' => 'Format gambar yang diperbolehkan hanya JPG, JPEG, PNG, dan WEBP.',
            'lampiran.max' => 'Ukuran gambar maksimal 5 MB.',
        ]);

        $filePath = null;
        if ($request->hasFile('lampiran')) {
            $lampiran = new LampiranTiket();
            $lampiran->ticket_id = $ticket->id;
            $lampiran->uploadFile($request->file('lampiran'));
            $filePath = $lampiran->file_path;
        }

        $messageText = trim($request->message ?? '');
        if ($filePath) {
            $messageContent = $messageText !== '' ? $messageText . "\n[FOTO:" . $filePath . "]" : "[FOTO:" . $filePath . "]";
        } else {
            $messageContent = $messageText;
        }

        $waLog = WaLog::create([
            'ticket_id' => $ticket->id,
            'sender_type' => 'pegawai',
            'message' => $messageContent,
        ]);

        Broadcast::safe(new MessageCreated($ticket, $waLog));

        return redirect()->route('staf.tickets.chat', $ticket->id)
            ->with('success', 'Pesan balasan' . ($filePath ? ' dan foto lampiran' : '') . ' berhasil terkirim ke WhatsApp pemohon.');
    }

    /**
     * Ubah layanan tiket oleh Staf Bidang dari antrean dashboard umum
     */
    public function ubahLayanan(Request $request, Ticket $ticket): \Illuminate\Http\RedirectResponse
    {
        $request->validate([
            'id_layanan' => 'required|exists:layanan,id',
        ], [
            'id_layanan.required' => 'Layanan wajib dipilih.',
            'id_layanan.exists' => 'Layanan yang dipilih tidak valid.',
        ]);

        DB::transaction(function () use ($request, $ticket) {
            $ticket->update([
                'id_layanan' => $request->id_layanan,
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => Auth::id(),
                'aksi' => 'update_label',
            ]);
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'update'));

        return back()->with('success', "Layanan tiket #{$ticket->id} berhasil diperbarui.");
    }

    /**
     * Download Berkas Foto Lampiran Tiket
     */
    public function downloadLampiran(Ticket $ticket, LampiranTiket $lampiran): StreamedResponse
    {
        if ($lampiran->ticket_id !== $ticket->id) {
            abort(403, 'Akses berkas tidak sah untuk tiket ini.');
        }

        return $lampiran->downloadFile();
    }
}
