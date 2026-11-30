import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/admin_providers.dart';

class UserFormScreen extends ConsumerStatefulWidget {
  const UserFormScreen({super.key, this.userId});

  final int? userId;

  @override
  ConsumerState<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends ConsumerState<UserFormScreen> {
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _nipController = TextEditingController();
  final _jabatanController = TextEditingController();
  final _passwordController = TextEditingController();
  String _role = 'anggota_tim';
  int? _timId;
  bool _statusAktif = true;
  bool _saving = false;

  bool get _isEdit => widget.userId != null;

  bool get _isSuperAdmin => _role == 'super_admin';

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final users = ref.read(usersControllerProvider).valueOrNull ?? [];
      final user = users.where((u) => u.id == widget.userId).firstOrNull;
      if (user != null) {
        _namaController.text = user.nama;
        _emailController.text = user.email;
        _nipController.text = user.nip ?? '';
        _jabatanController.text = user.jabatan ?? '';
        _role = user.role;
        _timId = user.timId;
        _statusAktif = user.statusAktif;
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _nipController.dispose();
    _jabatanController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final nama = _namaController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (nama.isEmpty || email.isEmpty) {
      _toast('Nama dan email wajib diisi.');
      return;
    }
    if (!_isEdit && password.isEmpty) {
      _toast('Kata sandi wajib diisi untuk pengguna baru.');
      return;
    }
    if (_isEdit && password.isNotEmpty && password.length < 8) {
      _toast('Kata sandi minimal 8 karakter.');
      return;
    }

    setState(() => _saving = true);
    try {
      final controller = ref.read(usersControllerProvider.notifier);
      if (_isEdit) {
        await controller.editUser(widget.userId!, {
          'nama': nama,
          'email': email,
          'role': _role,
          'password': password.isEmpty ? null : password,
          'timId': _isSuperAdmin ? null : _timId,
          'nip': _isSuperAdmin || _nipController.text.trim().isEmpty
              ? null
              : _nipController.text.trim(),
          'jabatan': _isSuperAdmin || _jabatanController.text.trim().isEmpty
              ? null
              : _jabatanController.text.trim(),
          'statusAktif': _statusAktif,
        });
      } else {
        await controller.addUser({
          'nama': nama,
          'email': email,
          'password': password,
          'role': _role,
          'timId': _isSuperAdmin ? null : _timId,
          'nip': _isSuperAdmin || _nipController.text.trim().isEmpty
              ? null
              : _nipController.text.trim(),
          'jabatan': _isSuperAdmin || _jabatanController.text.trim().isEmpty
              ? null
              : _jabatanController.text.trim(),
          'statusAktif': _statusAktif,
        });
      }
      if (mounted) context.pop();
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final references = ref.watch(referenceListsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Pengguna' : 'Tambah Pengguna'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _namaController,
            enabled: !_saving,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _emailController,
            enabled: !_saving,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _passwordController,
            enabled: !_saving,
            obscureText: true,
            decoration: InputDecoration(
              labelText: _isEdit
                  ? 'Kata Sandi (kosongkan bila tidak diubah)'
                  : 'Kata Sandi',
              prefixIcon: const Icon(Icons.lock_outline),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          if (!_isSuperAdmin) ...[
            TextField(
              controller: _nipController,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'NIP (opsional)',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _jabatanController,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Jabatan (opsional)',
                prefixIcon: Icon(Icons.work_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
          ],
          DropdownButtonFormField<String>(
            initialValue: _role,
            decoration: const InputDecoration(
              labelText: 'Peran',
              prefixIcon: Icon(Icons.admin_panel_settings_outlined),
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'anggota_tim',
                child: Text('Anggota Tim'),
              ),
              DropdownMenuItem(
                value: 'super_admin',
                child: Text('Super Admin'),
              ),
            ],
            onChanged: _saving
                ? null
                : (v) => setState(() => _role = v ?? _role),
          ),
          const SizedBox(height: 14),
          if (!_isSuperAdmin)
            references.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Gagal memuat tim: $e'),
              data: (refs) {
                final currentUser = _isEdit
                    ? (ref.read(usersControllerProvider).valueOrNull ?? [])
                          .where((u) => u.id == widget.userId)
                          .firstOrNull
                    : null;
                final timId = currentUser?.timId;
                final timItems = <DropdownMenuItem<int?>>[
                  const DropdownMenuItem(value: null, child: Text('Tidak ada')),
                  ...refs.tims.map(
                    (t) =>
                        DropdownMenuItem(value: t.id, child: Text(t.namaTim)),
                  ),
                  if (timId != null && !refs.tims.any((t) => t.id == timId))
                    DropdownMenuItem(
                      value: timId,
                      child: Text(currentUser?.timNama ?? 'Tim #$timId'),
                    ),
                ];
                return DropdownButtonFormField<int?>(
                  initialValue: timItems.any((i) => i.value == _timId)
                      ? _timId
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Tim (opsional)',
                    prefixIcon: Icon(Icons.groups_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: timItems,
                  onChanged: _saving ? null : (v) => setState(() => _timId = v),
                );
              },
            ),
          const SizedBox(height: 14),
          SwitchListTile(
            value: _statusAktif,
            onChanged: _saving ? null : (v) => setState(() => _statusAktif = v),
            title: const Text('Status Aktif'),
            subtitle: const Text('Nonaktifkan untuk memblokir login'),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined),
            label: const Text('Simpan'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              backgroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
