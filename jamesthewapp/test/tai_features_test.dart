import 'package:client/features/contests/models/contest_user_models.dart';
import 'package:client/features/contests/providers/contest_user_provider.dart';
import 'package:client/features/contests/screens/contest_entry_form_screen.dart';
import 'package:client/features/contests/services/contest_user_service.dart';
import 'package:client/features/feedback/models/feedback_models.dart';
import 'package:client/features/feedback/providers/feedback_provider.dart';
import 'package:client/features/feedback/screens/admin_feedback_screen.dart';
import 'package:client/features/feedback/services/feedback_service.dart';
import 'package:client/shared/models/paged_result.dart';
import 'package:client/shared/providers/auth_provider.dart';
import 'package:client/shared/providers/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeContestUserService implements ContestUserApiService {
  @override
  Future<List<PublicContestModel>> getContests({String status = 'all'}) async => [];

  @override
  Future<List<ContestEntryPublicModel>> getMyEntries() async => [];

  @override
  Future<ContestEntryPublicModel> submitEntry(int contestId, SubmitContestEntryPayload payload) =>
      Future.error(UnimplementedError());
}

class _FakeFeedbackService implements FeedbackApiService {
  @override
  Future<(FeedbackSummaryModel, PagedResult<FeedbackItemModel>)> getRecipeFeedback(
    int recipeId, {
    int page = 1,
    int pageSize = 10,
  }) =>
      Future.error(UnimplementedError());

  @override
  Future<FeedbackItemModel> createFeedback(CreateFeedbackPayload payload) =>
      Future.error(UnimplementedError());

  @override
  Future<PagedResult<FeedbackItemModel>> getAdminFeedback({
    String targetType = 'all',
    int? recipeId,
    int? rating,
    String replyStatus = 'all',
    String? query,
    int page = 1,
    int pageSize = 20,
  }) async =>
      PagedResult<FeedbackItemModel>(
        items: [
          FeedbackItemModel(
            id: 1,
            targetType: 'Recipe',
            recipeId: 10,
            recipeTitle: 'Saffron Risotto',
            authorName: 'Lan Guest',
            authorEmail: 'lan@guest.local',
            isGuest: true,
            rating: 5,
            comment: 'Creamy texture and aromatic saffron.',
            createdAt: DateTime.utc(2026, 12, 20),
          ),
        ],
        page: 1,
        pageSize: 20,
        totalCount: 1,
        totalPages: 1,
        hasNextPage: false,
      );

  @override
  Future<FeedbackSummaryModel> getAdminSummary({String targetType = 'all', int? recipeId}) async =>
      const FeedbackSummaryModel(
        totalCount: 4,
        recipeFeedbackCount: 3,
        siteFeedbackCount: 1,
        unrepliedCount: 2,
        averageRating: 4.5,
        ratingBreakdown: {5: 2, 4: 2, 3: 0, 2: 0, 1: 0},
      );

  @override
  Future<FeedbackItemModel> replyFeedback(int id, String chefReply) => Future.error(UnimplementedError());

  @override
  Future<void> deleteFeedback(int id) async {}
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

  PublicContestModel makeContest(String entryType) => PublicContestModel(
        id: 1,
        entryType: entryType,
        status: 'Open',
        submissionStartAt: DateTime.utc(2026, 12, 1),
        submissionEndAt: DateTime.utc(2027, 1, 15),
        title: entryType == 'Recipe' ? 'Winter Pasta Contest' : 'Best Knife Tip Contest',
        description: 'Open culinary challenge.',
        entryCount: 3,
        canSubmit: true,
        hasUserSubmitted: false,
      );

  testWidgets('ContestEntryFormScreen shows Recipe dynamic fields & Guest fields when Guest', (tester) async {
    final auth = AuthProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LocaleProvider>(create: (_) => LocaleProvider()),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<ContestUserProvider>(
            create: (_) => ContestUserProvider(_FakeContestUserService()),
          ),
        ],
        child: MaterialApp(home: ContestEntryFormScreen(contest: makeContest('Recipe'))),
      ),
    );

    expect(find.text('RECIPE CONTEST'), findsOneWidget);
    expect(find.text('Guest Participant Details'), findsOneWidget);
    expect(find.text('Ingredients'), findsOneWidget);
    expect(find.text('Cooking Steps'), findsOneWidget);
    expect(find.text('Cooking Tip Content *'), findsNothing);
  });

  testWidgets('ContestEntryFormScreen shows Tip field & hides Guest fields when Member signed in', (tester) async {
    final auth = AuthProvider();
    await auth.switchToUser(
      const AuthUser(
        id: 2,
        fullName: 'Minh Anh',
        email: 'member@jamesthew.com',
        role: 'Member',
        preferredLang: 'en',
        isActiveMember: true,
        label: 'Active Member',
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LocaleProvider>(create: (_) => LocaleProvider()),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<ContestUserProvider>(
            create: (_) => ContestUserProvider(_FakeContestUserService()),
          ),
        ],
        child: MaterialApp(home: ContestEntryFormScreen(contest: makeContest('Tip'))),
      ),
    );

    expect(find.text('COOKING TIP CONTEST'), findsOneWidget);
    expect(find.text('Guest Participant Details'), findsNothing);
    expect(find.textContaining('Submitting as Member: Minh Anh'), findsOneWidget);
    expect(find.text('Cooking Tip Content *'), findsOneWidget);
    expect(find.text('Ingredients'), findsNothing);
  });

  testWidgets('AdminFeedbackScreen shows KPI aggregation and filters for Admin', (tester) async {
    final auth = AuthProvider();
    await auth.switchToUser(
      const AuthUser(
        id: 1,
        fullName: 'Chef James',
        email: 'james@jamesthew.com',
        role: 'Admin',
        preferredLang: 'en',
        isActiveMember: true,
        label: 'Admin',
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LocaleProvider>(create: (_) => LocaleProvider()),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AdminFeedbackProvider>(
            create: (_) => AdminFeedbackProvider(_FakeFeedbackService()),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: AdminFeedbackScreen())),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Feedback Dashboard'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('Saffron Risotto'), findsOneWidget);
    expect(find.text('Creamy texture and aromatic saffron.'), findsOneWidget);
  });
}
