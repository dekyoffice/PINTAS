@extends('layouts.staf')

<<<<<<< HEAD
@section('title', 'Dashboard Umum — Antrean Tiket')
=======
@section('title', 'Dashboard Umum')
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40

@section('content')
    <div class="flex flex-col w-full">
        <div class="p-4 sm:p-6 lg:p-8 flex flex-col gap-6 w-full">
            <!-- 1. Header Title Section -->
            <div class="flex flex-col gap-1">
                <div class="inline-flex items-center gap-2">
                    <span
                        class="px-2.5 py-0.5 rounded text-[11px] font-bold uppercase tracking-wider bg-blue-100 text-primary">
<<<<<<< HEAD
                        STAF OPERASIONAL LAPANGAN
                    </span>
                </div>
                <h1 class="text-2xl sm:text-3xl font-bold font-headline-lg text-on-surface tracking-tight mt-1">
                    Dashboard Umum — Antrean Tiket Masuk
                </h1>
                <p class="text-sm font-body-md text-on-surface-variant">
                    Pantau seluruh tiket yang masuk dari pengguna dan ambil tiket sesuai keahlian teknis Anda.
                </p>
=======
                        STAF BIDANG OPERATIONS
                    </span>
                </div>
                <h1 class="text-2xl sm:text-3xl font-bold font-headline-lg text-on-surface tracking-tight mt-1">
                    Dashboard Umum
                </h1>
                <!-- <p class="text-sm font-body-md text-on-surface-variant">
                    Pantau seluruh tiket yang masuk dari pengguna dan ambil tiket sesuai keahlian teknis Anda.
                </p> -->
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
            </div>

            <!-- 2. Top 3 Metric Cards (Grid 3 Columns) -->
            <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4 sm:gap-6">
                <!-- Card 1: Total Masuk Hari Ini -->
                <div
                    class="relative overflow-hidden bg-surface-container-lowest rounded-xl p-5 sm:p-6 border border-outline-variant/40 shadow-sm hover:shadow-md transition-shadow">
                    <div class="flex items-center justify-between">
                        <span
                            class="font-label-md text-label-md uppercase tracking-wider text-on-surface-variant font-semibold">
                            TOTAL TIKET MASUK
                        </span>
                        <div class="w-10 h-10 rounded-lg bg-blue-50 text-primary flex items-center justify-center">
                            <span class="material-symbols-outlined text-[22px]">confirmation_number</span>
                        </div>
                    </div>
                    <div class="mt-4 flex items-baseline">
                        <span id="staf-kpi-total" class="font-headline-lg text-3xl font-bold text-on-surface leading-none">
                            {{ $statTotal }}
                        </span>
                    </div>
                </div>

                <!-- Card 2: Belum Diambil (Open) -->
                <div
                    class="relative overflow-hidden bg-surface-container-lowest rounded-xl p-5 sm:p-6 border border-outline-variant/40 shadow-sm hover:shadow-md transition-shadow">
                    <div class="flex items-center justify-between">
                        <span
                            class="font-label-md text-label-md uppercase tracking-wider text-on-surface-variant font-semibold">
                            BELUM DIAMBIL (OPEN)
                        </span>
                        <div class="w-10 h-10 rounded-lg bg-blue-50 text-blue-700 flex items-center justify-center">
                            <span class="material-symbols-outlined text-[22px]">schedule</span>
                        </div>
                    </div>
                    <div class="mt-4 flex items-baseline">
                        <span id="staf-kpi-open" class="font-headline-lg text-3xl font-bold leading-none text-on-surface">
                            {{ $statOpen }}
                        </span>
                    </div>
                </div>

                <!-- Card 3: Sudah Diambil -->
                <div
                    class="relative overflow-hidden bg-surface-container-lowest rounded-xl p-5 sm:p-6 border border-outline-variant/40 shadow-sm hover:shadow-md transition-shadow sm:col-span-2 lg:col-span-1">
                    <div class="flex items-center justify-between">
                        <span
                            class="font-label-md text-label-md uppercase tracking-wider text-on-surface-variant font-semibold">
                            SUDAH DIAMBIL
                        </span>
                        <div class="w-10 h-10 rounded-lg bg-emerald-50 text-emerald-700 flex items-center justify-center">
                            <span class="material-symbols-outlined text-[22px]">assignment_turned_in</span>
                        </div>
                    </div>
                    <div class="mt-4 flex items-baseline">
                        <span id="staf-kpi-claimed" class="font-headline-lg text-3xl font-bold leading-none text-on-surface">
                            {{ $statClaimed }}
                        </span>
                    </div>
                </div>
            </div>

            <!-- 3. Filter Bar above Table -->
            <div
                class="bg-surface-container-lowest rounded-xl shadow-sm border border-outline-variant/40 overflow-hidden flex flex-col w-full">
                <form method="GET" action="{{ route('staf.dashboard') }}"
                    class="p-4 bg-surface-container-low/60 flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3 border-b border-outline-variant/40">
                    <div class="flex flex-col sm:flex-row flex-1 items-stretch sm:items-center gap-3 w-full">
                        <div class="relative w-full sm:w-80">
                            <span
                                class="material-symbols-outlined absolute left-3 top-1/2 -translate-y-1/2 text-[18px] text-on-surface-variant">filter_list</span>
                            <input
                                class="w-full pl-9 pr-8 py-2 bg-surface-container-lowest rounded-lg border border-outline-variant/50 font-body-sm text-body-sm text-on-surface placeholder:text-on-surface-variant focus:outline-none focus:ring-2 focus:ring-primary shadow-xs"
                                name="q" value="{{ $search }}" placeholder="Cari ID tiket, pelapor, kendala..." type="text">
                            @if($search)
                                <a href="{{ route('staf.dashboard', ['layanan' => $layananId]) }}"
                                    class="absolute right-2.5 top-1/2 -translate-y-1/2 text-on-surface-variant hover:text-on-surface">
                                    <span class="material-symbols-outlined text-[16px]">close</span>
                                </a>
                            @endif
                        </div>

                        <div class="w-full sm:w-64">
                            <select name="layanan" onchange="this.form.submit()"
                                class="w-full py-2 px-3 font-body-sm text-body-sm bg-surface-container-lowest border border-outline-variant/50 rounded-lg focus:outline-none focus:ring-2 focus:ring-primary text-on-surface shadow-xs">
                                <option value="">Semua Layanan</option>
                                @foreach($layanan as $l)
                                    <option value="{{ $l->id }}" {{ $layananId == $l->id ? 'selected' : '' }}>
                                        {{ $l->nama_layanan }}
                                    </option>
                                @endforeach
                            </select>
                        </div>
                    </div>

                    <div class="flex items-center gap-2 self-end sm:self-auto">
                        <a href="{{ route('staf.dashboard') }}"
                            class="p-2 rounded-lg border border-outline-variant/50 bg-surface-container-lowest text-on-surface-variant hover:text-primary hover:bg-surface-container transition-colors flex items-center justify-center shadow-xs"
                            title="Muat Ulang Antrean">
                            <span class="material-symbols-outlined text-[20px]">refresh</span>
                        </a>
                    </div>
                </form>

                <!-- 4. Table: Antrean Tiket Masuk -->
                <div class="overflow-x-auto w-full">
                    <table class="w-full min-w-190px text-left border-collapse">
                        <thead>
                            <tr
                                class="bg-surface-container-low/60 text-on-surface-variant font-label-sm text-label-sm uppercase tracking-wider border-b border-outline-variant/40">
                                <th class="py-3.5 px-5 font-semibold">ID TIKET</th>
                                <th class="py-3.5 px-5 font-semibold">PELAPOR &amp; NO WHATSAPP</th>
                                <th class="py-3.5 px-5 font-semibold">KENDALA</th>
                                <th class="py-3.5 px-5 font-semibold">LAYANAN</th>
                                <th class="py-3.5 px-5 font-semibold">STATUS</th>
                                <th class="py-3.5 px-5 font-semibold">WAKTU MASUK</th>
                                <th class="py-3.5 px-5 text-right font-semibold">AKSI</th>
                            </tr>
                        </thead>
                        <tbody id="staf-ticket-table-body" class="font-body-sm text-body-sm text-on-surface divide-y divide-outline-variant/20">
                            @forelse($tickets as $ticket)
                                <tr id="staf-row-{{ $ticket->id }}" onclick="window.location='{{ route('staf.tickets.chat', $ticket->id) }}'"
                                    class="hover:bg-primary/5 hover:border-l-primary cursor-pointer group">
                                    <td class="py-4 px-5 whitespace-nowrap font-bold text-primary">
                                        #{{ $ticket->id }}
                                    </td>
                                    <td class="py-4 px-5 whitespace-nowrap text-on-surface">
                                        <div class="flex flex-col">
                                            <span class="font-medium">{{ $ticket->nama_pemohon ?? 'Pemohon' }}</span>
                                            <span class="text-xs text-on-surface-variant">{{ $ticket->nomor_wa }}</span>
                                        </div>
                                    </td>
                                    <td class="py-4 px-5 text-on-surface max-w-xs truncate" title="{{ $ticket->keluhan }}">
                                        {{ $ticket->keluhan }}
                                    </td>
                                    <td class="py-4 px-5 whitespace-nowrap">
                                        <span id="service-badge-{{ $ticket->id }}"
                                            class="inline-flex items-center px-2.5 py-1 rounded bg-surface-container text-on-surface font-label-sm text-label-sm font-medium">
                                            {{ $ticket->layanan->nama_layanan ?? 'Umum' }}
                                        </span>
                                    </td>
                                    <td class="py-4 px-5 whitespace-nowrap">
                                        @if($ticket->status === 'open')
                                            <span id="status-badge-{{ $ticket->id }}"
                                                class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-blue-50 text-blue-700 border border-blue-200">
                                                <span class="w-1.5 h-1.5 rounded-full bg-blue-600"></span> Open
                                            </span>
                                        @elseif($ticket->status === 'progress')
                                            <span id="status-badge-{{ $ticket->id }}"
                                                class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-amber-50 text-amber-700 border border-amber-200">
                                                <span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> In Progress
                                            </span>
                                        @else
                                            <span id="status-badge-{{ $ticket->id }}"
                                                class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-700 border border-emerald-200">
                                                <span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> Selesai
                                            </span>
                                        @endif
                                    </td>
                                    <td class="py-4 px-5 whitespace-nowrap text-on-surface-variant text-xs">
                                        {{ $ticket->created_at->diffForHumans() }}
                                    </td>
                                    <td id="action-cell-{{ $ticket->id }}" class="py-4 px-5 text-right whitespace-nowrap" onclick="event.stopPropagation()">
                                        @if($ticket->status === 'open')
                                            <form action="{{ route('staf.tickets.ambil', $ticket) }}" method="POST"
                                                onsubmit="return confirm('Apakah Anda yakin ingin mengambil tiket #{{ $ticket->id }} ini?');"
                                                class="inline">
                                                @csrf
                                                {{-- Ambil Tiket--}}
                                                <button type="submit"
                                                    class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#1e3a8a] hover:bg-[#172554] text-white text-xs font-medium rounded-lg shadow-sm transition-colors"
                                                    title="Ambil Tiket">
                                                    <span class="material-symbols-outlined text-[16px]">touch_app</span>
                                                    <span>Ambil Tiket</span>
                                                </button>
                                               {{-- Ubah Layanan --}}
                                                <button type="button"
                                                    onclick="openLayananModal({{ $ticket->id }}, '{{ $ticket->id_layanan }}')"
                                                    class="inline-flex items-center gap-1.5 px-2.5 py-1.5 border border-outline-variant/60 text-on-surface-variant hover:text-on-surface hover:bg-surface-container text-xs font-medium rounded-lg shadow-xs transition-colors"
                                                    title="Ubah Layanan">
                                                    <span class="material-symbols-outlined text-[16px]">label</span>
                                                    <span class="hidden sm:inline">Ubah Layanan</span>
                                                </button>
                                            </form>
                                        @endif
                                    </td>
                                </tr>
                            @empty
                                <tr id="staf-empty-row">
                                    <td colspan="7" class="py-12 text-center text-on-surface-variant">
                                        <div class="flex flex-col items-center justify-center">
                                            <div
                                                class="w-12 h-12 rounded-full bg-surface-container flex items-center justify-center text-on-surface-variant mb-3">
                                                <span class="material-symbols-outlined text-2xl">search_off</span>
                                            </div>
                                            <span class="text-base font-semibold text-on-surface">Tidak ada tiket di antrean
                                                umum</span>
                                            <p class="text-xs text-on-surface-variant mt-1 max-w-sm">Saat ini belum ada tiket
                                                berstatus open yang tersedia untuk diambil.</p>
                                        </div>
                                    </td>
                                </tr>
                            @endforelse
                        </tbody>
                    </table>
                </div>

                <!-- Table Footer / Pagination -->
                @if($tickets->hasPages())
                    <div
                        class="p-4 bg-surface-container-lowest border-t border-outline-variant/30 flex items-center justify-between font-label-sm text-label-sm text-on-surface-variant">
                        {{ $tickets->links() }}
                    </div>
                @endif
            </div>
        </div>
    </div>

    {{-- MODAL: Ubah Layanan --}}
    <div class="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50 backdrop-blur-xs transition-opacity hidden"
        id="layananModal">
        <div class="bg-surface-container-lowest rounded-xl max-w-lg w-full p-6 shadow-xl border border-outline-variant/40 flex flex-col gap-4 transform transition-all scale-95 opacity-0"
            id="layananModalBox">
            <div class="flex items-start justify-between">
                <div class="w-10 h-10 rounded-lg bg-blue-50 text-primary flex items-center justify-center shrink-0">
                    <span class="material-symbols-outlined text-[24px]">label</span>
                </div>
                <button
                    class="w-8 h-8 rounded-lg flex items-center justify-center text-on-surface-variant hover:text-on-surface hover:bg-surface-container transition-colors"
                    onclick="closeLayananModal()" type="button">
                    <span class="material-symbols-outlined text-[20px]">close</span>
                </button>
            </div>
            <div class="flex flex-col gap-1">
                <h3 class="text-lg font-bold font-headline-md text-on-surface">Ubah Layanan</h3>
                <p class="text-xs font-body-sm text-on-surface-variant">Pilih layanan baru untuk tiket ini.</p>
            </div>
            <form id="layananForm" method="POST">
                @csrf
                <div class="flex flex-col gap-4">
                    <div class="flex flex-col gap-1.5">
                        <label class="font-label-sm text-xs uppercase font-semibold text-on-surface-variant"
                            for="id_layanan">Layanan <span class="text-error">*</span></label>
                        <select name="id_layanan" id="id_layanan"
                            class="w-full bg-surface-container-lowest text-on-surface rounded-lg p-2.5 text-sm font-body-sm border border-outline-variant/50 focus:outline-none focus:ring-2 focus:ring-primary shadow-xs"
                            required>
                            @foreach($layanan as $l)
                                <option value="{{ $l->id }}">{{ $l->nama_layanan }}</option>
                            @endforeach
                        </select>
                    </div>
                    <div class="flex items-center justify-end gap-2 pt-2 border-t border-outline-variant/30">
                        <button
                            class="px-4 py-2 rounded-lg bg-surface-container text-on-surface hover:bg-surface-container-high text-xs font-medium transition-colors"
                            onclick="closeLayananModal()" type="button">Batal</button>
                        <button
                            class="px-4 py-2 rounded-lg bg-[#1e3a8a] hover:bg-[#172554] text-white text-xs font-medium shadow-sm flex items-center gap-1.5 transition-all"
                            type="submit">
                            <span class="material-symbols-outlined text-[16px]">save</span>
                            <span>Simpan Perubahan</span>
                        </button>
                    </div>
                </div>
            </form>
        </div>
    </div>

    <script>
        // Layanan Modal
        function openLayananModal(ticketId, currentLayananId) {
            document.getElementById('layananForm').action = '/staf/tickets/' + ticketId + '/ubah-layanan';
            if (currentLayananId) {
                document.getElementById('id_layanan').value = currentLayananId;
            }
            const modal = document.getElementById('layananModal');
            const box = document.getElementById('layananModalBox');
            modal.classList.remove('hidden');
            setTimeout(() => { box.classList.remove('scale-95', 'opacity-0'); box.classList.add('scale-100', 'opacity-100'); }, 10);
        }
        function closeLayananModal() {
            const modal = document.getElementById('layananModal');
            const box = document.getElementById('layananModalBox');
            box.classList.remove('scale-100', 'opacity-100');
            box.classList.add('scale-95', 'opacity-0');
            setTimeout(() => { modal.classList.add('hidden'); }, 150);
        }

        // Close modals on backdrop click
        document.getElementById('distribusiModal')?.addEventListener('click', function (e) { if (e.target === this) closeDistribusiModal(); });
        document.getElementById('layananModal')?.addEventListener('click', function (e) { if (e.target === this) closeLayananModal(); });

        // Smart Polling Staf Dashboard Antrean
        (function() {
            let highestTicketId = {{ $tickets->max('id') ?? 0 }};
            const csrfToken = '{{ csrf_token() }}';
            const isFiltering = {{ !empty($search) || !empty($layananId) ? 'true' : 'false' }};
            let pollTimer = null;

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
                const isSuccess = (type === 'success');
                toast.className = `p-4 rounded-xl shadow-lg border text-sm flex items-center gap-3 transform transition-all duration-300 translate-y-4 opacity-0 pointer-events-auto ${
                    isSuccess ? 'bg-emerald-900/90 text-white border-emerald-700' : 'bg-slate-900/90 text-white border-slate-700'
                }`;
                toast.innerHTML = `
                    <span class="material-symbols-outlined text-[20px] ${isSuccess ? 'text-emerald-400' : 'text-blue-400'}">
                        ${isSuccess ? 'assignment_ind' : 'info'}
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

            function pollStafDashboard() {
                clearTimeout(pollTimer);
                fetch(`{{ route('staf.check-updates') }}?last_ticket_id=${highestTicketId}`, {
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
                        const totalEl = document.getElementById('staf-kpi-total');
                        const openEl = document.getElementById('staf-kpi-open');
                        const claimedEl = document.getElementById('staf-kpi-claimed');

                        if (totalEl && data.counts.total !== undefined) totalEl.innerText = data.counts.total;
                        if (openEl && data.counts.open !== undefined) openEl.innerText = data.counts.open;
                        if (claimedEl && data.counts.claimed !== undefined) claimedEl.innerText = data.counts.claimed;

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

                    if (data.has_new_assigned) {
                        showToast('Ada tiket baru yang ditugaskan kepada Anda!', 'success');
                    }

                    if (data.has_new && data.new_tickets && data.new_tickets.length > 0) {
                        showToast(`${data.new_tickets.length} tiket baru masuk ke antrean umum.`);

                        if (!isFiltering) {
                            document.getElementById('staf-empty-row')?.remove();
                            const tbody = document.getElementById('staf-ticket-table-body');
                            if (tbody) {
                                data.new_tickets.forEach(ticket => {
                                    if (document.getElementById('staf-row-' + ticket.id)) return;
                                    if (ticket.id > highestTicketId) highestTicketId = ticket.id;

                                    const tr = document.createElement('tr');
                                    tr.id = 'staf-row-' + ticket.id;
                                    tr.className = 'hover:bg-primary/5 hover:border-l-primary cursor-pointer group';
                                    tr.onclick = () => window.location = ticket.chat_url;
                                    tr.innerHTML = `
                                        <td class="py-4 px-5 whitespace-nowrap font-bold text-primary">#${ticket.id}</td>
                                        <td class="py-4 px-5 whitespace-nowrap text-on-surface">
                                            <div class="flex flex-col">
                                                <span class="font-medium">${ticket.nama_pemohon}</span>
                                                <span class="text-xs text-on-surface-variant">${ticket.nomor_wa}</span>
                                            </div>
                                        </td>
                                        <td class="py-4 px-5 text-on-surface max-w-xs truncate" title="${ticket.keluhan}">${ticket.keluhan}</td>
                                        <td class="py-4 px-5 whitespace-nowrap">
                                            <span id="service-badge-${ticket.id}" class="inline-flex items-center px-2.5 py-1 rounded bg-surface-container text-on-surface font-label-sm text-label-sm font-medium">${ticket.layanan}</span>
                                        </td>
                                        <td class="py-4 px-5 whitespace-nowrap">
                                            <span id="status-badge-${ticket.id}" class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-blue-50 text-blue-700 border border-blue-200">
                                                <span class="w-1.5 h-1.5 rounded-full bg-blue-600"></span> Open
                                            </span>
                                        </td>
                                        <td class="py-4 px-5 whitespace-nowrap text-on-surface-variant text-xs">${ticket.created_at_human}</td>
                                        <td id="action-cell-${ticket.id}" class="py-4 px-5 text-right whitespace-nowrap" onclick="event.stopPropagation()">
                                            <form action="${ticket.ambil_url}" method="POST" onsubmit="return confirm('Apakah Anda yakin ingin mengambil tiket #${ticket.id} ini?');" class="inline">
                                                <input type="hidden" name="_token" value="${csrfToken}">
                                                <button type="submit" class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#1e3a8a] hover:bg-[#172554] text-white text-xs font-medium rounded-lg shadow-sm transition-colors" title="Ambil Tiket">
                                                    <span class="material-symbols-outlined text-[16px]">touch_app</span>
                                                    <span>Ambil Tiket</span>
                                                </button>
                                                <button type="button" onclick="openLayananModal(${ticket.id}, '${ticket.id_layanan || ''}')" class="inline-flex items-center gap-1.5 px-2.5 py-1.5 border border-outline-variant/60 text-on-surface-variant hover:text-on-surface hover:bg-surface-container text-xs font-medium rounded-lg shadow-xs transition-colors" title="Ubah Layanan">
                                                    <span class="material-symbols-outlined text-[16px]">label</span>
                                                    <span class="hidden sm:inline">Ubah Layanan</span>
                                                </button>
                                            </form>
                                        </td>
                                    `;
                                    tbody.prepend(tr);
                                });
                            }
                        }
                    }

                    // 1. Penanganan Tiket Ditarik / Re-opened ke Antrean Terbuka
                    if (data.reopened_tickets && data.reopened_tickets.length > 0 && !isFiltering) {
                        const tbody = document.getElementById('staf-ticket-table-body');
                        if (tbody) {
                            document.getElementById('staf-empty-row')?.remove();
                            data.reopened_tickets.forEach(ticket => {
                                const openActionsHtml = `
                                    <form action="${ticket.ambil_url}" method="POST" onsubmit="return confirm('Apakah Anda yakin ingin mengambil tiket #${ticket.id} ini?');" class="inline">
                                        <input type="hidden" name="_token" value="${csrfToken}">
                                        <button type="submit" class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#1e3a8a] hover:bg-[#172554] text-white text-xs font-medium rounded-lg shadow-sm transition-colors" title="Ambil Tiket">
                                            <span class="material-symbols-outlined text-[16px]">touch_app</span>
                                            <span>Ambil Tiket</span>
                                        </button>
                                        <button type="button" onclick="openLayananModal(${ticket.id}, '${ticket.id_layanan || ''}')" class="inline-flex items-center gap-1.5 px-2.5 py-1.5 border border-outline-variant/60 text-on-surface-variant hover:text-on-surface hover:bg-surface-container text-xs font-medium rounded-lg shadow-xs transition-colors" title="Ubah Layanan">
                                            <span class="material-symbols-outlined text-[16px]">label</span>
                                            <span class="hidden sm:inline">Ubah Layanan</span>
                                        </button>
                                    </form>
                                `;

                                const existingRow = document.getElementById('staf-row-' + ticket.id);
                                if (existingRow) {
                                    const statusBadge = document.getElementById('status-badge-' + ticket.id);
                                    if (statusBadge && !statusBadge.innerHTML.includes('Open')) {
                                        statusBadge.className = 'inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-blue-50 text-blue-700 border border-blue-200';
                                        statusBadge.innerHTML = '<span class="w-1.5 h-1.5 rounded-full bg-blue-600"></span> Open';
                                    }
                                    const actionCell = document.getElementById('action-cell-' + ticket.id);
                                    if (actionCell && !actionCell.querySelector('form')) {
                                        actionCell.innerHTML = openActionsHtml;
                                    }
                                    return;
                                }

                                const tr = document.createElement('tr');
                                tr.id = 'staf-row-' + ticket.id;
                                tr.className = 'hover:bg-primary/5 hover:border-l-primary cursor-pointer group';
                                tr.onclick = () => window.location = ticket.chat_url;
                                tr.innerHTML = `
                                    <td class="py-4 px-5 whitespace-nowrap font-bold text-primary">#${ticket.id}</td>
                                    <td class="py-4 px-5 whitespace-nowrap text-on-surface">
                                        <div class="flex flex-col">
                                            <span class="font-medium">${ticket.nama_pemohon}</span>
                                            <span class="text-xs text-on-surface-variant">${ticket.nomor_wa}</span>
                                        </div>
                                    </td>
                                    <td class="py-4 px-5 text-on-surface max-w-xs truncate" title="${ticket.keluhan}">${ticket.keluhan}</td>
                                    <td class="py-4 px-5 whitespace-nowrap">
                                        <span id="service-badge-${ticket.id}" class="inline-flex items-center px-2.5 py-1 rounded bg-surface-container text-on-surface font-label-sm text-label-sm font-medium">${ticket.layanan}</span>
                                    </td>
                                    <td class="py-4 px-5 whitespace-nowrap">
                                        <span id="status-badge-${ticket.id}" class="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-blue-50 text-blue-700 border border-blue-200">
                                            <span class="w-1.5 h-1.5 rounded-full bg-blue-600"></span> Open
                                        </span>
                                    </td>
                                    <td class="py-4 px-5 whitespace-nowrap text-on-surface-variant text-xs">${ticket.created_at_human}</td>
                                    <td id="action-cell-${ticket.id}" class="py-4 px-5 text-right whitespace-nowrap" onclick="event.stopPropagation()">
                                        ${openActionsHtml}
                                    </td>
                                `;
                                tbody.prepend(tr);
                            });
                        }
                    }

                    // 2. Pembaruan Badge Layanan, Status (In Progress / Selesai) pada Baris yang Sedang Tampil
                    if (data.recent_service_updates && data.recent_service_updates.length > 0) {
                        data.recent_service_updates.forEach(item => {
                            const badge = document.getElementById('service-badge-' + item.id);
                            if (badge && badge.textContent.trim() !== item.nama_layanan) {
                                badge.textContent = item.nama_layanan;
                            }

                            const statusBadge = document.getElementById('status-badge-' + item.id);
                            const actionCell = document.getElementById('action-cell-' + item.id);

                            if (item.status === 'progress') {
                                if (statusBadge && !statusBadge.innerHTML.includes('In Progress')) {
                                    statusBadge.className = 'inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-amber-50 text-amber-700 border border-amber-200';
                                    statusBadge.innerHTML = '<span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> In Progress';
                                }
                                if (actionCell) {
                                    actionCell.innerHTML = '';
                                }
                            } else if (item.status === 'selesai') {
                                if (statusBadge && !statusBadge.innerHTML.includes('Selesai')) {
                                    statusBadge.className = 'inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-700 border border-emerald-200';
                                    statusBadge.innerHTML = '<span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> Selesai';
                                }
                                if (actionCell) {
                                    actionCell.innerHTML = '';
                                }
                            }
                        });
                    }

                    // 3. Pembaruan Status Real-Time: Tiket yang Diambil Petugas Lain
                    if (data.recent_progress_updates && data.recent_progress_updates.length > 0) {
                        data.recent_progress_updates.forEach(item => {
                            const statusBadge = document.getElementById('status-badge-' + item.id);
                            if (statusBadge && !statusBadge.innerHTML.includes('In Progress')) {
                                statusBadge.className = 'inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-amber-50 text-amber-700 border border-amber-200';
                                statusBadge.innerHTML = '<span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> In Progress';
                            }

                            const actionCell = document.getElementById('action-cell-' + item.id);
                            if (actionCell) {
                                actionCell.innerHTML = '';
                            }
                        });
                    }
                })
                .catch(() => {})
                .finally(() => {
                    pollTimer = setTimeout(pollStafDashboard, getPollInterval());
                });
            }

            document.addEventListener('visibilitychange', function() {
                if (!document.hidden) {
                    pollStafDashboard();
                }
            });

            pollTimer = setTimeout(pollStafDashboard, getPollInterval());
        })();
    </script>
@endsection