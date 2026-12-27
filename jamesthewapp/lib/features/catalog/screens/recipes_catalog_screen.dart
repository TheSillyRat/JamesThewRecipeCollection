import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/widgets/editorial_widgets.dart';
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
      builder: (_) => const Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
    );

    try {
      final detail = await provider.fetchDetail(item.slug);
      if (!mounted) return;
      Navigator.of(context).pop();
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.bgCanvas,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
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
                  Text(s.catalogKicker, style: AppTypography.kicker()),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: Text(s.catalogTitle, style: AppTypography.serifXl())),
                      Text('${catalog.recipes.length}/${catalog.totalCount}', style: AppTypography.mono(color: AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) {
                      catalog.setSearchQuery(v);
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: s.searchRecipesHint,
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                catalog.setSearchQuery('');
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _FilterPill(
                        label: s.all,
                        selected: catalog.accessFilter == 'all',
                        onTap: () => catalog.setAccessFilter('all'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: s.filterFreeOnly,
                        selected: catalog.accessFilter == 'free',
                        activeColor: AppColors.accentSage,
                        onTap: () => catalog.setAccessFilter('free'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: s.filterPremiumOnly,
                        selected: catalog.accessFilter == 'premium',
                        activeColor: AppColors.accentBrass,
                        onTap: () => catalog.setAccessFilter('premium'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _CategoryChip(
                          label: s.all,
                          selected: catalog.selectedCategorySlug == 'all',
                          onTap: () => catalog.setCategory('all'),
                        ),
                        ...catalog.categories.map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: _CategoryChip(
                              label: '${cat.name} (${cat.recipeCount})',
                              selected: catalog.selectedCategorySlug == cat.slug,
                              onTap: () => catalog.setCategory(cat.slug),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!auth.hasPremiumAccess) ...[
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => showDevRoleSwitcherSheet(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: AppColors.accentBrassTint,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.accentBrass),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.accentBrass),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                auth.isExpiredMember ? s.expiredPaywallBanner : s.guestPaywallBanner,
                                style: AppTypography.uiBody(color: AppColors.textPrimary, fontSize: 12.5),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right_rounded, color: AppColors.accentBrass),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (catalog.isLoading && catalog.recipes.isEmpty)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppColors.brandTerracotta)),
            )
          else if (catalog.error != null && catalog.recipes.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.wifi_off_rounded,
                title: s.isVi ? 'Không tải được danh mục' : 'Could not load catalog',
                message: catalog.error!,
                action: ElevatedButton(onPressed: catalog.loadInitial, child: Text(s.retry)),
              ),
            )
          else if (catalog.recipes.isEmpty)
            SliverFillRemaining(
              child: EditorialEmptyState(
                icon: Icons.menu_book_outlined,
                title: s.isVi ? 'Không tìm thấy công thức' : 'No matching recipes',
                message: s.isVi
                    ? 'Hãy thử thay đổi bộ lọc chuyên mục hoặc từ khóa tìm kiếm.'
                    : 'Try adjusting your category filter or search keyword.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.builder(
                itemCount: catalog.recipes.length + 1,
                itemBuilder: (context, index) {
                  if (index == catalog.recipes.length) {
                    if (catalog.isLoadingMore) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.brandTerracotta)),
                      );
                    }
                    if (catalog.hasNextPage) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: OutlinedButton(
                            onPressed: catalog.loadNextPage,
                            child: Text(s.isVi ? 'Tải thêm công thức' : 'Load More Recipes'),
                          ),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          '${s.endOfCatalog} (${catalog.totalCount})',
                          style: AppTypography.mono(color: AppColors.textMuted, fontSize: 11),
                        ),
                      ),
                    );
                  }

                  final item = catalog.recipes[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _RecipeCatalogCard(item: item, onTap: () => _openRecipeItem(item)),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _RecipeCatalogCard extends StatelessWidget {
  final RecipeCatalogItem item;
  final VoidCallback onTap;

  const _RecipeCatalogCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: item.isLocked ? AppColors.accentBrass.withValues(alpha: 0.7) : AppColors.borderHairline,
          width: item.isLocked ? 1.2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                EditorialImage(imageUrl: item.imageUrl, width: double.infinity, height: 185),
                if (item.isLocked)
                  Positioned.fill(
                    child: Container(
                      color: AppColors.textPrimary.withValues(alpha: 0.34),
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.bgCanvas.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.accentBrass),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.accentBrass),
                            const SizedBox(width: 6),
                            Text(
                              s.isVi ? 'BÀI KHÓA · THÀNH VIÊN' : 'LOCKED · MEMBERS ONLY',
                              style: AppTypography.mono(color: AppColors.accentBrass, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: EditorialBadge(
                    label: item.isFree ? s.free : s.membersOnly,
                    tone: item.isFree ? EditorialBadgeTone.free : EditorialBadgeTone.paid,
                    icon: item.isFree ? Icons.check_circle_outline_rounded : Icons.lock_outline_rounded,
                  ),
                ),
                if (item.isFallback)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: EditorialBadge(
                      label: item.resolvedLanguage == 'en' ? s.fallbackEn : s.fallbackVi,
                      tone: EditorialBadgeTone.neutral,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.categoryName.toUpperCase()} · ${item.estimatedMinutes} MIN · ${item.baseServings} SERV',
                    style: AppTypography.mono(color: AppColors.textMuted, fontSize: 10.5),
                  ),
                  const SizedBox(height: 6),
                  Text(item.title, style: AppTypography.serifMd()),
                  const SizedBox(height: 6),
                  Text(
                    item.descriptionPreview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.uiBody(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('By ${item.authorName}', style: AppTypography.uiBody(color: AppColors.textMuted, fontSize: 12)),
                      Text(
                        '${item.ingredientCount} ${s.isVi ? 'nguyên liệu' : 'ing.'} · ${item.stepCount} ${s.isVi ? 'bước' : 'steps'}',
                        style: AppTypography.mono(color: AppColors.textSecondary, fontSize: 10.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (item.isLocked)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: const BoxDecoration(
                  color: AppColors.accentBrassTint,
                  border: Border(top: BorderSide(color: AppColors.borderHairline)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.isVi ? 'Xem trước & mở khóa (\$10/th · \$100/năm)' : 'Preview & unlock (\$10/mo · \$100/yr)',
                      style: AppTypography.uiLabel(color: AppColors.accentBrass),
                    ),
                    const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.accentBrass),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecipeDetailSheet extends StatelessWidget {
  final RecipeDetailPreview detail;
  const _RecipeDetailSheet({required this.detail});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          const SheetDragHandle(),
          const SizedBox(height: 14),
          EditorialImage(
            imageUrl: detail.imageUrl,
            width: double.infinity,
            height: 205,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              EditorialBadge(
                label: detail.isFree ? 'FREE FORMULA' : 'MEMBERS ONLY',
                tone: detail.isFree ? EditorialBadgeTone.free : EditorialBadgeTone.paid,
                icon: detail.isLocked ? Icons.lock_outline_rounded : Icons.check_circle_outline_rounded,
              ),
              EditorialBadge(label: detail.categoryName.toUpperCase(), tone: EditorialBadgeTone.neutral),
            ],
          ),
          const SizedBox(height: 10),
          Text(detail.title, style: AppTypography.serifXl()),
          const SizedBox(height: 6),
          Text(
            'By ${detail.authorName} · ${detail.estimatedMinutes} min · ${detail.baseServings} serv · ${detail.viewCount} views',
            style: AppTypography.mono(color: AppColors.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgParchment,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Text('"${detail.description}"', style: AppTypography.chefQuote()),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detail.isLocked
                        ? '${s.previewIngredients} (${detail.ingredients.length}/${detail.totalIngredientsCount})'
                        : '${s.isVi ? 'Nguyên liệu' : 'Ingredients'} (${detail.ingredients.length})',
                    style: AppTypography.serifMd(),
                  ),
                  const SizedBox(height: 10),
                  ...detail.ingredients.map(
                    (ing) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 78,
                            child: Text(
                              ing.formattedQuantity,
                              style: AppTypography.mono(color: AppColors.brandTerracotta, fontSize: 11.5),
                            ),
                          ),
                          Expanded(child: Text(ing.name, style: AppTypography.uiBody(fontSize: 13.5))),
                        ],
                      ),
                    ),
                  ),
                  if (detail.isLocked && detail.totalIngredientsCount > detail.ingredients.length) ...[
                    const Divider(height: 18),
                    Text(
                      '+ ${detail.totalIngredientsCount - detail.ingredients.length} ${s.isVi ? 'nguyên liệu &' : 'locked ingredients &'} ${detail.totalStepsCount} ${s.isVi ? 'bước nấu bị khóa phía server' : 'server-locked cooking steps'}',
                      style: AppTypography.chefQuote(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
            Text(s.isVi ? 'Các Bước Thực Hiện' : 'Cooking Procedure', style: AppTypography.serifLg()),
            const SizedBox(height: 10),
            ...detail.steps.map(
              (st) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          st.stepNumber.toString().padLeft(2, '0'),
                          style: AppTypography.serifLg(color: AppColors.brandTerracotta),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(st.instruction, style: AppTypography.uiBody(fontSize: 14)),
                              if (st.timerSeconds > 0) ...[
                                const SizedBox(height: 8),
                                EditorialBadge(
                                  label: 'TIMER ${(st.timerSeconds ~/ 60).toString().padLeft(2, '0')}:${(st.timerSeconds % 60).toString().padLeft(2, '0')}',
                                  tone: EditorialBadgeTone.terracotta,
                                  icon: Icons.timer_outlined,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    this.activeColor = AppColors.brandTerracotta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? activeColor : AppColors.bgSurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? activeColor : AppColors.borderHairline),
          ),
          child: Text(label, style: AppTypography.uiLabel(color: selected ? Colors.white : AppColors.textSecondary)),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.textPrimary : AppColors.bgParchment,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.textPrimary : AppColors.borderHairline),
        ),
        child: Text(label, style: AppTypography.uiLabel(color: selected ? AppColors.bgCanvas : AppColors.textSecondary)),
      ),
    );
  }
}
