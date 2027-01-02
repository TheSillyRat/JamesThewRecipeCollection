import 'package:get_it/get_it.dart';

import '../../features/announcements/services/announcement_service.dart';
import '../../features/catalog/services/catalog_service.dart';
import '../../features/contest_admin/services/contest_admin_service.dart';
import '../../features/contests/services/contest_user_service.dart';
import '../../features/feedback/services/feedback_service.dart';
import '../../features/profile/services/profile_service.dart';
import '../../features/tips/services/tip_service.dart';
import '../../services/network/base_client.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/services/media_upload_service.dart';
import '../events/announcement_sync_bus.dart';
import '../../features/subscription/data/repositories/payment_repository.dart';

final sl = GetIt.instance;

void setupServiceLocator() {
  if (sl.isRegistered<BaseClient>()) return;

  final locale = LocaleProvider();
  final auth = AuthProvider();
  final client = BaseClient(
    languageProvider: () => locale.lang,
    devUserIdProvider: () => auth.currentUserId,
  );
  auth.attachClient(client);

  sl
    ..registerSingleton<LocaleProvider>(locale)
    ..registerSingleton<AuthProvider>(auth)
    ..registerSingleton<BaseClient>(client)
    ..registerSingleton<AnnouncementSyncBus>(AnnouncementSyncBus())
    ..registerLazySingleton(() => MediaUploadService(sl<BaseClient>()))
    ..registerLazySingleton(() => CatalogApiService(sl<BaseClient>()))
    ..registerLazySingleton(() => TipsApiService(sl<BaseClient>()))
    ..registerLazySingleton(() => ContestAdminApiService(sl<BaseClient>()))
    ..registerLazySingleton(() => ContestUserApiService(sl<BaseClient>()))
    ..registerLazySingleton(() => FeedbackApiService(sl<BaseClient>()))
    ..registerLazySingleton(() => AnnouncementApiService(sl<BaseClient>()))
    ..registerLazySingleton(() => ProfileApiService(sl<BaseClient>()))
    ..registerLazySingleton<IPaymentRepository>(
      () => PaymentRepository(sl<BaseClient>()),
    );
}
