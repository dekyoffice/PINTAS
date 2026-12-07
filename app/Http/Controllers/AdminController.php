<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\User;
use App\Models\Ticket;
use App\Models\Layanan;
use App\Models\BidangStaf;
use App\Models\WaLog;
use App\Services\SlaService;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Auth;

class AdminController extends Controller
{
    public function dashboard(Request $request)
    {
        // 1. Metrik Top KPI Cards (Dinamis dari Database)
        $totalOpen = Ticket::where('status', 'open')->count();
        $totalProgress = Ticket::where('status', 'progress')->count();
        $totalSelesai = Ticket::where('status', 'selesai')->count();
        $totalTickets = Ticket::count();

        // 2. Layanan untuk Filter Dropdown dengan counter tiket
        $layanan = Layanan::where('status_aktif', true)
            ->withCount('tickets')
            ->orderBy('nama_layanan')
            ->get();

        // 3. Query Tiket dengan filter server-side
        $selectedLayanan = $request->query('layanan_id', 'all');
        $selectedStatus = $request->query('status', 'all');
        $search = $request->query('search');

        $query = Ticket::with(['user.bidangStaf', 'layanan'])
            ->latest();

        if ($selectedLayanan && $selectedLayanan !== 'all') {
            $query->where('id_layanan', $selectedLayanan);
        }

        if ($selectedStatus && $selectedStatus !== 'all') {
            $query->where('status', $selectedStatus);
        }

        if ($search) {
            $query->where(function ($q) use ($search) {
                $q->where('id', 'like', "%{$search}%")
                  ->orWhere('keluhan', 'like', "%{$search}%")
                  ->orWhere('nama_pemohon', 'like', "%{$search}%")
                  ->orWhere('nomor_wa', 'like', "%{$search}%")
                  ->orWhereHas('user', function ($uq) use ($search) {
                      $uq->where('name', 'like', "%{$search}%");
                  });
            });
        }

        $tickets = $query->paginate(10)->withQueryString();

        return view('admin.dashboard', compact(
            'totalOpen',
            'totalProgress',
            'totalSelesai',
            'totalTickets',
            'layanan',
            'tickets',
            'selectedLayanan',
            'selectedStatus',
            'search'
        ));
    }

    public function index()
    {
        $users = User::with('bidangStaf')->get();
        $bidangList = BidangStaf::orderBy('nama_bidang')->get();
        return view('admin.users.index', compact('users', 'bidangList'));
    }

    public function create()
    {
        $bidangList = BidangStaf::orderBy('nama_bidang')->get();
        return view('admin.users.create', compact('bidangList'));
    }

    public function store(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users',
            'password' => 'required|string|min:8',
            'role' => 'required|in:admin,front_desk,staf_bidang',
            'bidang_id' => 'nullable|exists:bidang_staf,id',
        ]);

        User::create([
            'name' => $request->name,
            'email' => $request->email,
            'password' => Hash::make($request->password),
            'role' => $request->role,
            'bidang_id' => $request->role === 'staf_bidang' ? $request->bidang_id : null,
        ]);

        // Fitur: Notifikasi Pembaruan Data
        return redirect()->route('admin.users.index')->with('success', 'User berhasil ditambahkan.');
    }

    public function edit(User $user)
    {
        $bidangList = BidangStaf::orderBy('nama_bidang')->get();
        return view('admin.users.edit', compact('user', 'bidangList'));
    }

    public function update(Request $request, User $user)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users,email,' . $user->id,
            'role' => 'required|in:admin,front_desk,staf_bidang',
            'bidang_id' => 'nullable|exists:bidang_staf,id',
        ]);

        $user->name = $request->name;
        $user->email = $request->email;
        $user->role = $request->role;
        $user->bidang_id = $request->role === 'staf_bidang' ? $request->bidang_id : null;

        if ($request->filled('password')) {
            $user->password = Hash::make($request->password);
        }

        $user->save();

        // Fitur: Notifikasi Pembaruan Data
        return redirect()->route('admin.users.index')->with('success', 'Data user berhasil diperbarui.');
    }

    public function destroy(User $user)
    {
        $user->delete();
        // Fitur: Notifikasi Pembaruan Data
        return redirect()->route('admin.users.index')->with('success', 'User berhasil dihapus.');
    }

    /**
     * Manajemen Bidang Staf — Tampilan Daftar & Pencarian
     */
    public function indexBidang(Request $request)
    {
        $search = $request->query('q') ?? $request->query('search');

        $query = BidangStaf::withCount('users');

        if ($search) {
            $query->where('nama_bidang', 'like', "%{$search}%");
        }

        $bidangList = $query->orderBy('nama_bidang', 'asc')->paginate(10)->withQueryString();
        $totalBidang = BidangStaf::count();
        $totalStafTerdistribusi = User::whereNotNull('bidang_id')->count();

        return view('admin.bidang.index', compact('bidangList', 'totalBidang', 'totalStafTerdistribusi', 'search'));
    }

    /**
     * Simpan Data Bidang Baru
     */
    public function storeBidang(Request $request)
    {
        $request->validate([
            'nama_bidang' => 'required|string|max:255|unique:bidang_staf,nama_bidang',
        ], [
            'nama_bidang.required' => 'Nama bidang wajib diisi.',
            'nama_bidang.unique' => 'Nama bidang sudah terdaftar dalam sistem.',
        ]);

        BidangStaf::create([
            'nama_bidang' => $request->nama_bidang,
        ]);

        return redirect()->route('admin.bidang.index')->with('success', 'Data bidang berhasil ditambahkan!');
    }

    /**
     * Perbarui Data Bidang
     */
    public function updateBidang(Request $request, BidangStaf $bidang)
    {
        $request->validate([
            'nama_bidang' => 'required|string|max:255|unique:bidang_staf,nama_bidang,' . $bidang->id,
        ], [
            'nama_bidang.required' => 'Nama bidang wajib diisi.',
            'nama_bidang.unique' => 'Nama bidang sudah terdaftar dalam sistem.',
        ]);

        $bidang->update([
            'nama_bidang' => $request->nama_bidang,
        ]);

        return redirect()->route('admin.bidang.index')->with('success', 'Data bidang berhasil diperbarui!');
    }

    /**
     * Hapus Data Bidang
     */
    public function destroyBidang(BidangStaf $bidang)
    {
        if ($bidang->users()->count() > 0) {
            return redirect()->route('admin.bidang.index')->with('error', 'Tidak dapat menghapus bidang karena masih memiliki staf teknis terkait. Alihkan staf ke bidang lain terlebih dahulu.');
        }

        $bidang->delete();

        return redirect()->route('admin.bidang.index')->with('success', 'Data bidang berhasil dihapus!');
    }

    /**
     * Tampilkan Halaman Manajemen Layanan
     */
    public function indexLayanan(Request $request)
    {
        $query = Layanan::query();
        $totalLayanan = Layanan::count();
        $totalAktif = Layanan::where('status_aktif', true)->count();
        $totalNonaktif = Layanan::where('status_aktif', false)->count();

        $search = $request->input('search') ?? $request->input('q');
        if ($search) {
            $query->where('nama_layanan', 'like', "%{$search}%");
        }

        $statusFilter = $request->input('status');
        if ($statusFilter === 'aktif') {
            $query->where('status_aktif', true);
        } elseif ($statusFilter === 'nonaktif') {
            $query->where('status_aktif', false);
        }

        $layananList = $query->orderBy('nama_layanan', 'asc')->paginate(10)->withQueryString();

        return view('admin.layanan.index', compact('layananList', 'totalLayanan', 'totalAktif', 'totalNonaktif', 'search', 'statusFilter'));
    }

    /**
     * Tambah Layanan Baru
     */
    public function storeLayanan(Request $request)
    {
        $request->validate([
            'nama_layanan' => 'required|string|max:255|unique:layanan,nama_layanan',
        ], [
            'nama_layanan.required' => 'Nama layanan wajib diisi.',
            'nama_layanan.unique' => 'Nama layanan sudah terdaftar dalam sistem.',
        ]);

        Layanan::create([
            'nama_layanan' => $request->nama_layanan,
            'status_aktif' => true,
        ]);

        return redirect()->route('admin.layanan.index')->with('success', 'Data layanan berhasil ditambahkan!');
    }

    /**
     * Perbarui Data Layanan
     */
    public function updateLayanan(Request $request, Layanan $layanan)
    {
        $request->validate([
            'nama_layanan' => 'required|string|max:255|unique:layanan,nama_layanan,' . $layanan->id,
        ], [
            'nama_layanan.required' => 'Nama layanan wajib diisi.',
            'nama_layanan.unique' => 'Nama layanan sudah terdaftar dalam sistem.',
        ]);

        $layanan->update([
            'nama_layanan' => $request->nama_layanan,
        ]);

        return redirect()->route('admin.layanan.index')->with('success', 'Data layanan berhasil diperbarui!');
    }

    /**
     * Ubah Status Aktif / Nonaktif Layanan (Sesuai Class Diagram UML)
     */
    public function toggleStatusLayanan(Layanan $layanan)
    {
        $layanan->toggleStatusAktif();
        $statusLabel = $layanan->status_aktif ? 'diaktifkan' : 'dinonaktifkan';

        return redirect()->route('admin.layanan.index')->with('success', "Status layanan \"{$layanan->nama_layanan}\" berhasil {$statusLabel}!");
    }

    /**
     * Hapus Data Layanan (Jika belum ada tiket terkait)
     */
    public function destroyLayanan(Layanan $layanan)
    {
        $ticketCount = $layanan->tickets()->count();
        if ($ticketCount > 0) {
            return redirect()->route('admin.layanan.index')->with('error', "Tidak dapat menghapus layanan karena masih memiliki {$ticketCount} tiket terkait. Anda dapat menonaktifkan layanan ini agar tidak muncul pada katalog baru.");
        }

        $layanan->delete();

        return redirect()->route('admin.layanan.index')->with('success', 'Data layanan berhasil dihapus!');
    }

    /**
     * Polling Update untuk Dashboard Utama Admin (Murni Read-Only)
     */
    public function checkUpdates(Request $request): \Illuminate\Http\JsonResponse
    {
        if ($request->user()->role !== 'admin') {
            return response()->json(['error' => 'Akses ditolak.'], 403);
        }

        $lastTicketId = (int) $request->query('last_ticket_id', 0);
        $selectedStatus = $request->query('status', 'all');
        $selectedLayanan = $request->query('layanan_id', 'all');

        $counts = [
            'totalTickets' => Ticket::count(),
            'totalOpen' => Ticket::where('status', 'open')->count(),
            'totalProgress' => Ticket::where('status', 'progress')->count(),
            'totalSelesai' => Ticket::where('status', 'selesai')->count(),
        ];

        $query = Ticket::with(['layanan', 'user.bidangStaf'])
            ->where('id', '>', $lastTicketId);

        if ($selectedStatus !== 'all') {
            $query->where('status', $selectedStatus);
        }
        if ($selectedLayanan !== 'all') {
            $query->where('id_layanan', $selectedLayanan);
        }

        $newTickets = $query->orderBy('id', 'desc')->get()->map(function ($t) {
            return [
                'id' => $t->id,
                'created_at_formatted' => $t->created_at ? $t->created_at->format('d M Y, H:i') : '-',
                'created_at_diff' => $t->created_at ? $t->created_at->diffForHumans() : '-',
                'time_ago' => $t->created_at ? $t->created_at->diffForHumans() : '-',
                'keluhan' => e($t->keluhan),
                'nama_pemohon' => e($t->nama_pemohon ?? 'Pemohon Umum'),
                'nomor_wa' => $t->nomor_wa,
                'nama_layanan' => $t->layanan->nama_layanan ?? 'Umum',
                'id_layanan' => $t->id_layanan,
                'staff_name' => $t->user ? e($t->user->name) : null,
                'staf_name' => $t->user ? e($t->user->name) : null,
                'staff_initials' => $t->user ? strtoupper(substr($t->user->name, 0, 2)) : '--',
                'staf_initial' => $t->user ? strtoupper(substr($t->user->name, 0, 2)) : '--',
                'staff_bidang' => $t->user ? ($t->user->bidangStaf->nama_bidang ?? ($t->user->role === 'front_desk' ? 'Front Desk' : 'Staf Bidang')) : 'Antrean Masuk',
                'staf_bidang' => $t->user ? ($t->user->bidangStaf->nama_bidang ?? ($t->user->role === 'front_desk' ? 'Front Desk' : 'Staf Bidang')) : 'Antrean Masuk',
                'status' => $t->status,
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

        return response()->json([
            'counts' => $counts,
            'has_new' => $newTickets->isNotEmpty(),
            'new_tickets' => $newTickets,
            'recent_service_updates' => $recentServiceUpdates,
        ]);
    }
}
