import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/admin/presentation/admin_home_screen.dart';
import '../../features/admin/presentation/activity_log_screen.dart';
import '../../features/admin/presentation/bidang_detail_screen.dart';
import '../../features/admin/presentation/bidang_screen.dart';
import '../../features/admin/presentation/categories_screen.dart';
import '../../features/admin/presentation/chatbot_messages_screen.dart';
import '../../features/admin/presentation/tim_detail_screen.dart';
import '../../features/admin/presentation/tims_screen.dart';
import '../../features/admin/presentation/user_form_screen.dart';
import '../../features/admin/presentation/users_screen.dart';
import '../../features/dashboard/presentation/home_shell.dart';
import '../../features/about/presentation/about_screen.dart';
import '../../features/help/presentation/help_screen.dart';
import '../../features/help/presentation/panduan_screen.dart';
import '../../features/notification/presentation/notification_screen.dart';
import '../../features/profile/presentation/change_password_screen.dart';
import '../../features/ticket/presentation/ticket_detail_screen.dart';
import 'route_paths.dart';

class RouterRefreshNotifier extends ChangeNotifier {
  RouterRefreshNotifier(this._container) {
    _container.listen(authControllerProvider, (prev, next) {
      final idChanged = prev?.valueOrNull?.id != next.valueOrNull?.id;
      final loadingChanged = prev?.isLoading != next.isLoading;
      if (idChanged || loadingChanged) {
        notifyListeners();
      }
    });
  }

  final ProviderContainer _container;
}

class AppRouter {
  AppRouter(this._container) {
    _refreshNotifier = RouterRefreshNotifier(_container);
    _router = _buildRouter(_container, _refreshNotifier);
  }

  final ProviderContainer _container;
  late final RouterRefreshNotifier _refreshNotifier;
  late final GoRouter _router;

  GoRouter get router => _router;

  static GoRouter _buildRouter(
    ProviderContainer container,
    Listenable refreshListenable,
  ) {
    return GoRouter(
      initialLocation: RoutePaths.splash,
      refreshListenable: refreshListenable,
      redirect: (context, state) {
        final auth = container.read(authControllerProvider);
        final user = auth.valueOrNull;
        final location = state.matchedLocation;

        if (auth.isLoading) {
          return location == RoutePaths.splash ? null : RoutePaths.splash;
        }
        if (user == null) {
          return location == RoutePaths.login ? null : RoutePaths.login;
        }
        if (location == RoutePaths.splash || location == RoutePaths.login) {
          return RoutePaths.home;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: RoutePaths.splash,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: RoutePaths.login,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: RoutePaths.home,
          builder: (context, state) => const HomeShell(),
        ),
        GoRoute(
          path: '/tickets/:id',
          builder: (context, state) => TicketDetailScreen(
            ticketId: int.parse(state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: RoutePaths.changePassword,
          builder: (context, state) => const ChangePasswordScreen(),
        ),
        GoRoute(
          path: RoutePaths.admin,
          builder: (context, state) => const AdminHomeScreen(),
        ),
        GoRoute(
          path: RoutePaths.adminUsers,
          builder: (context, state) => const UsersScreen(),
        ),
        GoRoute(
          path: '/admin/users/form',
          builder: (context, state) => const UserFormScreen(),
        ),
        GoRoute(
          path: '/admin/users/form/:id',
          builder: (context, state) =>
              UserFormScreen(userId: int.parse(state.pathParameters['id']!)),
        ),
        GoRoute(
          path: RoutePaths.adminTims,
          builder: (context, state) => const TimsScreen(),
        ),
        GoRoute(
          path: '/admin/tims/detail/:id',
          builder: (context, state) => TimDetailScreen(
            timId: int.parse(state.pathParameters['id']!),
            timName: state.extra as String? ?? 'Tim',
          ),
        ),
        GoRoute(
          path: RoutePaths.adminBidang,
          builder: (context, state) => const BidangScreen(),
        ),
        GoRoute(
          path: '/admin/bidang/detail/:id',
          builder: (context, state) => BidangDetailScreen(
            bidangId: int.parse(state.pathParameters['id']!),
            bidangName: state.extra as String? ?? 'Bidang',
          ),
        ),
        GoRoute(
          path: RoutePaths.adminCategories,
          builder: (context, state) => const CategoriesScreen(),
        ),
        GoRoute(
          path: RoutePaths.adminActivityLogs,
          builder: (context, state) => const ActivityLogScreen(),
        ),
        GoRoute(
          path: RoutePaths.adminChatbotMessages,
          builder: (context, state) => const ChatbotMessagesScreen(),
        ),
        GoRoute(
          path: RoutePaths.notifications,
          builder: (context, state) => const NotificationScreen(),
        ),
        GoRoute(
          path: RoutePaths.help,
          builder: (context, state) => const HelpScreen(),
        ),
        GoRoute(
          path: RoutePaths.panduan,
          builder: (context, state) => const PanduanScreen(),
        ),
        GoRoute(
          path: RoutePaths.about,
          builder: (context, state) => const AboutScreen(),
        ),
      ],
    );
  }
}
