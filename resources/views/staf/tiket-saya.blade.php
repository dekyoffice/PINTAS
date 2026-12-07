@extends('layouts.staf')

<<<<<<< HEAD
@section('title', 'Tiket Saya — Tugas & Penanganan')
=======
@section('title', 'Tiket Saya')
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40

@section('content')
    <div class="flex flex-col w-full">
        <div class="p-4 sm:p-6 lg:p-8 flex flex-col gap-6 w-full">
            <!-- 1. Page Header -->
            <div class="flex flex-col gap-1">
                <div class="inline-flex items-center gap-2">
                    <span
                        class="px-2.5 py-0.5 rounded text-[11px] font-bold uppercase tracking-wider bg-blue-100 text-primary">
<<<<<<< HEAD
                        STAF OPERASIONAL LAPANGAN
                    </span>
                </div>
                <h1 class="text-2xl sm:text-3xl font-bold font-headline-lg text-on-surface tracking-tight mt-1">
                    Tiket Saya — Tugas &amp; Penanganan
                </h1>
                <p class="text-sm font-body-md text-on-surface-variant">
                    Kelola dan perbarui status pengerjaan tiket aktif yang telah Anda ambil dari antrean umum.
                </p>
=======
                        STAF BIDANG OPERATIONS
                    </span>
                </div>
                <h1 class="text-2xl sm:text-3xl font-bold font-headline-lg text-on-surface tracking-tight mt-1">
                    Tiket Saya
                </h1>
                <!-- <p class="text-sm font-body-md text-on-surface-variant">
                    Kelola dan perbarui status pengerjaan tiket aktif yang telah Anda ambil dari antrean umum.
                </p> -->
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
            </div>

            <!-- 2. Metric Cards Row -->
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4 sm:gap-6">
                <!-- Card 1: Tiket Aktif Saya -->
                <div
                    class="bg-surface-container-lowest p-6 rounded-xl border border-outline-variant/40 shadow-sm flex items-center justify-between">
                    <div class="flex flex-col gap-2">
                        <span
                            class="font-label-md text-label-md uppercase tracking-wider font-semibold text-on-surface-variant">
                            TIKET AKTIF SAYA
                        </span>
                        <div class="flex items-baseline gap-2 mt-1">
                            <span id="staf-kpi-active" class="font-headline-lg text-3xl font-bold text-on-surface leading-none">
                                {{ $statActive }}
                            </span>
                            <span class="font-body-sm text-sm text-on-surface-variant font-medium">
                                tiket ditugaskan
                            </span>
                        </div>
                    </div>
                    <div
                        class="w-12 h-12 rounded-xl bg-primary-fixed/50 text-primary flex items-center justify-center shrink-0">
                        <span class="material-symbols-outlined text-[26px]">assignment_ind</span>
                    </div>
                </div>

                <!-- Card 2: Selesai Hari Ini -->
                <div
                    class="bg-surface-container-lowest p-6 rounded-xl border border-outline-variant/40 shadow-sm flex items-center justify-between">
                    <div class="flex flex-col gap-2">
                        <span
                            class="font-label-md text-label-md uppercase tracking-wider font-semibold text-on-surface-variant">
                            SELESAI HARI INI
                        </span>
                        <div class="flex items-baseline gap-2 mt-1">
                            <span id="staf-kpi-completed-today" class="font-headline-lg text-3xl font-bold text-on-surface leading-none">
                                {{ $statCompletedToday }}
                            </span>
                            <span class="font-body-sm text-sm text-on-surface-variant font-medium">
                                tiket terselesaikan
                            </span>
                        </div>
                    </div>
                    <div
                        class="w-12 h-12 rounded-xl bg-emerald-50 text-emerald-700 flex items-center justify-center shrink-0">
                        <span class="material-symbols-outlined text-[26px]">check_circle</span>
                    </div>
                </div>
            </div>

            <!-- 3. Main Work Table View Container -->
            <div
                class="bg-surface-container-lowest rounded-xl shadow-sm flex flex-col overflow-hidden border border-outline-variant/40 w-full">
                <!-- Filter & Search Bar -->
                <form method="GET" action="{{ route('staf.tiket-saya') }}"
                    class="p-4 bg-surface-container-low/60 flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3 border-b border-outline-variant/40">
                    <div class="relative w-full sm:max-w-md">
                        <span
                            class="material-symbols-outlined absolute left-3 top-1/2 -translate-y-1/2 text-on-surface-variant/80 text-[18px]">search</span>
                        <input
                            class="w-full pl-9 pr-3 py-2 bg-surface-container-lowest border border-outline-variant/40 rounded-lg font-body-sm text-body-sm text-on-surface placeholder:text-on-surface-variant/70 focus:outline-none focus:ring-2 focus:ring-primary shadow-xs transition-colors"
                            name="q" value="{{ $search }}" placeholder="Cari ID tiket, pelapor, kendala..." type="text">
                    </div>
                    <div class="flex items-center gap-2 self-end sm:self-auto">
                        @if($search)
                            <a href="{{ route('staf.tiket-saya') }}"
                                class="px-3 py-1.5 text-xs text-on-surface-variant hover:text-on-surface">
                                Reset
                            </a>
                        @endif
                        <button type="submit"
                            class="px-4 py-2 bg-primary text-white text-xs font-semibold rounded-lg shadow-sm hover:bg-primary-container transition-colors">
                            Cari
                        </button>
                        <a href="{{ route('staf.tiket-saya') }}"
                            class="p-2 rounded-lg border border-outline-variant/40 hover:bg-surface-container-low text-on-surface-variant hover:text-on-surface shadow-xs transition-colors shrink-0"
                            title="Segarkan">
                            <span class="material-symbols-outlined text-[20px]">refresh</span>
                        </a>
                    </div>
                </form>

                <!-- Data Table -->
                <div class="overflow-x-auto w-full">
                    <table class="w-full min-w-190px text-left border-collapse">
                        <thead>
                            <tr
                                class="bg-surface-container-low/60 text-on-surface-variant font-label-md text-label-md uppercase tracking-wider border-b border-outline-variant/40">
                                <th class="py-3.5 px-5 font-semibold">ID Tiket</th>
                                <th class="py-3.5 px-5 font-semibold">Pelapor &amp; No Whatsapp</th>
                                <th class="py-3.5 px-5 font-semibold">Rincian Kendala</th>
                                <th class="py-3.5 px-5 font-semibold">Layanan</th>
                                <th class="py-3.5 px-5 font-semibold">Waktu Penugasan</th>
                                <th class="py-3.5 px-5 text-right font-semibold">Aksi</th>
                            </tr>
                        </thead>
                        <tbody id="staf-active-table-body" class="text-on-surface font-body-sm text-body-sm divide-y divide-outline-variant/20">
                            @forelse($myTickets as $ticket)
                                <tr id="staf-myticket-{{ $ticket->id }}" data-ticket-id="{{ $ticket->id }}" onclick="window.location='{{ route('staf.tickets.chat', $ticket->id) }}'"
                                    class="hover:bg-primary/5 hover:border-l-4 hover:border-l-primary cursor-pointer transition-all group">
                                    <td class="py-4 px-5 align-top">
                                        <div class="flex items-center gap-2">
                                            <div class="w-1.5 h-8 bg-primary rounded-full shrink-0"></div>
                                            <span class="font-bold text-primary font-headline-sm">#{{ $ticket->id }}</span>
                                        </div>
                                    </td>
                                    <td class="py-4 px-5 align-top">
                                        <div class="flex flex-col">
                                            <span
                                                class="font-semibold text-on-surface">{{ $ticket->nama_pemohon ?? 'Pemohon' }}</span>
                                            <span class="text-xs text-on-surface-variant mt-0.5">{{ $ticket->nomor_wa }}</span>
                                        </div>
                                    </td>
                                    <td class="py-4 px-5 align-top max-w-xs">
                                        <p class="font-medium text-on-surface leading-snug">{{ $ticket->keluhan }}</p>
                                    </td>
                                    <td class="py-4 px-5 align-top whitespace-nowrap">
                                        <span id="service-badge-{{ $ticket->id }}"
                                            class="inline-flex items-center px-2.5 py-1 rounded bg-surface-container text-on-surface font-label-sm text-label-sm font-medium">
                                            {{ $ticket->layanan->nama_layanan ?? 'Umum' }}
                                        </span>
                                    </td>
                                    <td class="py-4 px-5 align-top whitespace-nowrap">
                                        <div class="flex flex-col text-xs text-on-surface-variant">
                                            <span
                                                class="font-semibold text-on-surface">{{ $ticket->assigned_at ? $ticket->assigned_at->diffForHumans() : '-' }}</span>
                                            <span>{{ $ticket->assigned_at ? $ticket->assigned_at->format('d M Y, H:i') : '' }}</span>
                                        </div>
                                    </td>
                                    <td class="py-4 px-5 align-top text-right whitespace-nowrap"
                                        onclick="event.stopPropagation()">
                                        <div class="flex items-center justify-end gap-2">
                                            <!-- Tombol Disposisi & Ubah Label (Bebas Bug Quote/Newline) -->
                                            <button type="button"
                                                data-ticket-id="{{ $ticket->id }}"
                                                data-kendala="{{ $ticket->keluhan }}"
                                                data-layanan-id="{{ $ticket->id_layanan }}"
                                                onclick="handleOpenDisposisi(this)"
                                                class="px-3 py-1.5 rounded-lg border border-outline-variant/80 bg-surface-container-lowest hover:bg-surface-container-low text-on-surface font-semibold text-xs transition-colors flex items-center gap-1.5 shadow-xs"
                                                title="Disposisi ke teknisi lain atau ubah layanan">
                                                <span
                                                    class="material-symbols-outlined text-[16px] text-on-surface-variant">swap_horiz</span>
                                                <span>Disposisi</span>
                                            </button>

                                            <!-- Tombol Selesai -->
                                            <form action="{{ route('staf.tickets.selesai', $ticket) }}" method="POST"
                                                onsubmit="return confirm('Apakah Anda yakin tugas pada tiket #{{ $ticket->id }} ini telah selesai dikerjakan?');"
                                                class="inline">
                                                @csrf
                                                <button type="submit"
                                                    class="px-3 py-1.5 rounded-lg bg-emerald-600 hover:bg-emerald-700 text-white font-semibold text-xs shadow-xs transition-colors flex items-center gap-1.5"
                                                    title="Tandai selesai &amp; tutup tiket">
                                                    <span class="material-symbols-outlined text-[16px]">check_circle</span>
                                                    <span>Selesai</span>
                                                </button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                            @empty
                                <tr id="staf-empty-state-row">
                                    <td colspan="6" class="py-12 text-center text-on-surface-variant">
                                        <div class="flex flex-col items-center justify-center">
                                            <div
                                                class="w-12 h-12 rounded-full bg-surface-container flex items-center justify-center text-on-surface-variant mb-3">
                                                <span class="material-symbols-outlined text-2xl">task_alt</span>
                                            </div>
                                            <span class="text-base font-semibold text-on-surface">Tidak ada tiket aktif yang
                                                ditugaskan</span>
                                            <p class="text-xs text-on-surface-variant mt-1 max-w-sm">Anda saat ini belum
                                                memiliki tiket yang sedang dalam pengerjaan. Silakan ambil dari antrean umum.
                                            </p>
                                            <a href="{{ route('staf.dashboard') }}"
                                                class="mt-4 px-4 py-2 bg-primary text-white text-xs font-semibold rounded-lg shadow-sm hover:bg-primary-container transition-colors">
                                                Lihat Antrean Tiket Masuk
                                            </a>
                                        </div>
                                    </td>
                                </tr>
                            @endforelse
                        </tbody>
                    </table>
                </div>

                <div
                    class="p-4 bg-surface-container-low/40 flex items-center justify-between border-t border-outline-variant/30 text-xs text-on-surface-variant">
                    <span>Menampilkan {{ count($myTickets) }} tiket aktif</span>
                </div>
            </div>

            <!-- 4. Modal Disposisi / Pengalihan & Ubah Label Layanan (Desain UI Identik) -->
            <div id="disposisiModal"
                onclick="if(event.target === this) closeDisposisiModal()"
                class="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-xs p-4 overflow-y-auto hidden">
                <div id="disposisiModalBox" onclick="event.stopPropagation()"
                    class="bg-surface-container-lowest rounded-2xl shadow-xl border border-outline-variant/40 w-full max-w-lg my-8 overflow-hidden flex flex-col transform transition-all duration-200 scale-95 opacity-0">
                    <!-- Modal Header -->
                    <div
                        class="px-6 py-4 bg-surface-container-low/60 border-b border-outline-variant/40 flex items-center justify-between">
                        <div class="flex items-center gap-2">
                            <span class="material-symbols-outlined text-primary text-[22px]">swap_horiz</span>
                            <h3 class="font-headline-sm text-base font-bold text-on-surface">
                                Disposisi &amp; Ubah Label Tiket <span id="disposisiTicketId"></span>
                            </h3>
                        </div>
                        <button type="button" onclick="closeDisposisiModal()" class="text-on-surface-variant hover:text-on-surface">
                            <span class="material-symbols-outlined text-[20px]">close</span>
                        </button>
                    </div>

                    <!-- Modal Body / Form -->
                    <form id="disposisiForm" action="#" method="POST" class="p-6 flex flex-col gap-4">
                        @csrf
                        <div
                            class="bg-surface-container-low/40 p-3 rounded-lg border border-outline-variant/30 text-xs text-on-surface-variant">
                            <span class="font-semibold text-on-surface">Kendala: </span>
                            <span id="disposisiKendala"></span>
                        </div>

                        <!-- Ubah Label Layanan -->
                        <div>
                            <label class="block text-xs font-semibold text-on-surface uppercase tracking-wider mb-1.5">
                                Layanan Baru <span class="text-error">*</span>
                            </label>
                            <select name="id_layanan" id="disposisiLayananSelect" required
                                class="w-full py-2.5 px-3 text-xs bg-surface-container-lowest border border-outline-variant/60 rounded-lg focus:outline-none focus:ring-2 focus:ring-primary text-on-surface">
                                @foreach($layanan as $l)
                                    <option value="{{ $l->id }}">
                                        {{ $l->nama_layanan }}
                                    </option>
                                @endforeach
                            </select>
                            <p class="text-[11px] text-on-surface-variant mt-1">Perbarui layanan jika tiket ini dialihkan
                                ke jenis layanan yang berbeda.</p>
                        </div>

                        <!-- Pilih Staf Teknisi Tujuan -->
                        <div>
                            <label class="block text-xs font-semibold text-on-surface uppercase tracking-wider mb-1.5">
                                Pilih Staf Teknisi Tujuan <span class="text-error">*</span>
                            </label>
                            <select name="target_user_id" required
                                class="w-full py-2.5 px-3 text-xs bg-surface-container-lowest border border-outline-variant/60 rounded-lg focus:outline-none focus:ring-2 focus:ring-primary text-on-surface">
                                <option value="">-- Pilih Staf Penerima --</option>
                                @foreach($otherStaff as $staff)
                                    <option value="{{ $staff->id }}">
                                        {{ $staff->name }} ({{ $staff->bidangStaf->nama_bidang ?? 'Staf Bidang' }})
                                    </option>
                                @endforeach
                            </select>
                            <p class="text-[11px] text-on-surface-variant mt-1">Pilih staf teknisi yang bertugas untuk
                                melanjutkan penanganan kendala ini.</p>
                        </div>

                        <!-- Modal Actions -->
                        <div class="flex items-center justify-end gap-2 pt-3 border-t border-outline-variant/40">
                            <button type="button" onclick="closeDisposisiModal()"
                                class="px-4 py-2 border border-outline-variant/60 rounded-lg text-xs font-semibold text-on-surface-variant hover:bg-surface-container-low transition-colors">
                                Batal
                            </button>
                            <button type="submit"
                                class="px-4 py-2 bg-primary hover:bg-[#172554] text-white text-xs font-semibold rounded-lg shadow-sm transition-colors flex items-center gap-1.5">
                                <span class="material-symbols-outlined text-[16px]">send</span>
                                <span>Simpan &amp; Disposisi</span>
                            </button>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    </div>

    <script>
        // Modal Disposisi Staf
        function handleOpenDisposisi(button) {
            const ticketId = button.dataset.ticketId;
            const kendala = button.dataset.kendala;
            const layananId = button.dataset.layananId;

            document.getElementById('disposisiTicketId').textContent = '#' + ticketId;
            document.getElementById('disposisiKendala').textContent = kendala;
            document.getElementById('disposisiForm').action = '/staf/tickets/' + ticketId + '/disposisi';

            if (layananId) {
                document.getElementById('disposisiLayananSelect').value = layananId;
            }

            const modal = document.getElementById('disposisiModal');
            const box = document.getElementById('disposisiModalBox');
            modal.classList.remove('hidden');
            setTimeout(() => {
                box.classList.remove('scale-95', 'opacity-0');
                box.classList.add('scale-100', 'opacity-100');
            }, 10);
        }

        function closeDisposisiModal() {
            const modal = document.getElementById('disposisiModal');
            const box = document.getElementById('disposisiModalBox');
            box.classList.remove('scale-100', 'opacity-100');
            box.classList.add('scale-95', 'opacity-0');
            setTimeout(() => {
                modal.classList.add('hidden');
            }, 150);
        }

        // Smart Polling Staf Tiket Saya
        (function() {
            let pollTimer = null;
            let currentActiveCount = {{ $statActive }};
            const csrfToken = '{{ csrf_token() }}';

            function getPollInterval() {
                return document.hidden ? 10000 : 4000;
            }

            function showToast(message, type = 'info') {
                let container = document.getElementById('live-toast-container');
                if (!container) {
                    container = document.createElement('div');
                    container.id = 'live-toast-container';
                    container.className = 'fixed bottom-5 right-5 z-50 flex flex-col gap-2 max-w-sm pointer-events-none';
                    document.body.appendChild(container);
                }

                const toast = document.createElement('div');
                toast.className = 'p-4 rounded-xl shadow-lg border text-sm flex items-center gap-3 transform transition-all duration-300 translate-y-4 opacity-0 pointer-events-auto bg-slate-900/90 text-white border-slate-700';
                toast.innerHTML = `
                    <span class="material-symbols-outlined text-[20px] text-emerald-400">
                        assignment_ind
                    </span>
                    <span class="flex-1 font-medium">${message}</span>
                `;
                container.appendChild(toast);

                setTimeout(() => {
                    toast.classList.remove('translate-y-4', 'opacity-0');
                }, 10);

                setTimeout(() => {
                    toast.classList.add('translate-y-4', 'opacity-0');
                    setTimeout(() => toast.remove(), 300);
                }, 4000);
            }

            function checkEmptyState() {
                const tbody = document.getElementById('staf-active-table-body');
                if (!tbody) return;
                const rows = tbody.querySelectorAll('tr[data-ticket-id]');
                if (rows.length === 0 && !document.getElementById('staf-empty-state-row')) {
                    const emptyTr = document.createElement('tr');
                    emptyTr.id = 'staf-empty-state-row';
                    emptyTr.innerHTML = `
                        <td colspan="6" class="py-12 text-center text-on-surface-variant">
                            <div class="flex flex-col items-center justify-center">
                                <div class="w-12 h-12 rounded-full bg-surface-container flex items-center justify-center text-on-surface-variant mb-3">
                                    <span class="material-symbols-outlined text-2xl">task_alt</span>
                                </div>
                                <span class="text-base font-semibold text-on-surface">Tidak ada tiket aktif yang ditugaskan</span>
                                <p class="text-xs text-on-surface-variant mt-1 max-w-sm">Anda saat ini belum memiliki tiket yang sedang dalam pengerjaan. Silakan ambil dari antrean umum.</p>
                                <a href="{{ route('staf.dashboard') }}" class="mt-4 px-4 py-2 bg-primary text-white text-xs font-semibold rounded-lg shadow-sm hover:bg-primary-container transition-colors">
                                    Lihat Antrean Tiket Masuk
                                </a>
                            </div>
                        </td>
                    `;
                    tbody.appendChild(emptyTr);
                }
            }

            function pollStafTiketSaya() {
                clearTimeout(pollTimer);
                fetch(`{{ route('staf.check-updates') }}`, {
                    headers: {
                        'X-Requested-With': 'XMLHttpRequest',
                        'Accept': 'application/json'
                    }
                })
                .then(res => {
                    if (!res.ok) throw new Error('Polling failed');
                    return res.json();
                })
                .then(data => {
                    if (data.counts) {
                        const activeEl = document.getElementById('staf-kpi-active');
                        const completedEl = document.getElementById('staf-kpi-completed-today');

                        if (activeEl && data.counts.tugas_saya !== undefined) {
                            if (data.counts.tugas_saya > currentActiveCount) {
                                showToast('Ada tiket baru yang ditugaskan kepada Anda!');
                            } else if (data.counts.tugas_saya < currentActiveCount) {
                                showToast('Tiket telah dicabut atau dialihkan dari tugas aktif Anda.');
                            }
                            currentActiveCount = data.counts.tugas_saya;
                            activeEl.innerText = data.counts.tugas_saya;
                        }

                        if (completedEl && data.counts.selesai_saya !== undefined) {
                            completedEl.innerText = data.counts.selesai_saya;
                        }

                        const unreadBadge = document.getElementById('unread-notif-badge');
                        if (unreadBadge && data.counts.unread_notif !== undefined) {
                            if (data.counts.unread_notif > 0) {
                                unreadBadge.innerText = data.counts.unread_notif;
                                unreadBadge.style.display = 'flex';
                            } else {
                                unreadBadge.style.display = 'none';
                            }
                        }
                    }

                    // 1. Sinkronisasi Real-Time Baris Tabel Tiket Saya
                    if (data.my_active_tickets) {
                        const tbody = document.getElementById('staf-active-table-body');
                        if (tbody) {
                            const activeIds = new Set(data.my_active_tickets.map(t => String(t.id)));

                            // Auto-Remove baris yang sudah tidak aktif (ditarik/selesai/dialihkan)
                            const existingRows = tbody.querySelectorAll('tr[data-ticket-id]');
                            existingRows.forEach(row => {
                                const rowTicketId = row.getAttribute('data-ticket-id');
                                if (!activeIds.has(rowTicketId)) {
                                    row.classList.add('opacity-0', 'transition-opacity', 'duration-300');
                                    setTimeout(() => {
                                        row.remove();
                                        checkEmptyState();
                                    }, 300);
                                }
                            });

                            // Auto-Insert baris tugas baru (Clean prepend tanpa animasi, konsisten dashboard)
                            if (data.my_active_tickets.length > 0) {
                                const emptyRow = document.getElementById('staf-empty-state-row');
                                if (emptyRow) emptyRow.remove();

                                data.my_active_tickets.forEach(ticket => {
                                    let existingRow = document.getElementById(`staf-myticket-${ticket.id}`);
                                    if (!existingRow) {
                                        const tr = document.createElement('tr');
                                        tr.id = `staf-myticket-${ticket.id}`;
                                        tr.setAttribute('data-ticket-id', ticket.id);
                                        tr.className = 'hover:bg-primary/5 hover:border-l-4 hover:border-l-primary cursor-pointer transition-all group';
                                        tr.onclick = () => window.location = ticket.chat_url;

                                        tr.innerHTML = `
                                            <td class="py-4 px-5 align-top">
                                                <div class="flex items-center gap-2">
                                                    <div class="w-1.5 h-8 bg-primary rounded-full shrink-0"></div>
                                                    <span class="font-bold text-primary font-headline-sm">#${ticket.id}</span>
                                                </div>
                                            </td>
                                            <td class="py-4 px-5 align-top">
                                                <div class="flex flex-col">
                                                    <span class="font-semibold text-on-surface">${ticket.nama_pemohon}</span>
                                                    <span class="text-xs text-on-surface-variant mt-0.5">${ticket.nomor_wa}</span>
                                                </div>
                                            </td>
                                            <td class="py-4 px-5 align-top max-w-xs">
                                                <p class="font-medium text-on-surface leading-snug">${ticket.keluhan}</p>
                                            </td>
                                            <td class="py-4 px-5 align-top whitespace-nowrap">
                                                <span id="service-badge-${ticket.id}" class="inline-flex items-center px-2.5 py-1 rounded bg-surface-container text-on-surface font-label-sm text-label-sm font-medium">
                                                    ${ticket.nama_layanan}
                                                </span>
                                            </td>
                                            <td class="py-4 px-5 align-top whitespace-nowrap">
                                                <div class="flex flex-col text-xs text-on-surface-variant">
                                                    <span class="font-semibold text-on-surface">${ticket.assigned_at_diff}</span>
                                                    <span>${ticket.assigned_at_formatted}</span>
                                                </div>
                                            </td>
                                            <td class="py-4 px-5 align-top text-right whitespace-nowrap" onclick="event.stopPropagation()">
                                                <div class="flex items-center justify-end gap-2">
                                                    <button type="button"
                                                        data-ticket-id="${ticket.id}"
                                                        data-kendala="${(ticket.keluhan || '').replace(/"/g, '&quot;')}"
                                                        data-layanan-id="${ticket.id_layanan || ''}"
                                                        onclick="handleOpenDisposisi(this)"
                                                        class="px-3 py-1.5 rounded-lg border border-outline-variant/80 bg-surface-container-lowest hover:bg-surface-container-low text-on-surface font-semibold text-xs transition-colors flex items-center gap-1.5 shadow-xs"
                                                        title="Disposisi ke teknisi lain atau ubah layanan">
                                                        <span class="material-symbols-outlined text-[16px] text-on-surface-variant">swap_horiz</span>
                                                        <span>Disposisi</span>
                                                    </button>
                                                    <form action="${ticket.selesai_url}" method="POST"
                                                        onsubmit="return confirm('Apakah Anda yakin tugas pada tiket #${ticket.id} ini telah selesai dikerjakan?');"
                                                        class="inline">
                                                        <input type="hidden" name="_token" value="${csrfToken}">
                                                        <button type="submit"
                                                            class="px-3 py-1.5 rounded-lg bg-emerald-600 hover:bg-emerald-700 text-white font-semibold text-xs shadow-xs transition-colors flex items-center gap-1.5"
                                                            title="Tandai selesai &amp; tutup tiket">
                                                            <span class="material-symbols-outlined text-[16px]">check_circle</span>
                                                            <span>Selesai</span>
                                                        </button>
                                                    </form>
                                                </div>
                                            </td>
                                        `;
                                        tbody.prepend(tr);
                                    }
                                });
                            } else {
                                checkEmptyState();
                            }
                        }
                    }

                    // 2. Pembaruan Badge Layanan pada Baris yang Sedang Tampil
                    if (data.recent_service_updates && data.recent_service_updates.length > 0) {
                        data.recent_service_updates.forEach(item => {
                            const badge = document.getElementById('service-badge-' + item.id);
                            if (badge && badge.textContent.trim() !== item.nama_layanan) {
                                badge.textContent = item.nama_layanan;
                            }
                        });
                    }
                })
                .catch(() => {})
                .finally(() => {
                    pollTimer = setTimeout(pollStafTiketSaya, getPollInterval());
                });
            }

            document.addEventListener('visibilitychange', function() {
                if (!document.hidden) {
                    pollStafTiketSaya();
                }
            });

            pollTimer = setTimeout(pollStafTiketSaya, getPollInterval());
        })();
    </script>
@endsection