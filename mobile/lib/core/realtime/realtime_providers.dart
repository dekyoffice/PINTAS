import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../features/ticket/providers/ticket_counts_provider.dart';
import 'realtime_service.dart';

final realtimeServiceProvider = Provider<RealtimeService>((ref) {
  final service = RealtimeService(
    tokenStorage: ref.watch(tokenStorageProvider),
  );
  ref.onDispose(() {
    service.disconnect();
  });
  return service;
});

final realtimeEventsProvider = StreamProvider<RealtimeEvent>((ref) {
  final service = ref.watch(realtimeServiceProvider);
  return service.events;
});

class RealtimeController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final service = ref.watch(realtimeServiceProvider);

    if (user == null) {
      await service.disconnect();
      return;
    }

    await service.connect();
    await service.subscribe('private-users.${user.id}');
    await service.subscribe('private-helpdesk');
    await ref.read(ticketCountsControllerProvider.notifier).refresh();

    ref.onDispose(() {
      service.disconnect();
    });
  }
}

final realtimeControllerProvider =
    AsyncNotifierProvider<RealtimeController, void>(RealtimeController.new);
