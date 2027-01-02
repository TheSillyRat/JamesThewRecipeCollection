import 'dart:async';

import 'package:client/features/catalog/models/catalog_models.dart';
import 'package:client/features/catalog/providers/catalog_provider.dart';
import 'package:client/features/catalog/screens/recipes_catalog_screen.dart';
import 'package:client/features/catalog/services/catalog_service.dart';
import 'package:client/features/tips/models/tip_model.dart';
import 'package:client/features/tips/providers/tips_provider.dart';
import 'package:client/features/tips/screens/tips_screen.dart';
import 'package:client/features/tips/services/tip_service.dart';
import 'package:client/shared/models/paged_result.dart';
import 'package:client/shared/providers/auth_provider.dart';
import 'package:client/shared/providers/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _RecipeCall {
  final int page;
  final int pageSize;
  final String? category;
  final String? access;
  final String? query;

  _RecipeCall(this.page, this.pageSize, this.category, this.access, this.query);
}

class _FakeCatalogService implements CatalogApiService {
  final List<_RecipeCall> calls = [];
  Future<PagedResult<RecipeCatalogItem>> Function(_RecipeCall call)? onGetRecipes;
  Future<List<CategoryModel>> Function()? onGetCategories;

  @override
  Future<List<CategoryModel>> getCategories() =>
      onGetCategories?.call() ?? Future.value(const []);

  @override
  Future<PagedResult<RecipeCatalogItem>> getRecipesCatalog({
    int page = 1,
    int pageSize = 6,
    String? categorySlug,
    String? accessFilter,
    String? searchQuery,
  }) {
    final call = _RecipeCall(page, pageSize, categorySlug, accessFilter, searchQuery);
    calls.add(call);
    if (onGetRecipes != null) return onGetRecipes!(call);
    return Future.value(
      PagedResult<RecipeCatalogItem>(
        items: const [],
        page: page,
        pageSize: pageSize,
        totalCount: 0,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
  }

  @override
  Future<RecipeDetailPreview> getRecipeDetail(String idOrSlug) =>
      Future.error(UnimplementedError());
}

class _TipCall {
  final int page;
  final int pageSize;
  final String scope;
  final String? query;

  _TipCall(this.page, this.pageSize, this.scope, this.query);
}

class _FakeTipsService implements TipsApiService {
  final List<_TipCall> calls = [];
  Future<PagedResult<TipModel>> Function(_TipCall call)? onGetTips;

  @override
  Future<PagedResult<TipModel>> getTips({
    int page = 1,
    int pageSize = 10,
    String scope = 'all',
    String? searchQuery,
  }) {
    final call = _TipCall(page, pageSize, scope, searchQuery);
    calls.add(call);
    if (onGetTips != null) return onGetTips!(call);
    return Future.value(
      PagedResult<TipModel>(
        items: const [],
        page: page,
        pageSize: pageSize,
        totalCount: 0,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
  }

  @override
  Future<TipModel> getTipById(int id) => Future.error(UnimplementedError());

  @override
  Future<TipModel> createTip(UpsertTipPayload payload) =>
      Future.error(UnimplementedError());

  @override
  Future<TipModel> updateTip(int id, UpsertTipPayload payload) =>
      Future.error(UnimplementedError());

  @override
  Future<void> deleteTip(int id) => Future.error(UnimplementedError());
}

RecipeCatalogItem _makeRecipe(int id, String title) => RecipeCatalogItem(
      id: id,
      slug: 'recipe-$id',
      categoryId: 1,
      categorySlug: 'mains',
      categoryName: 'Mains',
      authorId: 1,
      authorName: 'Chef James',
      title: title,
      descriptionPreview: 'Description for $title',
      baseServings: 2,
      estimatedMinutes: 25,
      ingredientCount: 4,
      stepCount: 3,
      isFree: true,
      isLocked: false,
      viewCount: 10,
      resolvedLanguage: 'en',
      isFallback: false,
    );

TipModel _makeTip(int id, String title) => TipModel(
      id: id,
      slug: 'tip-$id',
      authorId: 1,
      authorName: 'Chef James',
      authorRole: 'Admin',
      isFree: true,
      isLocked: false,
      status: 'Published',
      title: title,
      summary: 'Summary for $title',
      content: 'Content for $title',
      readTimeMinutes: 1,
      resolvedLanguage: 'en',
      isFallback: false,
      canEdit: false,
      canDelete: false,
      createdAt: DateTime.utc(2026, 12, 1),
      translations: const [],
    );

void main() {
  testWidgets('CatalogProvider debounces rapid typing and fires only final query', (tester) async {
    final service = _FakeCatalogService();
    final provider = CatalogProvider(service);

    provider.setSearchQuery('r');
    await tester.pump(const Duration(milliseconds: 100));
    provider.setSearchQuery('ri');
    await tester.pump(const Duration(milliseconds: 150));
    provider.setSearchQuery('risotto');

    expect(service.calls, isEmpty);

    await tester.pump(const Duration(milliseconds: 349));
    expect(service.calls, isEmpty);

    await tester.pump(const Duration(milliseconds: 1));
    expect(service.calls.length, 1);
    expect(service.calls.single.query, 'risotto');
    expect(service.calls.single.page, 1);

    provider.dispose();
  });

  testWidgets('CatalogProvider filter cancels pending debounce, resets page, keeps q, and clear resets',
      (tester) async {
    final service = _FakeCatalogService()
      ..onGetRecipes = (call) async => PagedResult<RecipeCatalogItem>(
            items: [_makeRecipe(call.page, 'Item ${call.page}')],
            page: call.page,
            pageSize: call.pageSize,
            totalCount: 2,
            totalPages: 2,
            hasNextPage: call.page == 1,
          );
    final provider = CatalogProvider(service);

    provider.setSearchQuery('truffle');
    // Before debounce fires, switch category -> should cancel timer and fire once with category + query
    await provider.setCategory('mains');
    await tester.pump(const Duration(milliseconds: 400));

    expect(service.calls.length, 1);
    expect(service.calls.first.category, 'mains');
    expect(service.calls.first.query, 'truffle');

    // Load page 2 keeping filters and q
    await provider.loadNextPage();
    expect(service.calls.length, 2);
    expect(service.calls[1].page, 2);
    expect(service.calls[1].category, 'mains');
    expect(service.calls[1].query, 'truffle');
    expect(provider.currentPage, 2);

    // Changing access filter resets page to 1 and keeps query
    await provider.setAccessFilter('free');
    expect(provider.currentPage, 1);
    expect(service.calls[2].page, 1);
    expect(service.calls[2].access, 'free');
    expect(service.calls[2].query, 'truffle');

    // Clearing search query restores default list
    provider.setSearchQuery('');
    await tester.pump(const Duration(milliseconds: 350));
    expect(service.calls[3].query, '');

    provider.dispose();
  });

  testWidgets('CatalogProvider ignores stale search and stale loadNextPage responses', (tester) async {
    final slowFirst = Completer<PagedResult<RecipeCatalogItem>>();
    final fastSecond = Completer<PagedResult<RecipeCatalogItem>>();
    final staleNextPage = Completer<PagedResult<RecipeCatalogItem>>();
    final freshSearch = Completer<PagedResult<RecipeCatalogItem>>();

    var callIndex = 0;
    final service = _FakeCatalogService()
      ..onGetRecipes = (call) {
        callIndex++;
        if (callIndex == 1) return slowFirst.future;
        if (callIndex == 2) return fastSecond.future;
        if (callIndex == 3) return staleNextPage.future;
        return freshSearch.future;
      };

    final provider = CatalogProvider(service);

    provider.setSearchQuery('old');
    await tester.pump(const Duration(milliseconds: 350));

    provider.setSearchQuery('new');
    await tester.pump(const Duration(milliseconds: 350));

    // Newer response arrives first
    fastSecond.complete(
      PagedResult<RecipeCatalogItem>(
        items: [_makeRecipe(2, 'New Match')],
        page: 1,
        pageSize: 6,
        totalCount: 2,
        totalPages: 2,
        hasNextPage: true,
      ),
    );
    await tester.pump();
    expect(provider.recipes.map((r) => r.title), ['New Match']);

    // Older response arrives late -> must be ignored
    slowFirst.complete(
      PagedResult<RecipeCatalogItem>(
        items: [_makeRecipe(1, 'Stale Match')],
        page: 1,
        pageSize: 6,
        totalCount: 1,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
    await tester.pump();
    expect(provider.recipes.map((r) => r.title), ['New Match']);

    // Start loadNextPage, then start a new search before it completes
    final nextFuture = provider.loadNextPage();
    provider.setSearchQuery('fresh');
    await tester.pump(const Duration(milliseconds: 350));

    staleNextPage.complete(
      PagedResult<RecipeCatalogItem>(
        items: [_makeRecipe(99, 'Stale Page 2')],
        page: 2,
        pageSize: 6,
        totalCount: 2,
        totalPages: 2,
        hasNextPage: false,
      ),
    );
    await nextFuture;
    await tester.pump();

    freshSearch.complete(
      PagedResult<RecipeCatalogItem>(
        items: [_makeRecipe(3, 'Fresh Match')],
        page: 1,
        pageSize: 6,
        totalCount: 1,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
    await tester.pump();
    expect(provider.recipes.map((r) => r.title), ['Fresh Match']);

    provider.dispose();
  });

  testWidgets('CatalogProvider dispose cancels pending debounce and error clears stale list',
      (tester) async {
    var shouldFail = false;
    final service = _FakeCatalogService()
      ..onGetRecipes = (call) async {
        if (shouldFail) throw Exception('network down');
        return PagedResult<RecipeCatalogItem>(
          items: [_makeRecipe(1, 'Initial')],
          page: 1,
          pageSize: 6,
          totalCount: 1,
          totalPages: 1,
          hasNextPage: false,
        );
      };

    final provider = CatalogProvider(service);
    await provider.loadInitial();
    expect(provider.recipes.length, 1);

    shouldFail = true;
    provider.setSearchQuery('fail');
    await tester.pump(const Duration(milliseconds: 350));

    expect(provider.error, contains('network down'));
    expect(provider.recipes, isEmpty);
    expect(provider.totalCount, 0);

    // Pending debounce on dispose must not fire
    final callsBeforeDispose = service.calls.length;
    provider.setSearchQuery('never-sent');
    provider.dispose();
    await tester.pump(const Duration(milliseconds: 500));
    expect(service.calls.length, callsBeforeDispose);
  });

  testWidgets('TipsProvider handles debounce, scope cancel/reset, race condition, error, and dispose',
      (tester) async {
    final stale = Completer<PagedResult<TipModel>>();
    final fresh = Completer<PagedResult<TipModel>>();
    var mode = 'initial';

    final service = _FakeTipsService()
      ..onGetTips = (call) {
        if (mode == 'stale') return stale.future;
        if (mode == 'fresh') return fresh.future;
        if (mode == 'fail') return Future.error(Exception('tips error'));
        return Future.value(
          PagedResult<TipModel>(
            items: [_makeTip(call.page, 'Tip ${call.page}')],
            page: call.page,
            pageSize: call.pageSize,
            totalCount: 2,
            totalPages: 2,
            hasNextPage: call.page == 1,
          ),
        );
      };

    final provider = TipsProvider(service);

    // Debounce typing
    provider.setSearchQuery('s');
    await tester.pump(const Duration(milliseconds: 100));
    provider.setSearchQuery('salt');
    await tester.pump(const Duration(milliseconds: 350));
    expect(service.calls.length, 1);
    expect(service.calls.single.query, 'salt');

    // loadNextPage increments page to 2, setScope cancels pending debounce and resets page to 1
    await provider.loadNextPage();
    expect(provider.currentPage, 2);

    provider.setSearchQuery('pepper');
    await provider.setScope('free');
    await tester.pump(const Duration(milliseconds: 400));
    expect(provider.currentPage, 1);
    expect(service.calls.last.scope, 'free');
    expect(service.calls.last.query, 'pepper');

    // Race condition
    mode = 'stale';
    provider.setSearchQuery('old');
    await tester.pump(const Duration(milliseconds: 350));

    mode = 'fresh';
    provider.setSearchQuery('new');
    await tester.pump(const Duration(milliseconds: 350));

    fresh.complete(
      PagedResult<TipModel>(
        items: [_makeTip(2, 'Fresh Tip')],
        page: 1,
        pageSize: 10,
        totalCount: 1,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
    await tester.pump();
    stale.complete(
      PagedResult<TipModel>(
        items: [_makeTip(1, 'Stale Tip')],
        page: 1,
        pageSize: 10,
        totalCount: 1,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
    await tester.pump();
    expect(provider.tips.map((t) => t.title), ['Fresh Tip']);

    // Error clears stale list and records error
    mode = 'fail';
    await provider.loadInitial();
    expect(provider.error, contains('tips error'));
    expect(provider.tips, isEmpty);

    // Dispose cancels pending search timer
    final callsBefore = service.calls.length;
    provider.setSearchQuery('cancelled');
    provider.dispose();
    await tester.pump(const Duration(milliseconds: 500));
    expect(service.calls.length, callsBefore);
  });

  testWidgets('RecipesCatalogScreen renders loading, empty, and error states distinctly', (tester) async {
    final loadingCompleter = Completer<PagedResult<RecipeCatalogItem>>();
    var phase = 'loading';

    final service = _FakeCatalogService()
      ..onGetRecipes = (call) {
        if (phase == 'loading') return loadingCompleter.future;
        if (phase == 'error') return Future.error(Exception('Server 503'));
        return Future.value(
          PagedResult<RecipeCatalogItem>(
            items: const [],
            page: 1,
            pageSize: 6,
            totalCount: 0,
            totalPages: 1,
            hasNextPage: false,
          ),
        );
      };

    final catalogProvider = CatalogProvider(service);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LocaleProvider>(create: (_) => LocaleProvider()),
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
          ChangeNotifierProvider<CatalogProvider>.value(value: catalogProvider),
        ],
        child: const MaterialApp(home: Scaffold(body: RecipesCatalogScreen())),
      ),
    );

    // Post-frame loadInitial triggers loading state
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Complete empty
    loadingCompleter.complete(
      const PagedResult<RecipeCatalogItem>(
        items: [],
        page: 1,
        pageSize: 6,
        totalCount: 0,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No matching recipes'), findsOneWidget);

    // Error state must NOT render empty-list message
    phase = 'error';
    await catalogProvider.loadInitial();
    await tester.pumpAndSettle();
    expect(find.text('Could not load catalog'), findsOneWidget);
    expect(find.text('No matching recipes'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);

    catalogProvider.dispose();
  });

  testWidgets('TipsScreen renders loading, empty-search, and error states distinctly', (tester) async {
    final loadingCompleter = Completer<PagedResult<TipModel>>();
    var phase = 'loading';

    final service = _FakeTipsService()
      ..onGetTips = (call) {
        if (phase == 'loading') return loadingCompleter.future;
        if (phase == 'error') return Future.error(Exception('Tips 500'));
        return Future.value(
          PagedResult<TipModel>(
            items: const [],
            page: 1,
            pageSize: 10,
            totalCount: 0,
            totalPages: 1,
            hasNextPage: false,
          ),
        );
      };

    final tipsProvider = TipsProvider(service);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LocaleProvider>(create: (_) => LocaleProvider()),
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
          ChangeNotifierProvider<TipsProvider>.value(value: tipsProvider),
        ],
        child: const MaterialApp(home: TipsScreen()),
      ),
    );

    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Empty with active search query shows search-specific empty copy
    tipsProvider.setSearchQuery('nonexistent');
    loadingCompleter.complete(
      const PagedResult<TipModel>(
        items: [],
        page: 1,
        pageSize: 10,
        totalCount: 0,
        totalPages: 1,
        hasNextPage: false,
      ),
    );
    await tester.pump();
    expect(find.text('No matching cooking tips'), findsOneWidget);
    expect(find.text('No cooking tips yet'), findsNothing);

    // Flush debounce, switch to error
    phase = 'error';
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Unable to load cooking tips'), findsOneWidget);
    expect(find.text('No matching cooking tips'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);

    tipsProvider.dispose();
  });
}
