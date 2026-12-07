<?php

namespace App\Http\Controllers\Frontdesk;

use App\Events\MessageCreated;
use App\Events\NotificationCreated;
use App\Events\TicketUpdated;
use App\Http\Controllers\Controller;
use App\Support\Broadcast;
use Illuminate\Http\Request;
use App\Models\Ticket;
use App\Models\Layanan;
use App\Models\User;
use App\Models\RiwayatTiket;
use App\Models\NotifikasiInternal;
use App\Models\WaLog;
use App\Models\LampiranTiket;
use Symfony\Component\HttpFoundation\StreamedResponse;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use App\Services\SlaService;

class FrontdeskController extends Controller
{
    /**
     * Semua Tiket Masuk — Dashboard Utama Front Desk
     * Menampilkan seluruh tiket masuk dengan KPI, filter, dan aksi distribusi/ambil/ubah layanan.
     */
    public function index(Request $request)
    {
        $search = $request->input('q');
        $layananId = $request->input('layanan');

        $statTotal = Ticket::count();
        $statOpen = Ticket::where('status', 'open')->count();
        $statClaimedFrontDesk = Ticket::where('status', 'progress')->count();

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

        // Staf bidang untuk modal distribusi
        $stafBidang = User::where('role', 'staf_bidang')->with('bidangStaf')->get();

        return view('frontdesk.index', compact(
            'statTotal',
            'statOpen',
            'statClaimedFrontDesk',
            'tickets',
            'layanan',
            'stafBidang',
            'search',
            'layananId'
        ));
    }

    /**
     * Front Desk mengambil tiket untuk ditangani sendiri (Self-Assign/Triage L1)
     */
    public function ambilTiket(Request $request, Ticket $ticket): \Illuminate\Http\RedirectResponse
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

        return redirect()->route('frontdesk.ruang-kerja')
            ->with('success', "Tiket #{$ticket->id} berhasil diambil ke ruang kerja Anda.");
    }

    /**
     * Distribusi tiket ke Staf Bidang tertentu
     */
    public function distribusi(Request $request, Ticket $ticket): \Illuminate\Http\RedirectResponse
    {
        $request->validate([
            'target_user_id' => 'required|exists:users,id',
        ]);

        $notification = null;

        DB::transaction(function () use ($request, $ticket, &$notification) {
            $ticket->update([
                'user_id' => $request->target_user_id,
                'status' => 'progress',
                'assigned_at' => now(),
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => Auth::id(),
                'aksi' => 'didistribusikan',
            ]);

            $notification = NotifikasiInternal::create([
                'user_id' => $request->target_user_id,
                'judul' => "Tiket #{$ticket->id} telah didistribusikan kepada Anda oleh Front Desk (" . Auth::user()->name . ")",
                'is_read' => false,
            ]);
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'transfer'));
        if ($notification) {
            Broadcast::safe(new NotificationCreated($notification));
        }

        return redirect()->route('frontdesk.index')
            ->with('success', "Tiket #{$ticket->id} berhasil didistribusikan ke staf bidang.");
    }

    /**
     * Ubah layanan tiket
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
     * Ruang Kerja Saya — Tiket yang diambil Front Desk sendiri
     */
    public function ruangKerja(Request $request)
    {
        $search = $request->input('q');
        $layananId = $request->input('layanan');

        $statActive = Ticket::where('user_id', Auth::id())
            ->where('status', 'progress')
            ->count();

        $statCompletedToday = Ticket::where('user_id', Auth::id())
            ->where('status', 'selesai')
            ->whereDate('updated_at', today())
            ->count();

        $query = Ticket::with(['layanan'])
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

        if ($layananId) {
            $query->where('id_layanan', $layananId);
        }

        $myTickets = $query->orderBy('assigned_at', 'desc')->paginate(10)->withQueryString();
        $layanan = Layanan::getLayananAktif();

        return view('frontdesk.ruang-kerja', compact(
            'statActive',
            'statCompletedToday',
            'myTickets',
            'layanan',
            'search',
            'layananId'
        ));
    }

    /**
     * Selesaikan tiket dari ruang kerja Front Desk
     */
    public function selesai(Request $request, Ticket $ticket): \Illuminate\Http\RedirectResponse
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

        return redirect()->route('frontdesk.ruang-kerja')
            ->with('success', "Tiket #{$ticket->id} berhasil diselesaikan.");
    }

    /**
     * Monitoring Staf Bidang & Tarik Tiket
     * Pantau beban kerja staf bidang, lacak durasi tiket, dan tarik kembali tiket terabaikan.
     */
    public function monitoring(Request $request)
    {
        $search = $request->input('q');
        $bidangFilter = $request->input('bidang');

        // KPI Cards
        $statTiketDiTanganStaf = Ticket::where('status', 'progress')
            ->whereHas('user', fn($q) => $q->where('role', 'staf_bidang'))
            ->count();

        // Tiket > 2 jam kerja di tangan staf (melebihi batas SLA kerja aktif)
        $statMendekatiBatasSla = Ticket::where('status', 'progress')
            ->whereHas('user', fn($q) => $q->where('role', 'staf_bidang'))
            ->where('assigned_at', '<=', now()->subHours(2))
            ->get()
            ->filter(fn($ticket) => SlaService::isPastSla($ticket->assigned_at))
            ->count();

        $statDitarikHariIni = RiwayatTiket::whereIn('aksi', ['ditarik_manual', 'dialihkan'])
            ->whereDate('created_at', today())
            ->whereHas('user', fn($q) => $q->where('role', 'front_desk'))
            ->count();

        // Query tiket yang sedang di-handle oleh staf bidang
        $query = Ticket::with(['layanan', 'user.bidangStaf'])
            ->where('status', 'progress')
            ->whereHas('user', fn($q) => $q->where('role', 'staf_bidang'));

        if ($search) {
            $query->where(function ($q) use ($search) {
                $q->where('id', 'like', "%{$search}%")
                    ->orWhere('nama_pemohon', 'like', "%{$search}%")
                    ->orWhere('keluhan', 'like', "%{$search}%")
                    ->orWhereHas('user', fn($uq) => $uq->where('name', 'like', "%{$search}%"));
            });
        }

        if ($bidangFilter) {
            $query->whereHas('user', fn($q) => $q->where('bidang_id', $bidangFilter));
        }

        $ticketsMonitoring = $query->orderBy('assigned_at', 'asc')->paginate(10)->withQueryString();
        $bidangList = \App\Models\BidangStaf::all();

        return view('frontdesk.monitoring', compact(
            'statTiketDiTanganStaf',
            'statMendekatiBatasSla',
            'statDitarikHariIni',
            'ticketsMonitoring',
            'bidangList',
            'search',
            'bidangFilter'
        ));
    }

    /**
     * Tarik tiket kembali dari staf bidang ke antrean open
     */
    public function tarikTiket(Request $request, Ticket $ticket): \Illuminate\Http\RedirectResponse
    {
        // $request->validate([
        //     'alasan' => 'required|string|max:500',
        // ]);

        $previousUserId = $ticket->user_id;
        $notification = null;

        DB::transaction(function () use ($request, $ticket, $previousUserId, &$notification) {
            $ticket->update([
                'user_id' => null,
                'status' => 'open',
                'assigned_at' => null,
            ]);

            RiwayatTiket::create([
                'ticket_id' => $ticket->id,
                'user_id' => Auth::id(),
                'aksi' => 'ditarik_manual',
            ]);

            // Notify staf yang tiketnya ditarik
            if ($previousUserId) {
                $notification = NotifikasiInternal::create([
                    'user_id' => $previousUserId,
                    'judul' => "Tiket #{$ticket->id} telah ditarik kembali oleh Front Desk. Alasan: {$request->alasan}",
                    'is_read' => false,
                ]);
            }
        });

        Broadcast::safe(new TicketUpdated($ticket->fresh(), 'return'));
        if ($notification) {
            Broadcast::safe(new NotificationCreated($notification));
        }

        return redirect()->route('frontdesk.monitoring')
            ->with('success', "Tiket #{$ticket->id} berhasil ditarik kembali ke antrean utama.");
    }

    /**
     * Tampilan Ruang Kerja Detail Tiket & Chat WhatsApp (Front Desk)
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
        // Tiket yang sudah selesai atau masih open diarahkan ke dashboard utama.
        // Tiket in-progress milik sendiri diarahkan ke ruang kerja, sedangkan milik staf lain ke monitoring.
        if ($ticket->status === 'selesai' || $ticket->status === 'open') {
            $backRoute = route('frontdesk.index');
            $backLabel = 'Kembali ke Dashboard';
        } elseif ($ticket->user_id === Auth::id()) {
            $backRoute = route('frontdesk.ruang-kerja');
            $backLabel = 'Kembali ke Ruang Kerja';
        } else {
            $backRoute = route('frontdesk.monitoring');
            $backLabel = 'Kembali ke Monitoring';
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
            'sendRoute' => route('frontdesk.tickets.chat.send', $ticket->id),
            'liveRoute' => route('frontdesk.tickets.live-messages', $ticket->id),
            'finishRoute' => route('frontdesk.tickets.selesai', $ticket->id),
            'userRole' => 'front_desk',
            'canChat' => $canChat,
            'initialLastMessageId' => $initialLastMessageId,
        ]);
    }

    /**
     * Polling Pesan Live Chat WhatsApp (Front Desk)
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
     * Polling Update untuk Dashboard Umum & Tiket Saya (Front Desk)
     */
    public function checkUpdates(Request $request): \Illuminate\Http\JsonResponse
    {
        $user = $request->user();
        $lastTicketId = (int) $request->query('last_ticket_id', 0);

        $counts = [
            'total' => Ticket::count(),
            'total_today' => Ticket::whereDate('created_at', today())->count(),
            'open' => Ticket::where('status', 'open')->count(),
            'progress' => Ticket::where('status', 'progress')->count(),
            'selesai_today' => Ticket::where('status', 'selesai')->whereDate('updated_at', today())->count(),
            'my_active' => Ticket::where('user_id', $user->id)->where('status', 'progress')->count(),
            'my_completed_today' => Ticket::where('user_id', $user->id)->where('status', 'selesai')->whereDate('updated_at', today())->count(),
        ];

        $newTickets = Ticket::with(['layanan', 'user'])
            ->where('id', '>', $lastTicketId)
            ->where('status', 'open')
            ->orderBy('id', 'desc')
            ->get()
            ->map(function ($t) {
                return [
                    'id' => $t->id,
                    'nama_pemohon' => e($t->nama_pemohon),
                    'nomor_wa' => $t->nomor_wa,
                    'keluhan' => e($t->keluhan),
                    'nama_layanan' => $t->layanan->nama_layanan ?? 'Umum',
                    'id_layanan' => $t->id_layanan,
                    'status' => $t->status,
                    'created_at_formatted' => $t->created_at ? $t->created_at->format('d M Y, H:i') : '-',
                    'time_diff' => $t->created_at ? $t->created_at->diffForHumans() : 'baru saja',
                    'chat_url' => route('frontdesk.tickets.chat', $t->id),
                    'ambil_url' => route('frontdesk.tickets.ambil', $t->id),
                ];
            });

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
                    'chat_url' => route('frontdesk.tickets.chat', $t->id),
                    'selesai_url' => route('frontdesk.tickets.selesai', $t->id),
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

        $reopenedTickets = Ticket::with(['layanan', 'user'])
            ->where('id', '<=', $lastTicketId)
            ->where('status', 'open')
            ->where('updated_at', '>=', now()->subMinutes(2))
            ->latest('updated_at')
            ->get()
            ->map(function ($t) {
                return [
                    'id' => $t->id,
                    'nama_pemohon' => e($t->nama_pemohon),
                    'nomor_wa' => $t->nomor_wa,
                    'keluhan' => e($t->keluhan),
                    'nama_layanan' => $t->layanan->nama_layanan ?? 'Umum',
                    'id_layanan' => $t->id_layanan,
                    'status' => $t->status,
                    'created_at_formatted' => $t->created_at ? $t->created_at->format('d M Y, H:i') : '-',
                    'time_diff' => $t->created_at ? $t->created_at->diffForHumans() : 'baru saja',
                    'chat_url' => route('frontdesk.tickets.chat', $t->id),
                    'ambil_url' => route('frontdesk.tickets.ambil', $t->id),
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
            'new_count' => $newTickets->count(),
            'new_tickets' => $newTickets,
            'reopened_tickets' => $reopenedTickets,
            'my_active_tickets' => $myActiveTickets,
            'recent_service_updates' => $recentServiceUpdates,
            'recent_progress_updates' => $recentProgressUpdates,
        ]);
    }

    /**
     * Polling Update untuk Monitoring Staf Bidang (Front Desk)
     */
    public function checkMonitoringUpdates(Request $request): \Illuminate\Http\JsonResponse
    {
        $bidangFilter = $request->query('bidang');

        $statTiketDiTanganStaf = Ticket::where('status', 'progress')
            ->whereHas('user', fn($q) => $q->where('role', 'staf_bidang'))
            ->count();

        $statMendekatiBatasSla = Ticket::where('status', 'progress')
            ->whereHas('user', fn($q) => $q->where('role', 'staf_bidang'))
            ->where('assigned_at', '<=', now()->subHours(2))
            ->get()
            ->filter(fn($t) => SlaService::isPastSla($t->assigned_at))
            ->count();

        $statDitarikHariIni = RiwayatTiket::whereIn('aksi', ['ditarik_manual', 'dialihkan'])
            ->whereDate('created_at', today())
            ->whereHas('user', fn($q) => $q->where('role', 'front_desk'))
            ->count();

        $query = Ticket::with(['layanan', 'user.bidangStaf'])
            ->where('status', 'progress')
            ->whereHas('user', fn($q) => $q->where('role', 'staf_bidang'));

        if ($bidangFilter) {
            $query->whereHas('user', fn($q) => $q->where('bidang_id', $bidangFilter));
        }

        $activeTickets = $query->orderBy('assigned_at', 'asc')->get()->map(function ($ticket) {
            $workingMinutes = SlaService::getWorkingMinutesElapsed($ticket->assigned_at);
            return [
                'id' => $ticket->id,
                'staff_name' => $ticket->user->name ?? 'Tidak diketahui',
                'staff_initial' => $ticket->user ? strtoupper(substr($ticket->user->name, 0, 2)) : 'ST',
                'staff_bidang' => $ticket->user->bidangStaf->nama_bidang ?? 'Staf Bidang',
                'nama_pemohon' => $ticket->nama_pemohon,
                'nomor_wa' => $ticket->nomor_wa,
                'keluhan' => e($ticket->keluhan),
                'nama_layanan' => $ticket->layanan->nama_layanan ?? 'Umum',
                'working_hours' => round($workingMinutes / 60, 1),
                'is_approaching_sla' => $workingMinutes >= 120,
                'assigned_at_diff' => $ticket->assigned_at ? $ticket->assigned_at->diffForHumans() : '-',
                'chat_url' => route('frontdesk.tickets.chat', $ticket->id),
            ];
        });

        return response()->json([
            'counts' => [
                'statTiketDiTanganStaf' => $statTiketDiTanganStaf,
                'statMendekatiBatasSla' => $statMendekatiBatasSla,
                'statDitarikHariIni' => $statDitarikHariIni,
            ],
            'active_tickets' => $activeTickets,
        ]);
    }

    /**
     * Kirim Pesan Balasan Chat WhatsApp (Front Desk)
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

            return redirect()->route('frontdesk.tickets.chat', $ticket->id)->with('error', $pesanError);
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

        return redirect()->route('frontdesk.tickets.chat', $ticket->id)
            ->with('success', 'Pesan balasan' . ($filePath ? ' dan foto lampiran' : '') . ' berhasil terkirim ke WhatsApp pemohon.');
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
