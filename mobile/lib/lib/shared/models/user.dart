class User {
  const User({
    required this.id,
    required this.nama,
    required this.email,
    this.nip,
    this.jabatan,
    required this.role,
    this.tim,
    this.bidang,
    this.timId,
    this.bidangId,
  });

  final int id;
  final String nama;
  final String email;
  final String? nip;
  final String? jabatan;
  final String role;
  final String? tim;
  final String? bidang;
  final int? timId;
  final int? bidangId;

  bool get isSuperAdmin => role == 'super_admin';
  bool get isAdmin => role == 'admin';
  bool get isPegawai => role == 'pegawai' || role == 'anggota_tim';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int? ?? 0,
      nama: json['nama']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      nip: json['nip']?.toString(),
      jabatan: json['jabatan']?.toString(),
      role: json['role']?.toString() ?? 'pegawai',
      tim: json['tim']?.toString(),
      bidang: json['bidang']?.toString(),
      timId: json['tim_id'] as int?,
      bidangId: json['bidang_id'] as int?,
    );
  }
}
