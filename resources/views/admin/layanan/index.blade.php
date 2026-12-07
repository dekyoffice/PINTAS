@extends('layouts.admin')
@section('title', 'Manajemen Layanan')
@section('content')
  <div class="flex flex-col w-full">
    <div class="p-4 sm:p-6 lg:p-8 flex flex-col gap-6 w-full">
      <!-- 1. Header Title & Action Bar -->
      <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div class="flex flex-col gap-1">
          <div class="inline-flex items-center gap-2">
            <span class="px-2.5 py-0.5 rounded text-[11px] font-bold uppercase tracking-wider bg-blue-100 text-primary">
<<<<<<< HEAD
              ADMINISTRASI SISTEM • DATA MASTER
=======
              ADMIN OPERATIONS
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
            </span>
          </div>
          <h1 class="text-2xl sm:text-3xl font-bold font-headline-lg text-on-surface tracking-tight mt-1">
            Manajemen Layanan <span class="sr-only">Layanan Management</span>
          </h1>
<<<<<<< HEAD
          <p class="text-sm font-body-md text-on-surface-variant max-w-2xl">
            Kelola data master layanan helpdesk PINTAS, status keaktifan katalog chatbot WhatsApp, dan klasifikasi penugasan tiket.
          </p>
=======
          <!-- <p class="text-sm font-body-md text-on-surface-variant max-w-2xl">
            Kelola data master layanan helpdesk PINTAS, status keaktifan katalog chatbot WhatsApp, dan klasifikasi penugasan tiket.
          </p> -->
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
        </div>
        <div class="flex items-center gap-3 self-start sm:self-auto">
          <button
            class="inline-flex items-center gap-2 px-4 py-2.5 rounded-lg bg-primary text-on-primary font-headline-sm text-headline-sm font-semibold shadow-sm hover:bg-[#172554] transition-all active:scale-[0.98] cursor-pointer"
            id="addLayananBtn" type="button">
            <span class="material-symbols-outlined text-[20px]">add_circle</span>
            <span>Tambah Layanan</span>
          </button>
        </div>
      </div>

      <!-- Flash Messages -->
      @if(session('success'))
        <div class="p-4 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm font-medium flex items-center gap-2.5 shadow-xs">
          <span class="material-symbols-outlined text-emerald-600 text-[22px]">check_circle</span>
          <span>{{ session('success') }}</span>
        </div>
      @endif

      @if(session('error'))
        <div class="p-4 rounded-xl bg-red-50 border border-red-200 text-red-800 text-sm font-medium flex items-center gap-2.5 shadow-xs">
          <span class="material-symbols-outlined text-red-600 text-[22px]">error</span>
          <span>{{ session('error') }}</span>
        </div>
      @endif

      @if($errors->any())
        <div class="p-4 rounded-xl bg-red-50 border border-red-200 text-red-800 text-sm font-medium flex flex-col gap-1 shadow-xs">
          <div class="flex items-center gap-2 font-semibold">
            <span class="material-symbols-outlined text-red-600 text-[20px]">warning</span>
            <span>Terdapat kesalahan validasi:</span>
          </div>
          <ul class="list-disc list-inside text-xs pl-6 text-red-700">
            @foreach($errors->all() as $error)
              <li>{{ $error }}</li>
            @endforeach
          </ul>
        </div>
      @endif

      <!-- 2. Metric Summary KPI Cards -->
      <div class="grid grid-cols-1 sm:grid-cols-3 gap-4 sm:gap-6">
        <!-- Card 1: Total Layanan -->
        <div
          class="relative overflow-hidden bg-surface-container-lowest rounded-xl p-5 sm:p-6 border border-outline-variant/40 shadow-sm hover:shadow-md transition-shadow">
          <div class="flex items-center justify-between">
            <span class="font-label-md text-label-md uppercase tracking-wider text-on-surface-variant font-semibold">
              Total Layanan
            </span>
            <div class="w-10 h-10 rounded-lg bg-blue-50 text-primary flex items-center justify-center">
              <span class="material-symbols-outlined text-[22px]">room_service</span>
            </div>
          </div>
          <div class="mt-4 flex items-baseline gap-2">
            <span class="font-headline-lg text-3xl font-bold text-on-surface leading-none">
              {{ $totalLayanan }}
            </span>
            <span class="text-xs font-medium text-on-surface-variant">Layanan Terdaftar</span>
          </div>
        </div>

        <!-- Card 2: Layanan Aktif -->
        <div
          class="relative overflow-hidden bg-surface-container-lowest rounded-xl p-5 sm:p-6 border border-outline-variant/40 shadow-sm hover:shadow-md transition-shadow">
          <div class="flex items-center justify-between">
            <span class="font-label-md text-label-md uppercase tracking-wider text-on-surface-variant font-semibold">
              Layanan Aktif
            </span>
            <div class="w-10 h-10 rounded-lg bg-emerald-50 text-emerald-700 flex items-center justify-center">
              <span class="material-symbols-outlined text-[22px]">check_circle</span>
            </div>
          </div>
          <div class="mt-4 flex items-baseline gap-2">
            <span class="font-headline-lg text-3xl font-bold text-emerald-700 leading-none">
              {{ $totalAktif }}
            </span>
            <span class="text-xs font-medium text-emerald-600">Muncul di Katalog WhatsApp</span>
          </div>
        </div>

        <!-- Card 3: Layanan Nonaktif -->
        <div
          class="relative overflow-hidden bg-surface-container-lowest rounded-xl p-5 sm:p-6 border border-outline-variant/40 shadow-sm hover:shadow-md transition-shadow">
          <div class="flex items-center justify-between">
            <span class="font-label-md text-label-md uppercase tracking-wider text-on-surface-variant font-semibold">
              Layanan Dinonaktifkan
            </span>
            <div class="w-10 h-10 rounded-lg bg-gray-100 text-gray-600 flex items-center justify-center">
              <span class="material-symbols-outlined text-[22px]">pause_circle</span>
            </div>
          </div>
          <div class="mt-4 flex items-baseline gap-2">
            <span class="font-headline-lg text-3xl font-bold text-gray-600 leading-none">
              {{ $totalNonaktif }}
            </span>
<<<<<<< HEAD
            <span class="text-xs font-medium text-on-surface-variant">Riwayat Tiket Tetap Terjaga</span>
=======
            <span class="text-xs font-medium text-on-surface-variant">Layanan</span>
>>>>>>> 6ea5088ddad2b5761748a5fc6e39febce3dd0b40
          </div>
        </div>
      </div>

      <!-- 3. Tabel Data Master Layanan & Filter Toolbar -->
      <div
        class="bg-surface-container-lowest rounded-xl border border-outline-variant/40 shadow-sm overflow-hidden flex flex-col">
        <!-- Filter Toolbar -->
        <div
          class="p-4 sm:p-5 border-b border-outline-variant/30 flex flex-col sm:flex-row sm:items-center justify-between gap-4 bg-surface-container-low/40">
          <div class="flex items-center gap-2.5">
            <div class="w-8 h-8 rounded-lg bg-primary/10 text-primary flex items-center justify-center">
              <span class="material-symbols-outlined text-[20px]">list_alt</span>
            </div>
            <h2 class="text-base font-bold font-headline-sm text-on-surface">Daftar Layanan Sistem</h2>
            <span class="px-2 py-0.5 rounded-full text-xs font-semibold bg-surface-container-high text-on-surface-variant">
              {{ $layananList->total() }} Data
            </span>
          </div>

          <!-- Search & Status Filter Form -->
          <form method="GET" action="{{ route('admin.layanan.index') }}" class="flex flex-wrap items-center gap-2 w-full sm:w-auto">
            <!-- Filter Status -->
            <select name="status" onchange="this.form.submit()"
              class="px-3 py-2 bg-surface-container-lowest rounded-lg border border-outline-variant/50 text-xs sm:text-sm font-body-sm text-on-surface focus:outline-none focus:ring-2 focus:ring-primary/20">
              <option value="">Semua Status</option>
              <option value="aktif" {{ request('status') === 'aktif' ? 'selected' : '' }}>Aktif</option>
              <option value="nonaktif" {{ request('status') === 'nonaktif' ? 'selected' : '' }}>Nonaktif</option>
            </select>

            <!-- Search Input -->
            <div class="relative flex-1 sm:w-64">
              <span class="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none text-on-surface-variant">
                <span class="material-symbols-outlined text-[18px]">search</span>
              </span>
              <input type="text" name="search" value="{{ request('search', request('q')) }}"
                placeholder="Cari nama layanan..."
                class="w-full pl-9 pr-4 py-2 bg-surface-container-lowest rounded-lg border border-outline-variant/50 text-sm focus:outline-none focus:ring-2 focus:ring-primary/20 focus:border-primary placeholder-on-surface-variant/60" />
            </div>

            @if(request('search') || request('q') || request('status'))
              <a href="{{ route('admin.layanan.index') }}"
                class="p-2 rounded-lg text-on-surface-variant hover:bg-surface-container-high transition-colors"
                title="Reset Pencarian">
                <span class="material-symbols-outlined text-[20px]">close</span>
              </a>
            @endif

            <button type="submit"
              class="hidden sm:inline-flex items-center px-3.5 py-2 rounded-lg bg-surface-container text-on-surface text-sm font-semibold hover:bg-surface-container-high transition-colors cursor-pointer">
              Cari
            </button>
          </form>
        </div>

        <!-- Table Container -->
        <div class="overflow-x-auto">
          <table class="w-full text-left border-collapse">
            <thead>
              <tr class="bg-surface-container-low border-b border-outline-variant/30 text-on-surface-variant">
                <th scope="col" class="px-4 py-3.5 text-xs font-bold font-label-md uppercase tracking-wider w-16 text-center">
                  NO
                </th>
                <th scope="col" class="px-4 py-3.5 text-xs font-bold font-label-md uppercase tracking-wider">
                  NAMA LAYANAN
                </th>
                <th scope="col" class="px-4 py-3.5 text-xs font-bold font-label-md uppercase tracking-wider text-center">
                  STATUS
                </th>
                <th scope="col" class="px-4 py-3.5 text-xs font-bold font-label-md uppercase tracking-wider">
                  TANGGAL DIBUAT
                </th>
                <th scope="col" class="px-4 py-3.5 text-xs font-bold font-label-md uppercase tracking-wider text-right pr-6">
                  AKSI
                </th>
              </tr>
            </thead>
            <tbody class="divide-y divide-outline-variant/20 text-sm font-body-sm text-on-surface">
              @forelse($layananList as $index => $layanan)
                <tr class="hover:bg-surface-container-low/50 transition-colors">
                  <td class="px-4 py-4 text-center font-medium text-on-surface-variant">
                    {{ $layananList->firstItem() + $index }}
                  </td>
                  <td class="px-4 py-4">
                    <div class="flex items-center gap-3">
                      <div class="w-8 h-8 rounded-lg {{ $layanan->status_aktif ? 'bg-blue-50 text-primary' : 'bg-gray-100 text-gray-400' }} flex items-center justify-center shrink-0">
                        <span class="material-symbols-outlined text-[18px]">room_service</span>
                      </div>
                      <div class="flex flex-col">
                        <span class="font-semibold {{ $layanan->status_aktif ? 'text-on-surface' : 'text-on-surface-variant line-through' }}">
                          {{ $layanan->nama_layanan }}
                        </span>
                        @if(!$layanan->status_aktif)
                          <span class="text-[11px] text-amber-600 font-medium">Disembunyikan dari katalog</span>
                        @endif
                      </div>
                    </div>
                  </td>
                  <td class="px-4 py-4 text-center">
                    @if($layanan->status_aktif)
                      <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-700 border border-emerald-200">
                        <span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span>
                        <span>Aktif</span>
                      </span>
                    @else
                      <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-gray-100 text-gray-600 border border-gray-300">
                        <span class="w-1.5 h-1.5 rounded-full bg-gray-400"></span>
                        <span>Nonaktif</span>
                      </span>
                    @endif
                  </td>
                  <td class="px-4 py-4 text-on-surface-variant">
                    {{ $layanan->created_at ? $layanan->created_at->format('d M Y, H:i') : '-' }}
                  </td>
                  <td class="px-4 py-4 text-right pr-6">
                    <div class="inline-flex items-center gap-1">
                      <!-- Tombol Toggle Status (Aktifkan / Nonaktifkan) -->
                      <form action="{{ route('admin.layanan.toggle-status', $layanan->id) }}" method="POST" class="inline"
                        onsubmit="return confirm('Apakah Anda yakin ingin {{ $layanan->status_aktif ? 'menonaktifkan' : 'mengaktifkan' }} layanan {{ $layanan->nama_layanan }}?');">
                        @csrf
                        @method('PATCH')
                        <button type="submit"
                          class="p-2 rounded-lg {{ $layanan->status_aktif ? 'text-amber-600 hover:bg-amber-50' : 'text-emerald-600 hover:bg-emerald-50' }} transition-colors cursor-pointer"
                          title="{{ $layanan->status_aktif ? 'Nonaktifkan Layanan' : 'Aktifkan Layanan' }}">
                          <span class="material-symbols-outlined text-[18px]">
                            {{ $layanan->status_aktif ? 'pause_circle' : 'play_circle' }}
                          </span>
                        </button>
                      </form>

                      <!-- Tombol Edit -->
                      <button type="button"
                        data-id="{{ $layanan->id }}"
                        data-nama="{{ $layanan->nama_layanan }}"
                        data-action="{{ route('admin.layanan.update', $layanan->id) }}"
                        class="editLayananBtn p-2 rounded-lg text-primary hover:bg-blue-50 transition-colors cursor-pointer"
                        title="Edit Layanan">
                        <span class="material-symbols-outlined text-[18px]">edit</span>
                      </button>

                      <!-- Tombol Hapus -->
                      <form action="{{ route('admin.layanan.destroy', $layanan->id) }}" method="POST" class="inline"
                        onsubmit="return confirm('Apakah Anda yakin ingin menghapus layanan {{ $layanan->nama_layanan }} secara permanen?');">
                        @csrf
                        @method('DELETE')
                        <button type="submit"
                          class="p-2 rounded-lg text-error hover:bg-red-50 transition-colors cursor-pointer"
                          title="Hapus Layanan">
                          <span class="material-symbols-outlined text-[18px]">delete</span>
                        </button>
                      </form>
                    </div>
                  </td>
                </tr>
              @empty
                <tr>
                  <td colspan="5" class="px-4 py-12 text-center text-on-surface-variant">
                    <div class="flex flex-col items-center justify-center gap-3">
                      <div class="w-12 h-12 rounded-full bg-surface-container flex items-center justify-center text-on-surface-variant">
                        <span class="material-symbols-outlined text-[28px]">search_off</span>
                      </div>
                      <div class="flex flex-col gap-0.5">
                        <span class="font-semibold text-on-surface">Tidak ada data layanan ditemukan</span>
                        <span class="text-xs text-on-surface-variant">
                          @if(request('search') || request('q') || request('status'))
                            Hasil pencarian untuk kriteria filter tidak ditemukan.
                          @else
                            Belum ada master layanan yang didaftarkan dalam sistem.
                          @endif
                        </span>
                      </div>
                      @if(request('search') || request('q') || request('status'))
                        <a href="{{ route('admin.layanan.index') }}"
                          class="mt-2 inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-semibold bg-surface-container-high text-on-surface hover:bg-surface-container transition-colors">
                          <span class="material-symbols-outlined text-[16px]">refresh</span>
                          <span>Reset Filter</span>
                        </a>
                      @endif
                    </div>
                  </td>
                </tr>
              @endforelse
            </tbody>
          </table>
        </div>

        <!-- Pagination Footer -->
        @if($layananList->hasPages())
          <div class="p-4 border-t border-outline-variant/30 bg-surface-container-low/20">
            {{ $layananList->links() }}
          </div>
        @endif
      </div>
    </div>
  </div>

  <!-- Modal Tambah Layanan (create.blade.php) -->
  @include('admin.layanan.create')

  <!-- Modal Edit Layanan (edit.blade.php) -->
  @include('admin.layanan.edit')

  <!-- Interactive JavaScript -->
  <script>
    document.addEventListener('DOMContentLoaded', () => {
      // Add Modal Elements
      const addModal = document.getElementById('addLayananModal');
      const addBtn = document.getElementById('addLayananBtn');
      const closeAddBtn = document.getElementById('closeAddModalBtn');
      const cancelAddBtn = document.getElementById('cancelAddModalBtn');
      const inputNamaLayanan = document.getElementById('nama_layanan');

      // Edit Modal Elements
      const editModal = document.getElementById('editLayananModal');
      const editForm = document.getElementById('editLayananForm');
      const editInputNama = document.getElementById('edit_nama_layanan');
      const closeEditBtn = document.getElementById('closeEditModalBtn');
      const cancelEditBtn = document.getElementById('cancelEditModalBtn');

      // Open and Close Add Modal
      const openAddModal = () => {
        if (!addModal) return;
        addModal.classList.remove('hidden');
        if (inputNamaLayanan) {
          inputNamaLayanan.value = '';
          setTimeout(() => inputNamaLayanan.focus(), 50);
        }
      };

      const closeAddModal = () => {
        if (!addModal) return;
        addModal.classList.add('hidden');
      };

      // Open and Close Edit Modal
      const openEditModal = (btn) => {
        if (!editModal || !editForm || !editInputNama) return;
        const action = btn.dataset.action || '';
        const nama = btn.dataset.nama || '';

        editForm.action = action;
        editInputNama.value = nama;

        editModal.classList.remove('hidden');
        setTimeout(() => editInputNama.focus(), 50);
      };

      const closeEditModal = () => {
        if (!editModal) return;
        editModal.classList.add('hidden');
      };

      // Listeners for Add Modal
      if (addBtn) addBtn.addEventListener('click', openAddModal);
      if (closeAddBtn) closeAddBtn.addEventListener('click', closeAddModal);
      if (cancelAddBtn) cancelAddBtn.addEventListener('click', closeAddModal);

      // Listeners for Edit Modal
      document.addEventListener('click', (e) => {
        const btn = e.target.closest('.editLayananBtn');
        if (btn) {
          openEditModal(btn);
        }
      });

      if (closeEditBtn) closeEditBtn.addEventListener('click', closeEditModal);
      if (cancelEditBtn) cancelEditBtn.addEventListener('click', closeEditModal);

      // Backdrop Click to close
      window.addEventListener('click', (e) => {
        if (e.target === addModal) closeAddModal();
        if (e.target === editModal) closeEditModal();
      });

      // Escape key to close
      window.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
          closeAddModal();
          closeEditModal();
        }
      });
    });
  </script>
@endsection
