import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/portal_nav_items.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/widgets/common/crawford_logo.dart';
import 'package:crawford_school_app/widgets/common/custom_drawer.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

/// Adaptive portal scaffold providing a full desktop sidebar + header on Web
/// and a native mobile AppBar + Drawer + optional BottomNav on Android.
class ResponsivePortalScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final String? activeRoute;
  final PreferredSizeWidget? bottomTabBar;

  const ResponsivePortalScaffold({
    Key? key,
    required this.title,
    this.subtitle,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.activeRoute,
    this.bottomTabBar,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppResponsive.isDesktop(context);
    final currentRoute =
        activeRoute ?? ModalRoute.of(context)?.settings.name ?? '';

    if (!isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        drawer: const CrawfordDrawer(),
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
              ),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(
                  subtitle!,
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
          actions: actions,
          bottom: bottomTabBar,
        ),
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
      );
    }

    return AnimatedBuilder(
      animation: SessionController.instance,
      builder: (context, _) {
        final session = SessionController.instance;
        final navItems = PortalNavItems.forRole(session.role);

        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButton: floatingActionButton,
          body: Row(
            children: [
              // Persistent Desktop Sidebar
              Container(
                width: 268,
                color: AppColors.darkNavy,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CrawfordLogo(
                                  size: 32, isWhite: true, showText: false),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'CRAWFORD',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                    Text(
                                      session.role?.displayName ?? 'Portal',
                                      style: const TextStyle(
                                        color: Color(0xFFFF6B72),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              UserAvatarWidget(
                                name: session.displayName,
                                photoUrl: session.user?.photoUrl ?? '',
                                radius: 18,
                                backgroundColor: AppColors.primaryRed,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      session.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      session.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
                        itemCount: navItems.length,
                        itemBuilder: (context, index) {
                          final item = navItems[index];
                          final isSelected = currentRoute == item.route;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 3),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryRed
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              leading: Icon(
                                item.icon,
                                size: 18,
                                color:
                                    isSelected ? Colors.white : Colors.white70,
                              ),
                              title: Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                              onTap: () {
                                if (currentRoute != item.route) {
                                  Navigator.pushReplacementNamed(
                                      context, item.route);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        leading: const Icon(
                          Icons.logout_rounded,
                          color: Color(0xFFFF7A80),
                          size: 19,
                        ),
                        title: const Text(
                          'Logout',
                          style: TextStyle(
                            color: Color(0xFFFF7A80),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        onTap: () => _confirmLogout(context),
                      ),
                    ),
                  ],
                ),
              ),

              // Desktop Main Header + Content
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: bottomTabBar == null ? 64 : null,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 10),
                      decoration: const BoxDecoration(
                        color: AppColors.cardWhite,
                        border: Border(
                          bottom: BorderSide(color: AppColors.borderGrey),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.darkNavy,
                                      ),
                                    ),
                                    if (subtitle != null &&
                                        subtitle!.isNotEmpty)
                                      Text(
                                        subtitle!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (actions != null)
                                Theme(
                                  data: Theme.of(context).copyWith(
                                    iconTheme: const IconThemeData(
                                        color: AppColors.darkNavy),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: actions!,
                                  ),
                                ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Notifications',
                                icon: const Icon(
                                    Icons.notifications_none_rounded,
                                    color: AppColors.darkNavy),
                                onPressed: () => Navigator.pushNamed(
                                    context, AppRoutes.notifications),
                              ),
                            ],
                          ),
                          if (bottomTabBar != null) ...[
                            const SizedBox(height: 8),
                            bottomTabBar!,
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1440),
                          child: body,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text(
            'Are you sure you want to sign out of your Crawford School account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.primaryRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await SessionController.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.welcome,
                (route) => false,
              );
            },
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
