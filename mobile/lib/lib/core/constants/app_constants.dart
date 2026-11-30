class AppConstants {
  AppConstants._();

  static const String appName = 'PINTAS';

  /// Identitas instansi penyelenggara.
  /// Ganti nilai di bawah ini saat dipakai/dikembangkan untuk dinas lain.
  static const String instansiNama = 'Dinas Komunikasi dan Informatika';
  static const String instansiProvinsi = 'Provinsi Kalimantan Barat';
  static const String instansiNamaLengkap = 'Dinas Komunikasi dan Informatika Provinsi Kalimantan Barat';
  static const String instansiLogo = 'assets/images/lambang_kalbar.png';

  static const Map<String, String> ticketStatusLabels = {
    'menunggu': 'Menunggu',
    'belum_dikategorikan': 'Belum Dikategorikan',
    'diproses': 'Diproses',
    'selesai': 'Selesai',
  };
}
