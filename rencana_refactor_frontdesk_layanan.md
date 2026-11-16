# 📋 Rencana Implementasi: Refaktor Penyelarasan Entitas Layanan pada Modul Front Desk

Dokumen ini memuat rencana kerja teknis untuk membersihkan dan menyelaraskan seluruh sisa penamaan lama (_legacy nomenclature_) seperti `kategoriID`, `id_kategori_api`, `kategoriModal`, dan `ubahKategori` pada modul **Front Desk** agar sepenuhnya menggunakan entitas **`layanan`**.

---

## 🎯 1. Latar Belakang & Tujuan

Setelah selesainya migrasi basis data dan implementasi modul Manajemen Layanan pada tahap sebelumnya, beberapa bagian pada tampilan Blade, fungsi JavaScript, penamaan rute, serta logika controller di Front Desk masih mempertahankan penamaan lama.

Tujuan dari refaktor ini adalah:

1. **Konsistensi Kode (_Code Consistency_):** Menghilangkan kebingungan antara istilah _kategori_ dan _layanan_ di seluruh modul Front Desk.
2. **Pembersihan Kode Usang (_Deprecation Clean-up_):** Menghapus ketergantungan pada model _proxy_ `KategoriLayanan` dan fallback `$ticket->kategori`.
3. **Perbaikan UX Filter:** Memperbaiki bug kecil pada tautan pembersih pencarian (_search reset_) di mana query parameter filter layanan hilang saat tombol pencarian di-reset.
4. **Penjaminan Mutu:** Memastikan seluruh pengujian otomatis (_test suite_) tetap lulus 100% hijau.

---

## 🔍 2. Identifikasi & Ruang Lingkup Perubahan

### A. Tampilan Antrean Utama (`resources/views/frontdesk/index.blade.php`)

1. **URL Reset Pencarian (Baris 98):**
    - _Sebelum:_ `route('frontdesk.index', ['kategori' => $kategoriId])`
    - _Sesudah:_ `route('frontdesk.index', ['layanan' => $layananId])`
2. **Fallback Relasi Tiket (Baris 161):**
    - _Sebelum:_ `{{ $ticket->layanan->nama_layanan ?? ($ticket->kategori->nama_layanan ?? 'Umum') }}`
    - _Sesudah:_ `{{ $ticket->layanan->nama_layanan ?? 'Umum' }}`
3. **Pemicu Modal Ubah Layanan (Baris 211):**
    - _Sebelum:_ `onclick="openKategoriModal({{ $ticket->id }}, '{{ $ticket->id_layanan ?? $ticket->id_kategori_api }}')"`
    - _Sesudah:_ `onclick="openLayananModal({{ $ticket->id }}, '{{ $ticket->id_layanan }}')"`
4. **Elemen Modal Ubah Layanan (Baris 305–351):**
    - ID Modal: `id="kategoriModal"` & `id="kategoriModalBox"` $\rightarrow$ `id="layananModal"` & `id="layananModalBox"`
    - ID Form: `id="kategoriForm"` $\rightarrow$ `id="layananForm"`
    - Label & Dropdown: `for="id_kategori_api"` & `id="id_kategori_api"` $\rightarrow$ `for="id_layanan"` & `id="id_layanan"`
5. **Fungsi JavaScript (Baris 378–399):**
    - Ganti nama fungsi `openKategoriModal` $\rightarrow$ `openLayananModal`
    - Ganti nama parameter `currentKategoriId` $\rightarrow$ `currentLayananId`
    - Ganti nama fungsi `closeKategoriModal` $\rightarrow$ `closeLayananModal`
    - Sesuaikan seluruh selector `document.getElementById(...)` dan _event listener_ backdrop.

---

### B. Controller Front Desk (`app/Http/Controllers/Frontdesk/FrontdeskController.php`)

1. **Pembersihan Import (Baris 9):**
    - Hapus `use App\Models\KategoriLayanan;`.
2. **Method `ubahKategori` $\rightarrow$ `ubahLayanan` (Baris 131–156):**
    - Ganti nama method menjadi `ubahLayanan`.
    - Validasi ketat:
        ```php
        $request->validate([
            'id_layanan' => 'required|exists:layanan,id',
        ], [
            'id_layanan.required' => 'Layanan wajib dipilih.',
            'id_layanan.exists' => 'Layanan yang dipilih tidak valid.',
        ]);
        ```
    - Perbarui pesan _flash session_: `"Layanan tiket #{$ticket->id} berhasil diperbarui."`.
3. **Method `ruangKerja` (Baris 161–203):**
    - Parameter query: `$layananId = $request->input('layanan');` (sebelumnya `$kategoriId = $request->input('kategori');`).
    - Query filter: `$query->where('id_layanan', $layananId);`.
    - Variabel daftar layanan: `$layanan = Layanan::getLayananAktif();` (menggantikan `$categories`).
    - Passing data ke view: `compact(..., 'layanan', 'layananId')`.
4. **Method `chat` (Baris 330–339):**
    - Eager loading relasi: Ubah `'kategori'` menjadi `'layanan'`.

---

### C. Tampilan Ruang Kerja Front Desk (`resources/views/frontdesk/ruang-kerja.blade.php`)

1. **Filter Layanan (Baris 87–99):**
    - Ubah `name="kategori"` menjadi `name="layanan"`.
    - Ubah label opsi default: `<option value="">Semua Layanan</option>`.
    - Ubah perulangan `$categories` menjadi `$layanan`.
    - Tombol reset pencarian diselaraskan ke `['layanan' => $layananId]`.
2. **Label Layanan pada Tabel (Baris 157):**
    - Hapus fallback `$ticket->kategori`.

---

### D. Rute Web (`routes/web.php`)

1. **Pembaruan Endpoint:**
    - Perbarui baris rute:
        ```php
        Route::post('/tickets/{ticket}/ubah-layanan', [\App\Http\Controllers\Frontdesk\FrontdeskController::class, 'ubahLayanan'])->name('tickets.ubah-layanan');
        ```
    - _(Opsional)_ Pertahankan alias sementara jika ada komponen eksternal yang memanggilnya:
        ```php
        Route::post('/tickets/{ticket}/ubah-kategori', [\App\Http\Controllers\Frontdesk\FrontdeskController::class, 'ubahLayanan'])->name('tickets.ubah-kategori');
        ```

---

### E. Test Suite (`tests/Feature/FrontdeskTest.php`)

1. **Penyesuaian Test Method `test_frontdesk_can_change_ticket_category`:**
    - Ganti nama test menjadi `test_frontdesk_can_change_ticket_layanan`.
    - Gunakan route `frontdesk.tickets.ubah-layanan`.
    - Gunakan payload `['id_layanan' => $newLayanan->id]`.

---

## 🛠️ 3. Tahapan Eksekusi Step-by-Step

```
[Tahap 1] Rute & Controller Backend
    ├── Update routes/web.php
    └── Refaktor method FrontdeskController.php (ubahLayanan, ruangKerja, chat)
          ↓
[Tahap 2] Antrean Utama Front Desk
    └── Penyelarasan resources/views/frontdesk/index.blade.php (HTML + JS)
          ↓
[Tahap 3] Ruang Kerja Front Desk
    └── Penyelarasan resources/views/frontdesk/ruang-kerja.blade.php (Filter + Tabel)
          ↓
[Tahap 4] Penjaminan Mutu & Verifikasi
    ├── Penyesuaian tests/Feature/FrontdeskTest.php
    └── Eksekusi php artisan test --compact (Pastikan 87+ test PASS)
```

---

## ✅ 4. Kriteria Keberhasilan (_Definition of Done_)

1. **Nomenklatur Bersih:** Tidak ada lagi kemunculan `kategoriID`, `id_kategori_api`, `kategoriModal`, atau `categories` di dalam modul Front Desk.
2. **Fitur Berjalan Normal:**
    - Antrean tiket dapat difilter berdasarkan layanan dan pencarian kata kunci.
    - Modal ubah layanan dapat dibuka, memilih layanan baru, dan tersimpan sukses ke database.
    - Filter pada halaman _Ruang Kerja_ Front Desk berfungsi normal.
    - Halaman obrolan tiket (_Chat_) memuat nama layanan dengan benar.
3. **Tes 100% Lulus:** Menjalankan `php artisan test` dengan hasil 87 tes lulus tanpa kendala (_zero failure_).
