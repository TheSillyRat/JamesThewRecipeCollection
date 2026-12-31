import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/announcements/screens/announcements_screen.dart';
import '../../features/catalog/screens/recipes_catalog_screen.dart';
import '../../features/contest_admin/screens/contest_admin_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/tips/providers/tips_provider.dart';
import '../../features/tips/screens/tips_screen.dart';
import '../../features/subscription/screens/become_member_screen.dart';
import '../../features/subscription/screens/my_subscription_screen.dart';
import '../../shared/layouts/user_shell.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/catalog',
    routes: [
      GoRoute(
        path: '/membership/checkout',
        builder: (_, _) => const BecomeMemberScreen(),
      ),
      GoRoute(
        path: '/membership/manage',
        builder: (_, _) => const MySubscriptionScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => UserShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/catalog',
                builder: (_, _) => const RecipesCatalogScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/tips', builder: (_, _) => const TipsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/announcements',
                builder: (_, _) => const AnnouncementsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/contest-admin',
                builder: (_, _) => const ContestAdminScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, _) => ProfileScreen(
                  onOpenMyTips: () {
                    context.read<TipsProvider>().setScope('mine');
                    context.go('/tips');
                  },
                  onOpenContestAdmin: () => context.go('/contest-admin'),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
