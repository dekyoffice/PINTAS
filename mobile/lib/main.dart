import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/realtime/realtime_providers.dart';
import 'core/realtime/realtime_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_providers.dart';
import 'features/notification/providers/notification_provider.dart';
import 'features/ticket/providers/ticket_counts_provider.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final container = ProviderContainer();

  container.listen<int>(sessionExpiredProvider, (prev, next) {
    if (next > (prev ?? 0)) {
      container.read(authControllerProvider.notifier).forceLogout();
    }
  });

  container.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (
    prev,
    next,
  ) {
    final event = next.valueOrNull;
    if (event == null) return;
    final messenger = messengerKey.currentState;
    if (messenger == null) return;
    if (event.isMessageCreated) {
      final senderId = (event.data['message'] is Map<String, dynamic>)
          ? (event.data['message'] as Map<String, dynamic>)['pegawai']
                    is Map<String, dynamic>
                ? ((event.data['message'] as Map<String, dynamic>)['pegawai']
                          as Map<String, dynamic>)['id']
                      as int?
                : null
          : null;
      final currentUser = container.read(authControllerProvider).valueOrNull;
      if (currentUser != null && senderId == currentUser.id) return;
      final nomor = event.data['nomor_tiket']?.toString() ?? 'aduan';
      container.read(notificationControllerProvider.notifier).refresh();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Pesan baru pada $nomor'),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (event.isNotificationCreated) {
      final n = event.data['notification'];
      final title = n is Map<String, dynamic>
          ? (n['title'] as String? ?? 'Notifikasi baru')
          : 'Notifikasi baru';
      container.read(notificationControllerProvider.notifier).refresh();
      container.read(ticketCountsControllerProvider.notifier).refresh();
      messenger.showSnackBar(
        SnackBar(
          content: Text(title),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (event.isTicketUpdated) {
      container.read(ticketCountsControllerProvider.notifier).refresh();
      final nomor = event.data['nomor_tiket']?.toString() ?? 'aduan';
      messenger.showSnackBar(
        SnackBar(
          content: Text('Status $nomor diperbarui'),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (event.isTicketCreated) {
      container.read(ticketCountsControllerProvider.notifier).refresh();
      final nomor = (event.data['ticket'] is Map<String, dynamic>)
          ? (event.data['ticket'] as Map<String, dynamic>)['nomor_tiket']
                ?.toString()
          : null;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Aduan baru masuk${nomor != null ? ': $nomor' : ''}'),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  });

  container.read(realtimeControllerProvider);

  final appRouter = AppRouter(container);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: HelpdeskApp(router: appRouter.router),
    ),
  );
}

class HelpdeskApp extends ConsumerWidget {
  const HelpdeskApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(realtimeControllerProvider);
    return MaterialApp.router(
      title: 'PINTAS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
      scaffoldMessengerKey: messengerKey,
    );
  }
}
