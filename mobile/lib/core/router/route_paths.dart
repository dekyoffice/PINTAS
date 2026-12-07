class RoutePaths {
  RoutePaths._();

  static const splash = '/splash';
  static const login = '/login';
  static const home = '/home';
  static const dashboard = '/home/dashboard';
  static const tickets = '/home/tickets';
  static const archive = '/home/archive';
  static const statistics = '/home/statistics';
  static const profile = '/home/profile';

  static String ticketDetail(int id) => '/tickets/$id';
  static const changePassword = '/change-password';
  static const admin = '/admin';
  static const adminUsers = '/admin/users';
  static const adminBidang = '/admin/bidang';
  static const adminCategories = '/admin/categories';
  static String bidangDetail(int id) => '/admin/bidang/detail/$id';
  static String userForm({int? id}) =>
      id == null ? '/admin/users/form' : '/admin/users/form/$id';
  static String bidangForm({int? id}) =>
      id == null ? '/admin/bidang/form' : '/admin/bidang/form/$id';
  static String categoryForm({int? id}) =>
      id == null ? '/admin/categories/form' : '/admin/categories/form/$id';

  static const notifications = '/notifications';
  static const help = '/help';
  static const panduan = '/panduan';
  static const about = '/about';
}
