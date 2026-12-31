import 'package:client/core/events/announcement_sync_bus.dart';
import 'package:client/features/announcements/models/announcement_model.dart';
import 'package:client/features/announcements/providers/announcements_provider.dart';
import 'package:client/features/announcements/services/announcement_service.dart';
import 'package:client/shared/models/paged_result.dart';
import 'package:client/shared/providers/auth_provider.dart';
import 'package:client/shared/providers/locale_provider.dart';
import 'package:client/shared/widgets/editorial_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeAnnouncementService implements AnnouncementApiService {
  @override
  Future<PagedResult<AnnouncementModel>> getAnnouncements({
    int page = 1,
    int pageSize = 20,
  }) async {
    return const PagedResult<AnnouncementModel>(
      items: [],
      page: 1,
      pageSize: 20,
      totalCount: 0,
      totalPages: 1,
      hasNextPage: false,
    );
  }
}

void main() {
  test('AnnouncementSyncBus pushes newly published winners live to AnnouncementsProvider', () async {
    final bus = AnnouncementSyncBus();
    final provider = AnnouncementsProvider(_FakeAnnouncementService(), bus);

    expect(provider.items, isEmpty);
    expect(provider.unreadCount, 0);

    final winner = AnnouncementModel(
      id: 99,
      contestId: 1,
      contestTitle: 'Summer Citrus & Herb Juice Showcase',
      entryType: 'Recipe',
      winnerEntryId: 41,
      winnerDisplayName: 'Linh Nguyen',
      isGuestWinner: true,
      winnerRoleLabel: 'Guest Participant',
      winningDishTitle: 'Charred Pineapple, Mint & Lemongrass Cooler',
      totalScore: 28,
      headline: 'Linh Nguyen Wins First Place',
      chefNotes: 'Remarkable smoky depth balanced with lemongrass.',
      resolvedLanguage: 'en',
      isFallback: false,
      publishedAt: DateTime.utc(2026, 12, 22),
    );

    bus.publish(winner);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(provider.items.length, 1);
    expect(provider.items.first.winnerDisplayName, 'Linh Nguyen');
    expect(provider.unreadCount, 1);
    expect(provider.justPublished?.id, 99);

    provider.dispose();
    bus.dispose();
  });

  test(
    'AuthProvider.syncProfileUpdate propagates edited user fields globally',
    () async {
      final auth = AuthProvider();
      await auth.switchToUser(
        const AuthUser(
          id: 2,
          fullName: 'Minh Anh Tran',
          email: 'member@jamesthew.com',
          role: 'Member',
          preferredLang: 'en',
          isActiveMember: true,
          label: 'Active Member',
        ),
      );

      auth.syncProfileUpdate(
        fullName: 'Minh Anh Chef',
        avatarUrl: '/uploads/avatars/new.jpg',
        preferredLang: 'vi',
      );

      expect(auth.currentUser?.fullName, 'Minh Anh Chef');
      expect(auth.currentUser?.avatarUrl, '/uploads/avatars/new.jpg');
      expect(auth.currentUser?.preferredLang, 'vi');
    },
  );

  test('LocaleProvider switches EN and VI strings cleanly', () async {
    final locale = LocaleProvider();
    expect(locale.lang, 'en');
    expect(locale.s.catalogTitle, 'Recipes Catalog');

    await locale.setLanguage('vi');
    expect(locale.lang, 'vi');
    expect(locale.s.catalogTitle, 'Danh Mục Công Thức');
  });

  testWidgets(
    'PaywallUnlockCard renders \$10/mo and \$100/yr membership plans',
    (tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<LocaleProvider>(
              create: (_) => LocaleProvider(),
            ),
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: PaywallUnlockCard(
                  title: 'Unlock Every Hotel Recipe',
                  subtitle: 'Protected on server.',
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('\$10 / mo'), findsOneWidget);
      expect(find.text('\$100 / yr'), findsOneWidget);
      expect(find.text('Unlock Every Hotel Recipe'), findsOneWidget);
    },
  );
}
