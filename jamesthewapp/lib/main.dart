import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'core/events/announcement_sync_bus.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/announcements/providers/announcements_provider.dart';
import 'features/announcements/services/announcement_service.dart';
import 'features/catalog/providers/catalog_provider.dart';
import 'features/catalog/services/catalog_service.dart';
import 'features/contest_admin/providers/contest_admin_provider.dart';
import 'features/contest_admin/services/contest_admin_service.dart';
import 'features/contests/providers/contest_user_provider.dart';
import 'features/contests/services/contest_user_service.dart';
import 'features/feedback/providers/feedback_provider.dart';
import 'features/feedback/services/feedback_service.dart';
import 'features/profile/providers/profile_provider.dart';
import 'features/profile/services/profile_service.dart';
import 'features/tips/providers/tips_provider.dart';
import 'features/tips/services/tip_service.dart';
import 'shared/providers/auth_provider.dart';
import 'shared/providers/locale_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupServiceLocator();

  await sl<LocaleProvider>().init();
  sl<AuthProvider>().init();

  runApp(JamesThewApp(router: createAppRouter()));
}

class JamesThewApp extends StatelessWidget {
  final GoRouter router;
  const JamesThewApp({super.key, required this.router});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: sl<LocaleProvider>()),
        ChangeNotifierProvider.value(value: sl<AuthProvider>()),
        ChangeNotifierProvider(
          create: (_) => CatalogProvider(sl<CatalogApiService>()),
        ),
        ChangeNotifierProvider(
          create: (_) => TipsProvider(sl<TipsApiService>()),
        ),
        ChangeNotifierProvider(
          create: (_) => AnnouncementsProvider(
            sl<AnnouncementApiService>(),
            sl<AnnouncementSyncBus>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ContestAdminProvider(
            sl<ContestAdminApiService>(),
            sl<AnnouncementSyncBus>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ContestUserProvider(sl<ContestUserApiService>()),
        ),
        ChangeNotifierProvider(
          create: (_) => AdminFeedbackProvider(sl<FeedbackApiService>()),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileProvider(
            sl<ProfileApiService>(),
            sl<AuthProvider>(),
            sl<LocaleProvider>(),
          ),
        ),
      ],
      child: MaterialApp.router(
        title: 'JamesThew.com Culinary Studio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    );
  }
}
