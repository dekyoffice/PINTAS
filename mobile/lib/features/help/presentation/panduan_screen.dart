import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class PanduanScreen extends StatelessWidget {
  const PanduanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Panduan & Bantuan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF002778)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PINTAS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Prov. Kalimantan Barat',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Panduan Pegawai • v1.0.0',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    'Pegawai',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Alur Aplikasi — Flowchart resmi + langkah detail
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outlineVariant),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.account_tree_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Alur Aplikasi (Flowchart)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'WA Business API',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: GestureDetector(
                      onTap: () => showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          insetPadding: const EdgeInsets.all(16),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: InteractiveViewer(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                'assets/images/flowchart_kalbar.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                      child: Container(
                        height: 160,
                        width: double.infinity,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/flowchart_kalbar.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Text(
                    'Tap gambar untuk zoom. Alur: Pelanggan chat WA → Bot balas otomatis → Aduan dibuat (Menunggu) → Pegawai Ambil Alih (Diproses) → Chat → Selesai → Arsip & Statistik.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _flowStep(
                        '1',
                        'Pelanggan',
                        'Chat ke WA Business (dapat disesuaikan per dinas)',
                        AppColors.statusMenunggu,
                      ),
                      _flowStep(
                        '2',
                        'Sistem Bot',
                        'Balas otomatis & buat aduan (Menunggu)',
                        AppColors.statusMenunggu,
                      ),
                      _flowStep(
                        '3',
                        'Pegawai',
                        'Ambil Alih di Beranda/Aduan',
                        AppColors.primary,
                      ),
                      _flowStep(
                        '4',
                        'Pegawai',
                        'Chat & Transfer jika perlu (Diproses)',
                        AppColors.statusDiproses,
                      ),
                      _flowStep(
                        '5',
                        'Pegawai',
                        'Tandai Selesai → masuk Arsip',
                        AppColors.statusSelesai,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _section(
            context,
            icon: Icons.login_rounded,
            title: '1. Login & Akses',
            children: const [
              _Bullet(
                'Buka aplikasi → Splash biru berisi logo PINTAS + label "Memuat aplikasi..." (tanpa lambang)',
              ),
              _Bullet('Login: Email pegawai + Kata Sandi (ikon mata) → Masuk'),
              _Bullet('Gagal? Lihat pesan error merah, hubungi admin'),
              _Bullet(
                'Ubah sandi: Profil → Ubah Kata Sandi (Sandi Lama, Sandi Baru min 8 karakter, Konfirmasi)',
              ),
              _Bullet('Logout: Profil paling bawah → Keluar (merah)'),
            ],
          ),
          _section(
            context,
            icon: Icons.dashboard_rounded,
            title: '2. Navigasi (5 Menu)',
            children: const [
              _Bullet('Beranda: Dashboard Utama & Bidang'),
              _Bullet('Aduan: Daftar aduan WhatsApp (Belum Ditugaskan / Saya)'),
              _Bullet('Arsip: Aduan selesai'),
              _Bullet('Statistik: Grafik tren & performa'),
              _Bullet(
                'Profil: Info pegawai + Master Data (Super Admin) + Dukungan',
              ),
              _Bullet(
                'Floating nav: lingkaran aktif 44dp menonjol 8dp, notch halus',
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.home_rounded,
            title: '3. Dashboard Beranda',
            children: const [
              _Bullet(
                'Header biru (gradient): avatar + sapaan + nama + tim + lonceng Notifikasi (badge merah) + chip Online; pill logo dinas + nama & provinsi dinas di bawahnya',
              ),
              _Bullet(
                'Ringkasan 4 kartu: Menunggu / Aduan Saya / Diproses / Selesai Hari Ini',
              ),
              _Bullet(
                'Antrian Aduan (label Mendesak/Perlu Perhatian/Normal), Aduan Saya, Aduan Dialihkan, Ringkasan Bidang, Tren Permohonan (7 hari)',
              ),
              _Bullet('Tap kartu ringkasan → auto filter ke Aduan'),
              _Bullet('Pull-to-refresh untuk update'),
            ],
          ),
          _section(
            context,
            icon: Icons.layers_rounded,
            title: '4. Dashboard Bidang (Admin)',
            children: const [
              _Bullet('Pilih mode Utama / Bidang via SegmentedButton'),
              _Bullet(
                'Super Admin: pilih bidang via chip horizontal (biru solid saat terpilih)',
              ),
              _Bullet(
                'Header bidang: gradient vivid + lambang putih rounded + nama bidang putih w900 + pill "PINTAS · {tim}"',
              ),
              _Bullet(
                'Ringkasan 4 kartu, Antrian Aduan Bidang, Status Tim, Performa Tim/Pegawai, Tren Bidang, Kategori Bidang (pie)',
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.feedback_rounded,
            title: '5. Menu Aduan (Pegawai)',
            children: const [
              _Bullet(
                'AppBar putih: Aduan + TabBar biru (Belum Ditugaskan (n) / Saya (n))',
              ),
              _Bullet('Search: cari nomor aduan / nama pemohon'),
              _Bullet(
                'Filter: Status (Semua/Menunggu/Diproses) + Urutkan (Terbaru/Terlama)',
              ),
              _Bullet(
                'Kartu aduan: baris channel WhatsApp + nama + timeAgo + pill status + badge unread + chip Tim/Kategori + preview pesan + label + HP + tanggal',
              ),
              _Bullet(
                'Tap Belum Ditugaskan → Ambil Alih • Tap Saya → Chat Detail',
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.chat_bubble_rounded,
            title: '6. Detail & Chat Aduan',
            children: const [
              _Bullet(
                'AppBar biru gaya WhatsApp: avatar + nama + HP pemohon + tombol info (Detail Aduan) & refresh',
              ),
              _Bullet(
                'Kartu info: nomor + pill status + pemohon/OPD/kategori/tim/pegawai/tanggal; aksi: Ambil Alih Aduan (belum diambil) / Oper (transfer) / Tutup Aduan',
              ),
              _Bullet(
                'Chat: bubble masuk #F1F5F9 (WhatsApp pelanggan) & keluar #DBEAFE (pegawai)',
              ),
              _Bullet(
                'Kirim pesan + lampiran (gambar dari galeri via image_picker, file via file_picker)',
              ),
              _Bullet('Realtime: private-ticket.{id} → SnackBar + Notifikasi'),
              _Bullet(
                'Detail Aduan (ikon info): 3 tab — Detail (ID Aduan, Topic, Labels, Channel, First Response), Kontak, Riwayat',
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.archive_rounded,
            title: '7. Arsip & Statistik',
            children: const [
              _Bullet(
                'Arsip: hanya selesai, filter Lokasi + Rentang Tanggal, search nama/dinas',
              ),
              _Bullet(
                'Statistik: Tren Aduan (Periode Hari/Minggu/Bulan/Tahun) dengan pilihan Pie/Bar/Line, Per Kategori, Performa Tim & Pegawai (ranking)',
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.person_rounded,
            title: '8. Profil & Notifikasi',
            children: const [
              _Bullet('Header biru: avatar + nama/email + role chip (tanpa lambang)'),
              _Bullet('Info: NIP/Jabatan/Tim/Bidang (non-Super Admin)'),
              _Bullet(
                'Ubah Kata Sandi + Dukungan & Informasi: Panduan & Bantuan, Notifikasi, Tentang Aplikasi',
              ),
              _Bullet(
                'Super Admin punya menu Kelola Master Data: Pengguna, Tim, Bidang, Kategori, Pesan Otomatis, Log Aktivitas',
              ),
              _Bullet(
                'Notifikasi: bell di Dashboard → list 50 terbaru, swipe hapus, tandai dibaca',
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.quiz_rounded,
            title: '9. FAQ Lengkap',
            children: [
              _FaqItem(
                q: 'Bagaimana cara membuat aduan baru?',
                a: 'Pelanggan chat ke WA Business Diskominfo. Bot balas otomatis & sistem buat aduan (Menunggu). Pegawai tidak buat manual — cukup ambil di Aduan → Belum Ditugaskan.',
              ),
              _FaqItem(
                q: 'Berapa lama aduan diproses?',
                a: 'Normal 1–3 hari kerja, Perhatian 1 hari, Mendesak di jam kerja yang sama. Pantau di Dashboard → Antrian Aduan (label Mendesak/Perlu Perhatian).',
              ),
              _FaqItem(
                q: 'Bagaimana cek status aduan?',
                a: 'Buka Aduan → tab Saya untuk lihat aduan yang Anda tangani, atau Dashboard → Aduan Saya. Status: Menunggu/Diproses/Selesai.',
              ),
              _FaqItem(
                q: 'Apa arti status Menunggu, Diproses, Selesai?',
                a: 'Menunggu: menunggu petugas ambil. Diproses: sedang ditangani tim. Selesai: sudah tuntas & masuk Arsip.',
              ),
              _FaqItem(
                q: 'Tidak bisa login?',
                a: 'Pastikan email & sandi benar (min 8 karakter). Jika lupa, hubungi admin bidang atau Super Admin via Profil → Kelola Master Data → Pengguna.',
              ),
              _FaqItem(
                q: 'Bagaimana hubungi dinas terkait?',
                a: 'Via PINTAS ini atau datang ke kantor dinas terkait. Kontak ada di Tentang Aplikasi.',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lightbulb_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tips: Cek Dashboard tiap jam, segera Ambil Alih aduan Menunggu, update status tepat waktu.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _section(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: AppShadows.card,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: AppColors.textPrimary,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _flowStep(String num, String actor, String desc, Color color) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Center(
            child: Text(
              num,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 10,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                actor,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: color,
                  letterSpacing: 0.3,
                ),
              ),
              Text(
                desc,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.arrow_forward_rounded,
          size: 12,
          color: AppColors.textTertiary,
        ),
      ],
    ),
  );
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.q, required this.a});
  final String q;
  final String a;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  q,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Text(
              a,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
