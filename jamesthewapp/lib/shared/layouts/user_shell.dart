import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../features/announcements/providers/announcements_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../widgets/editorial_widgets.dart';

class UserShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const UserShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final auth = context.watch<AuthProvider>();
    final unread = context.watch<AnnouncementsProvider>().unreadCount;
    final s = locale.s;

    final (roleBg, roleFg, roleBorder) = auth.isAdmin
        ? (
            AppColors.brandTerracottaTint,
            AppColors.brandTerracotta,
            AppColors.brandTerracotta.withValues(alpha: 0.45),
          )
        : auth.hasPremiumAccess
        ? (
            AppColors.accentSageTint,
            AppColors.accentSage,
            AppColors.accentSage.withValues(alpha: 0.4),
          )
        : (
            AppColors.bgGoldCard,
            AppColors.accentBrass,
            AppColors.borderGoldSoft,
          );

    final navItems = [
      (
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
        label: s.navCatalog,
        dot: false,
      ),
      (
        icon: Icons.lightbulb_outline_rounded,
        activeIcon: Icons.lightbulb_rounded,
        label: s.navTips,
        dot: false,
      ),
      (
        icon: Icons.emoji_events_outlined,
        activeIcon: Icons.emoji_events_rounded,
        label: s.navAnnouncements,
        dot: unread > 0,
      ),
      (
        icon: Icons.gavel_outlined,
        activeIcon: Icons.gavel_rounded,
        label: s.navContestAdmin,
        dot: false,
      ),
      (
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: s.navProfile,
        dot: false,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('JamesThew', style: AppTypography.serifLg()),
            Text(
              '.com',
              style: AppTypography.serifLg(color: AppColors.brandTerracotta),
            ),
          ],
        ),
        actions: [
          Center(
            child: InkWell(
              onTap: () => showDevRoleSwitcherSheet(context),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: roleBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: roleBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      auth.shortRoleBadge,
                      style: AppTypography.mono(color: roleFg, fontSize: 10),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.expand_more_rounded, size: 14, color: roleFg),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: _FigmaLanguageToggle(
                lang: locale.lang,
                onSelect: (code) => locale.setLanguage(code),
              ),
            ),
          ),
        ],
      ),
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.bgSurface,
          border: Border(top: BorderSide(color: AppColors.borderHairline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: List.generate(navItems.length, (index) {
                final item = navItems[index];
                final selected = navigationShell.currentIndex == index;
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      if (index == 2)
                        context
                            .read<AnnouncementsProvider>()
                            .markLiveBannerSeen();
                      navigationShell.goBranch(
                        index,
                        initialLocation: index == navigationShell.currentIndex,
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: selected ? 24 : 0,
                          height: 2.5,
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.brandTerracotta
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        _BadgedIcon(
                          icon: selected ? item.activeIcon : item.icon,
                          color: selected
                              ? AppColors.brandTerracotta
                              : AppColors.textMuted,
                          showDot: item.dot,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.uiBody(
                            fontSize: 10.5,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: selected
                                ? AppColors.brandTerracotta
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _FigmaLanguageToggle extends StatelessWidget {
  final String lang;
  final ValueChanged<String> onSelect;

  const _FigmaLanguageToggle({required this.lang, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: AppColors.bgParchment,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['en', 'vi'].map((code) {
          final active = lang == code;
          return InkWell(
            onTap: () => onSelect(code),
            borderRadius: BorderRadius.circular(999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: active ? AppColors.bgSurface : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.08),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                code.toUpperCase(),
                style: AppTypography.mono(
                  color: active ? AppColors.textPrimary : AppColors.textMuted,
                  fontSize: 10,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BadgedIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool showDot;
  const _BadgedIcon({
    required this.icon,
    required this.color,
    required this.showDot,
  });

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(icon, size: 21, color: color);
    if (!showDot) return iconWidget;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        iconWidget,
        Positioned(
          right: -4,
          top: -2,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.brandTerracotta,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.bgSurface, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}
