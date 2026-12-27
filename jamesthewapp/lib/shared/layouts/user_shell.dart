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

    final (roleBg, roleFg) = auth.isAdmin
        ? (AppColors.brandTerracottaTint, AppColors.brandTerracotta)
        : auth.hasPremiumAccess
            ? (AppColors.accentSageTint, AppColors.accentSage)
            : (AppColors.accentBrassTint, AppColors.accentBrass);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text('JamesThew', style: AppTypography.serifLg()),
            Text('.com', style: AppTypography.serifLg(color: AppColors.brandTerracotta)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: InkWell(
              onTap: () => showDevRoleSwitcherSheet(context),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: roleBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: roleFg),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(auth.shortRoleBadge, style: AppTypography.mono(color: roleFg, fontSize: 10.5)),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 14,
                      color: auth.isAdmin ? AppColors.brandTerracotta : AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 11, 12, 11),
            child: InkWell(
              onTap: locale.toggleLanguage,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Text(
                  locale.lang.toUpperCase(),
                  style: AppTypography.mono(color: AppColors.textPrimary, fontSize: 11),
                ),
              ),
            ),
          ),
        ],
      ),
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.borderHairline))),
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) {
            if (index == 2) context.read<AnnouncementsProvider>().markLiveBannerSeen();
            navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
          },
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.menu_book_outlined),
              activeIcon: const Icon(Icons.menu_book_rounded),
              label: s.navCatalog,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.lightbulb_outline_rounded),
              activeIcon: const Icon(Icons.lightbulb_rounded),
              label: s.navTips,
            ),
            BottomNavigationBarItem(
              icon: _BadgedIcon(icon: Icons.emoji_events_outlined, showDot: unread > 0),
              activeIcon: _BadgedIcon(icon: Icons.emoji_events_rounded, showDot: unread > 0),
              label: s.navAnnouncements,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.gavel_outlined),
              activeIcon: const Icon(Icons.gavel_rounded),
              label: s.navContestAdmin,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline_rounded),
              activeIcon: const Icon(Icons.person_rounded),
              label: s.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgedIcon extends StatelessWidget {
  final IconData icon;
  final bool showDot;
  const _BadgedIcon({required this.icon, required this.showDot});

  @override
  Widget build(BuildContext context) {
    if (!showDot) return Icon(icon);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        Positioned(
          right: -4,
          top: -3,
          child: Container(
            width: 9,
            height: 9,
            decoration: const BoxDecoration(color: AppColors.brandTerracotta, shape: BoxShape.circle),
          ),
        ),
      ],
    );
  }
}
