import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import 'danger_button.dart';

class _NavItem {
  const _NavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _navItems = [
  _NavItem('Dashboard', Icons.dashboard_outlined, Icons.dashboard),
  _NavItem('Service Vehicle Request', Icons.add_road_outlined, Icons.add_road),
  _NavItem('Track Vehicle', Icons.map_outlined, Icons.map),
  _NavItem('Manifest', Icons.event_seat_outlined, Icons.event_seat),
  _NavItem('Notifications', Icons.notifications_outlined, Icons.notifications),
  _NavItem('Profile', Icons.person_outline, Icons.person),
];

/// Shared authenticated-area layout: responsive side navigation + top bar,
/// wrapping the active page provided by go_router's StatefulNavigationShell.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _collapsed = false;

  void _onSelect(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final user = context.watch<AuthService>().currentUser;
    final unread = context.watch<NotificationService>().unreadCount;

    final topBar = _TopBar(
      showMenuButton: !isWide,
      unreadCount: unread,
      userInitials: user?.initials ?? '?',
      userName: user?.fullName ?? 'Guest',
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            _SideRail(
              currentIndex: widget.navigationShell.currentIndex,
              onSelect: _onSelect,
              collapsed: _collapsed,
              onToggleCollapse: () => setState(() => _collapsed = !_collapsed),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  topBar,
                  Expanded(child: widget.navigationShell),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: null,
      drawer: Drawer(
        child: SafeArea(
          child: _DrawerContent(
            currentIndex: widget.navigationShell.currentIndex,
            onSelect: (i) {
              Navigator.of(context).pop();
              _onSelect(i);
            },
          ),
        ),
      ),
      body: Column(
        children: [
          topBar,
          Expanded(child: widget.navigationShell),
        ],
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.currentIndex,
    required this.onSelect,
    required this.collapsed,
    required this.onToggleCollapse,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;
  final VoidCallback onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: collapsed ? AppDimens.sidebarWidthCollapsed : AppDimens.sidebarWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: _BrandMark(collapsed: collapsed),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                final item = _navItems[index];
                final selected = index == currentIndex;
                final tile = Material(
                  color: selected ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    onTap: () => onSelect(index),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 14, vertical: 12),
                      child: Row(
                        mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                        children: [
                          Icon(
                            selected ? item.selectedIcon : item.icon,
                            size: 20,
                            color: selected ? AppColors.primary : AppColors.textMuted,
                          ),
                          if (!collapsed) ...[
                            const SizedBox(width: 12),
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? AppColors.primary : AppColors.text,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: collapsed ? Tooltip(message: item.label, child: tile) : tile,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: collapsed ? Alignment.center : Alignment.centerRight,
              child: IconButton(
                tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                onPressed: onToggleCollapse,
                icon: Icon(collapsed ? Icons.chevron_right : Icons.chevron_left, color: AppColors.textMuted),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: collapsed
                ? IconButton(
                    tooltip: 'Log out',
                    onPressed: () => _logout(context),
                    icon: const Icon(Icons.logout, color: AppColors.danger),
                  )
                : DangerButton(label: 'Log out', icon: Icons.logout, onPressed: () => _logout(context)),
          ),
        ],
      ),
    );
  }
}

Future<void> _logout(BuildContext context) async {
  // Must await signOut() before navigating — AuthService.currentUser is only
  // cleared once Firebase's auth-state listener fires, so navigating to
  // /login immediately bounces straight back to /dashboard for a moment
  // (go_router's redirect still sees the user as logged in) before the
  // listener catches up and the redirect re-evaluates correctly.
  await context.read<AuthService>().logout();
  if (!context.mounted) return;
  context.go('/login');
}

class _DrawerContent extends StatelessWidget {
  const _DrawerContent({required this.currentIndex, required this.onSelect});
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: _BrandMark(collapsed: false),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: _navItems.length,
            itemBuilder: (context, index) {
              final item = _navItems[index];
              final selected = index == currentIndex;
              return ListTile(
                selected: selected,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.08),
                leading: Icon(selected ? item.selectedIcon : item.icon,
                    color: selected ? AppColors.primary : AppColors.textMuted),
                title: Text(
                  item.label,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.text,
                  ),
                ),
                onTap: () => onSelect(index),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: DangerButton(label: 'Log out', icon: Icons.logout, onPressed: () => _logout(context)),
        ),
      ],
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.collapsed});
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final logo = Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: AppColors.heroGradient),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.directions_bus_filled_rounded, color: Colors.white, size: 20),
    );

    if (collapsed) {
      return Center(child: logo);
    }

    return Row(
      children: [
        logo,
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'GSU Transport',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.15, color: AppColors.text),
              ),
              Text(
                'Passenger Portal',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w500, fontSize: 10.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  const _TopBar({
    required this.showMenuButton,
    required this.unreadCount,
    required this.userInitials,
    required this.userName,
  });

  final bool showMenuButton;
  final int unreadCount;
  final String userInitials;
  final String userName;

  @override
  Size get preferredSize => const Size.fromHeight(AppDimens.navbarHeight);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppDimens.navbarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (showMenuButton)
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          if (showMenuButton) const SizedBox(width: 4),
          const Spacer(),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.go('/notifications'),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              backgroundColor: AppColors.danger,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => context.go('/profile'),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    userInitials,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                if (MediaQuery.sizeOf(context).width >= 480)
                  Text(userName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.text)),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
