import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
import '../../feedback/widgets/recipe_feedback_section.dart';
import '../models/catalog_models.dart';
import '../providers/catalog_provider.dart';

class RecipesCatalogScreen extends StatefulWidget {
  const RecipesCatalogScreen({super.key});

  @override
  State<RecipesCatalogScreen> createState() => _RecipesCatalogScreenState();
}

class _RecipesCatalogScreenState extends State<RecipesCatalogScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  String _lastContextKey = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final locale = context.watch<LocaleProvider>();
    final key = '${auth.currentUserId}_${auth.hasPremiumAccess}_${locale.lang}';
    if (_lastContextKey != key) {
      _lastContextKey = key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<CatalogProvider>().loadInitial();
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 220) {
      context.read<CatalogProvider>().loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openRecipeItem(RecipeCatalogItem item) async {
    final provider = context.read<CatalogProvider>();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColors.brandTerracotta),
      ),
    );

    try {
      final detail = await provider.fetchDetail(item.slug);
      if (!mounted) return;
      Navigator.of(context).pop();
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _RecipeDetailSheet(detail: detail),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final auth = context.watch<AuthProvider>();
    final catalog = context.watch<CatalogProvider>();

    final heroItem = catalog.recipes.isNotEmpty ? catalog.recipes.first : null;
    final gridItems = catalog.recipes.length > 1
        ? catalog.recipes.sublist(1)
        : const <RecipeCatalogItem>[];

    return RefreshIndicator(
      color: AppColors.brandTerracotta,
      onRefresh: catalog.loadInitial,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.catalogTitle,
                              style: AppTypography.serifXl(),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.isVi
                                  ? '${catalog.totalCount} công thức bếp khách sạn 5 sao'
                                  : '${catalog.totalCount} tested hotel recipes & formulas',
                              style: AppTypography.uiBody(
                                color: AppColors.textMuted,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => showDevRoleSwitcherSheet(context),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.brandTerracotta,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                auth.hasPremiumAccess
                                    ? Icons.verified_outlined
                                    : Icons.workspace_premium_outlined,
                                size: 14,
                                color: AppColors.brandTerracotta,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                auth.hasPremiumAccess
                                    ? (s.isVi ? 'Thành viên' : 'Unlocked')
                                    : (s.isVi ? 'Nâng cấp' : 'Join · \$10'),
                                style: AppTypography.uiLabel(
                                  color: AppColors.brandTerracotta,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  EditorialSearchBar(
                    controller: _searchController,
                    hintText: s.searchRecipesHint,
                    onChanged: (v) {
                      catalog.setSearchQuery(v);
                      setState(() {});
                    },
                    onClear: () => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  // Figma M02 underline category tabs
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _UnderlineCategoryTab(
                          label: s.all,
                          selected: catalog.selectedCategorySlug == 'all',
                          onTap: () => catalog.setCategory('all'),
                        ),
                        ...catalog.categories.map(
                          (cat) => _UnderlineCategoryTab(
                            label: cat.name,
                            count: cat.recipeCount,
                            selected: catalog.selectedCategorySlug == cat.slug,
                            onTap: () => catalog.setCategory(cat.slug),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  // Figma M02 horizontal access filter pills
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _AccessFilterChip(
                          label: s.all,
                          selected: catalog.accessFilter == 'all',
                          onTap: () => catalog.setAccessFilter('all'),
                        ),
                        const SizedBox(width: 8),
                        _AccessFilterChip(
                          label: s.filterFreeOnly,
                          selected: catalog.accessFilter == 'free',
                          activeColor: AppColors.accentSage,
                          onTap: () => catalog.setAccessFilter('free'),
                        ),
                        const SizedBox(width: 8),
                        _AccessFilterChip(
                          label: s.filterPremiumOnly,
                          icon: Icons.lock_outline_rounded,
                          selected: catalog.accessFilter == 'premium',
                          activeColor: AppColors.accentBrass,
                          onTap: () => catalog.setAccessFilter('premium'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (catalog.isLoading && catalog.recipes.isNotEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: LinearProgressIndicator(
                  color: AppColors.brandTerracotta,
                  minHeight: 2,
                ),
              ),
            ),
          if (catalog.error != null && catalog.recipes.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.statusDangerTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.statusDanger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          catalog.error!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.uiBody(color: AppColors.statusDanger, fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: catalog.loadNextPage,
                        child: Text(s.retry),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (catalog.isLoading && catalog.recipes.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.brandTerracotta,
                ),
              ),
            )
          else if (catalog.error != null && catalog.recipes.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.wifi_off_rounded,
                title: s.isVi
                    ? 'Không tải được danh mục'
                    : 'Could not load catalog',
                message: catalog.error!,
                action: ElevatedButton(
                  onPressed: catalog.loadInitial,
                  child: Text(s.retry),
                ),
              ),
            )
          else if (catalog.recipes.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.menu_book_outlined,
                title: s.isVi
                    ? 'Không tìm thấy công thức'
                    : 'No matching recipes',
                message: s.isVi
                    ? 'Hãy thử thay đổi bộ lọc chuyên mục hoặc từ khóa tìm kiếm.'
                    : 'Try adjusting your category filter or search keyword.',
              ),
            )
          else ...[
            // Figma M02 featured full-width hero recipe card
            if (heroItem != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: _HeroRecipeCard(
                    item: heroItem,
                    onTap: () => _openRecipeItem(heroItem),
                  ),
                ),
              ),
            // Figma M02 2-column recipe cards grid
            if (gridItems.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  delegate: SliverChildBuilderDelegate((_, index) {
                    final item = gridItems[index];
                    return _GridRecipeCard(
                      item: item,
                      onTap: () => _openRecipeItem(item),
                    );
                  }, childCount: gridItems.length),
                ),
              ),
            // Figma M02 bottom FULL KITCHEN ACCESS promo card for Guests / Expired members
            if (!auth.hasPremiumAccess)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: _FullKitchenAccessBanner(
                    isExpired: auth.isExpiredMember,
                    onJoin: () => showDevRoleSwitcherSheet(context),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                child: Center(
                  child: catalog.isLoadingMore
                      ? const CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.brandTerracotta,
                        )
                      : catalog.hasNextPage
                      ? OutlinedButton(
                          onPressed: catalog.loadNextPage,
                          child: Text(
                            s.isVi ? 'Tải thêm công thức' : 'Load More Recipes',
                          ),
                        )
                      : Text(
                          '${s.endOfCatalog} (${catalog.totalCount})',
                          style: AppTypography.mono(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroRecipeCard extends StatelessWidget {
  final RecipeCatalogItem item;
  final VoidCallback onTap;

  const _HeroRecipeCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                EditorialImage(
                  imageUrl: item.imageUrl,
                  width: double.infinity,
                  height: 192,
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: EditorialBadge(
                    label: item.isFree ? s.free : s.membersOnly,
                    tone: item.isFree
                        ? EditorialBadgeTone.overlayLight
                        : EditorialBadgeTone.paid,
                    icon: item.isLocked ? Icons.lock_outline_rounded : null,
                  ),
                ),
                if (item.isFallback)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: EditorialBadge(
                      label: item.resolvedLanguage == 'en'
                          ? s.fallbackEn
                          : s.fallbackVi,
                      tone: EditorialBadgeTone.overlayLight,
                    ),
                  ),
                if (item.isLocked)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary.withValues(alpha: 0.78),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.categoryName.toUpperCase()} · ${s.isVi ? 'CÔNG THỨC' : 'RECIPE'} · ${item.baseServings} ${s.isVi ? 'PHẦN' : 'SERVINGS'}',
                    style: AppTypography.mono(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(item.title, style: AppTypography.serifLg()),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.estimatedMinutes}m · ${item.ingredientCount} ${s.isVi ? 'nguyên liệu' : 'ing.'} · ${item.stepCount} ${s.isVi ? 'bước' : 'steps'}',
                          style: AppTypography.uiBody(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Icon(
                        item.isLocked
                            ? Icons.lock_outline_rounded
                            : Icons.visibility_outlined,
                        size: 14,
                        color: item.isLocked
                            ? AppColors.accentBrass
                            : AppColors.brandTerracotta,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.isLocked
                            ? (s.isVi ? 'Đã khóa' : 'Locked')
                            : '${item.viewCount}',
                        style: AppTypography.uiLabel(
                          color: item.isLocked
                              ? AppColors.accentBrass
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridRecipeCard extends StatelessWidget {
  final RecipeCatalogItem item;
  final VoidCallback onTap;

  const _GridRecipeCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 11,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  EditorialImage(
                    imageUrl: item.imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: EditorialBadge(
                      label: item.isFree
                          ? s.free
                          : (s.isVi ? 'THÀNH VIÊN' : 'MEMBERS'),
                      tone: item.isFree
                          ? EditorialBadgeTone.overlayLight
                          : EditorialBadgeTone.paid,
                    ),
                  ),
                  if (item.isLocked)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.textPrimary.withValues(alpha: 0.78),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 10,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.categoryName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        color: AppColors.textMuted,
                        fontSize: 9.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.serifMd().copyWith(
                          fontSize: 14.5,
                          height: 1.25,
                        ),
                      ),
                    ),
                    Text(
                      item.isLocked
                          ? '${item.estimatedMinutes} min · ${s.isVi ? 'Khóa' : 'Locked'}'
                          : '${item.estimatedMinutes} min · ${item.stepCount} ${s.isVi ? 'bước' : 'steps'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.uiBody(
                        color: item.isLocked
                            ? AppColors.accentBrass
                            : AppColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullKitchenAccessBanner extends StatelessWidget {
  final bool isExpired;
  final VoidCallback onJoin;

  const _FullKitchenAccessBanner({
    required this.isExpired,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgGoldCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGoldSoft, width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isExpired
                      ? (s.isVi
                            ? 'GÓI THÀNH VIÊN HẾT HẠN'
                            : 'MEMBERSHIP EXPIRED')
                      : (s.isVi
                            ? 'TOÀN QUYỀN TRUY CẬP BẾP'
                            : 'FULL KITCHEN ACCESS'),
                  style: AppTypography.mono(
                    color: AppColors.brandTerracotta,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.isVi
                      ? 'Mở khóa toàn bộ công thức Thành viên'
                      : 'Unlock all Members & Community dishes',
                  style: AppTypography.serifMd().copyWith(fontSize: 16),
                ),
                const SizedBox(height: 3),
                Text(
                  s.isVi
                      ? '\$10/tháng · hoặc \$100/năm (Tiết kiệm \$20)'
                      : '\$10/month · or \$100/year (Save \$20)',
                  style: AppTypography.uiBody(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              minimumSize: Size.zero,
            ),
            onPressed: onJoin,
            child: Text(
              isExpired
                  ? (s.isVi ? 'Gia hạn' : 'Renew')
                  : (s.isVi ? 'Tham gia' : 'Join'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipeDetailSheet extends StatefulWidget {
  final RecipeDetailPreview detail;
  const _RecipeDetailSheet({required this.detail});

  @override
  State<_RecipeDetailSheet> createState() => _RecipeDetailSheetState();
}

class _RecipeDetailSheetState extends State<_RecipeDetailSheet> {
  late int _servings;
  final Set<int> _checkedIds = {};
  int _sectionTab = 0;

  @override
  void initState() {
    super.initState();
    _servings = widget.detail.baseServings > 0 ? widget.detail.baseServings : 2;
  }

  String _scaledQuantity(RecipeIngredientItem ing) {
    if (ing.quantityMetric == null) return 'To taste';
    final base = widget.detail.baseServings > 0
        ? widget.detail.baseServings
        : 1;
    final scaled = ing.isScalable
        ? ing.quantityMetric! * (_servings / base)
        : ing.quantityMetric!;
    final clean = scaled == scaled.truncateToDouble()
        ? scaled.toInt().toString()
        : scaled.toStringAsFixed(1);
    return '$clean ${ing.unitMetric ?? ''}'.trim();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'JT';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final detail = widget.detail;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.96,
      minChildSize: 0.55,
      expand: false,
      builder: (_, scrollController) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: CustomScrollView(
          controller: scrollController,
          slivers: [
            // Figma M03 immersive top hero image with back pill
            SliverToBoxAdapter(
              child: Stack(
                children: [
                  EditorialImage(
                    imageUrl: detail.imageUrl,
                    width: double.infinity,
                    height: 245,
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 22,
                      decoration: const BoxDecoration(
                        color: AppColors.bgCanvas,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: const Center(child: SheetDragHandle()),
                    ),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      EditorialBadge(
                        label: detail.isFree ? 'FREE RECIPE' : 'MEMBERS ONLY',
                        tone: detail.isFree
                            ? EditorialBadgeTone.free
                            : EditorialBadgeTone.paid,
                        icon: detail.isLocked
                            ? Icons.lock_outline_rounded
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          detail.categoryName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(detail.title, style: AppTypography.serifXl()),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppColors.iconChipBg,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.borderGoldSoft),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _initials(detail.authorName),
                          style: AppTypography.serifMd().copyWith(
                            fontSize: 12,
                            color: AppColors.brandTerracotta,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          detail.authorName,
                          style: AppTypography.uiBody(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.bgSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.borderHairline),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.visibility_outlined,
                              size: 13,
                              color: AppColors.brandTerracotta,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${detail.viewCount}',
                              style: AppTypography.mono(
                                color: AppColors.textPrimary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Figma M03 4-column stats strip card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderHairline),
                    ),
                    child: Row(
                      children: [
                        _StatCell(
                          label: s.isVi ? 'THỜI GIAN' : 'TIME',
                          value: '${detail.estimatedMinutes}m',
                        ),
                        _StatDivider(),
                        _StatCell(
                          label: s.isVi ? 'KHẨU PHẦN' : 'SERVES',
                          value: '$_servings',
                        ),
                        _StatDivider(),
                        _StatCell(
                          label: s.isVi ? 'NGUYÊN LIỆU' : 'INGRED.',
                          value: '${detail.totalIngredientsCount}',
                        ),
                        _StatDivider(),
                        _StatCell(
                          label: s.isVi ? 'CÁC BƯỚC' : 'STEPS',
                          value: '${detail.totalStepsCount}',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Figma M03 CHEF JAMES'S NOTE callout with terracotta left border
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.bgGoldCard,
                      borderRadius: BorderRadius.circular(12),
                      border: const Border(
                        left: BorderSide(
                          color: AppColors.brandTerracotta,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isVi
                              ? 'GHI CHÚ CỦA CHEF JAMES'
                              : "CHEF JAMES'S NOTE",
                          style: AppTypography.kicker(
                            color: AppColors.brandTerracotta,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '"${detail.description}"',
                          style: AppTypography.chefQuote(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Figma M03 segmented tab strip (Ingredients | Procedure)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.bgParchment,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _DetailSegmentTab(
                            label: s.isVi ? 'Nguyên liệu' : 'Ingredients',
                            selected: _sectionTab == 0,
                            onTap: () => setState(() => _sectionTab = 0),
                          ),
                        ),
                        Expanded(
                          child: _DetailSegmentTab(
                            label: s.isVi
                                ? 'Các bước (${detail.totalStepsCount})'
                                : 'Procedure (${detail.totalStepsCount})',
                            selected: _sectionTab == 1,
                            onTap: () => setState(() => _sectionTab = 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Ingredients header + Serving Scaler (Figma M03)
                  if (_sectionTab == 0) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            detail.isLocked
                                ? '${s.previewIngredients} (${detail.ingredients.length}/${detail.totalIngredientsCount})'
                                : (s.isVi ? 'Nguyên liệu' : 'Ingredients'),
                            style: AppTypography.serifLg(),
                          ),
                        ),
                        if (!detail.isLocked) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bgSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.borderHairline,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: _servings > 1
                                      ? () => setState(() => _servings--)
                                      : null,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    child: Icon(
                                      Icons.remove_rounded,
                                      size: 15,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    '$_servings',
                                    style: AppTypography.mono(
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: _servings < 20
                                      ? () => setState(() => _servings++)
                                      : null,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    child: Icon(
                                      Icons.add_rounded,
                                      size: 15,
                                      color: AppColors.brandTerracotta,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const EditorialBadge(
                            label: 'Metric',
                            tone: EditorialBadgeTone.paid,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            ...detail.ingredients.asMap().entries.map((entry) {
                              final ing = entry.value;
                              final isLast =
                                  entry.key == detail.ingredients.length - 1;
                              final checked = _checkedIds.contains(ing.id);
                              return Column(
                                children: [
                                  InkWell(
                                    onTap: () => setState(() {
                                      if (checked) {
                                        _checkedIds.remove(ing.id);
                                      } else {
                                        _checkedIds.add(ing.id);
                                      }
                                    }),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 11,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 20,
                                            height: 20,
                                            decoration: BoxDecoration(
                                              color: checked
                                                  ? AppColors.accentSage
                                                  : Colors.transparent,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: checked
                                                    ? AppColors.accentSage
                                                    : AppColors.borderStrong,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: checked
                                                ? const Icon(
                                                    Icons.check_rounded,
                                                    size: 13,
                                                    color: Colors.white,
                                                  )
                                                : null,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              ing.name,
                                              style:
                                                  AppTypography.uiBody(
                                                    fontSize: 13.5,
                                                    color: checked
                                                        ? AppColors.textMuted
                                                        : AppColors.textPrimary,
                                                  ).copyWith(
                                                    decoration: checked
                                                        ? TextDecoration
                                                              .lineThrough
                                                        : null,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _scaledQuantity(ing),
                                            style: AppTypography.mono(
                                              color: checked
                                                  ? AppColors.textMuted
                                                  : AppColors.textSecondary,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (!isLast) const Divider(height: 1),
                                ],
                              );
                            }),
                            if (detail.isLocked &&
                                detail.totalIngredientsCount >
                                    detail.ingredients.length) ...[
                              const Divider(height: 1),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Text(
                                  '+ ${detail.totalIngredientsCount - detail.ingredients.length} ${s.isVi ? 'nguyên liệu &' : 'locked ingredients &'} ${detail.totalStepsCount} ${s.isVi ? 'bước nấu được bảo vệ phía máy chủ' : 'server-locked cooking steps'}',
                                  style: AppTypography.chefQuote(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  // Cooking Procedure timeline or Paywall (Figma M03 & W03-Locked)
                  if (detail.isLocked)
                    PaywallUnlockCard(
                      title: s.unlockMembershipTitle,
                      subtitle: s.lockedStepsHint,
                      onUpgradePressed: () {
                        Navigator.pop(context);
                        showDevRoleSwitcherSheet(context);
                      },
                    )
                  else ...[
                    Text(
                      s.isVi ? 'Các Bước Thực Hiện' : 'Cooking Procedure',
                      style: AppTypography.serifLg(),
                    ),
                    const SizedBox(height: 12),
                    ...detail.steps.asMap().entries.map((entry) {
                      final st = entry.value;
                      final isLast = entry.key == detail.steps.length - 1;
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: AppColors.bgSurface,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.brandTerracotta,
                                      width: 1.4,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    st.stepNumber.toString().padLeft(2, '0'),
                                    style: AppTypography.mono(
                                      color: AppColors.brandTerracotta,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ),
                                if (!isLast)
                                  Expanded(
                                    child: Container(
                                      width: 1.5,
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      color: AppColors.borderHairline,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  bottom: isLast ? 0 : 12,
                                ),
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          st.instruction,
                                          style: AppTypography.uiBody(
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        if (st.timerSeconds > 0) ...[
                                          const SizedBox(height: 10),
                                          EditorialBadge(
                                            label:
                                                'Timer · ${(st.timerSeconds ~/ 60).toString().padLeft(2, '0')}:${(st.timerSeconds % 60).toString().padLeft(2, '0')}',
                                            tone: EditorialBadgeTone.paid,
                                            icon: Icons.timer_outlined,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  RecipeFeedbackSection(recipeId: detail.id),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: AppTypography.mono(
              color: AppColors.textMuted,
              fontSize: 9.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppTypography.uiBody(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: AppColors.borderHairline);
  }
}

class _DetailSegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DetailSegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.bgSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: AppTypography.uiLabel(
            color: selected
                ? AppColors.brandTerracotta
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _UnderlineCategoryTab extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _UnderlineCategoryTab({
    required this.label,
    this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 18),
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.textPrimary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          count != null ? '$label ($count)' : label,
          style: AppTypography.uiBody(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _AccessFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _AccessFilterChip({
    required this.label,
    this.icon,
    required this.selected,
    this.activeColor = AppColors.brandTerracotta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? activeColor : AppColors.borderHairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: AppTypography.uiLabel(
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
