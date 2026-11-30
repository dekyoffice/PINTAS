import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.ticketId,
    required this.isRead,
    required this.createdAt,
  });

  final int id;
  final String type;
  final String title;
  final String? body;
  final int? ticketId;
  final bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'ticket_created',
      title: json['title'] as String? ?? 'Notifikasi',
      body: json['body'] as String?,
      ticketId: (json['ticket_id'] as num?)?.toInt(),
      isRead: json['is_read'] == true,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  AppNotification asRead() => AppNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    ticketId: ticketId,
    isRead: true,
    createdAt: createdAt,
  );
}

/// Notifikasi in-app dari server (`/api/notifications`).
/// Satu sumber data untuk halaman notifikasi dan badge lonceng.
class NotificationController extends Notifier<List<AppNotification>> {
  bool isLoading = false;

  @override
  List<AppNotification> build() {
    Future.microtask(refresh);
    return const [];
  }

  Future<void> refresh() async {
    try {
      isLoading = true;
      final api = ref.read(apiClientProvider);
      final json = await api.get(
        '/notifications',
        queryParameters: {'per_page': 50},
      );
      final data = json['data'];
      final raw = data is Map && data['data'] is List
          ? data['data'] as List
          : data is List
          ? data
          : const [];
      state = raw
          .whereType<Map>()
          .map((e) => AppNotification.fromJson(e.cast<String, dynamic>()))
          .where((n) => n.type != 'message_created')
          .toList();
    } catch (_) {
      // gagal ambil data: biarkan yang lama tetap tampil
    } finally {
      isLoading = false;
    }
  }

  Future<void> markRead(int id) async {
    state = [for (final n in state) n.id == id ? n.asRead() : n];
    try {
      await ref.read(apiClientProvider).post('/notifications/$id/read');
    } catch (_) {
      await refresh();
    }
  }

  Future<void> markAllRead() async {
    state = [for (final n in state) n.asRead()];
    try {
      await ref.read(apiClientProvider).post('/notifications/read-all');
    } catch (_) {
      await refresh();
    }
  }

  Future<void> remove(int id) async {
    state = state.where((n) => n.id != id).toList();
    try {
      await ref.read(apiClientProvider).delete('/notifications/$id');
    } catch (_) {
      await refresh();
    }
  }

  Future<void> clearAll() async {
    state = const [];
    try {
      await ref.read(apiClientProvider).delete('/notifications');
    } catch (_) {
      await refresh();
    }
  }
}

final notificationControllerProvider =
    NotifierProvider<NotificationController, List<AppNotification>>(
      NotificationController.new,
    );

final unreadNotificationCountProvider = Provider<int>((ref) {
  return ref
      .watch(notificationControllerProvider)
      .where((n) => !n.isRead)
      .length;
});
