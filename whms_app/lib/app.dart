import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/role_provider.dart';
import 'providers/task_provider.dart';
import 'providers/offline_provider.dart';
import 'providers/connectivity_provider.dart';
import 'utils/constants.dart';
import 'screens/supervisor/dashboard_screen.dart';
import 'screens/supervisor/task_list_screen.dart';
import 'screens/supervisor/create_task_screen.dart';
import 'screens/supervisor/reviews_screen.dart';
import 'screens/janitor/my_tasks_screen.dart';
import 'screens/janitor/offline_queue_screen.dart';
import 'screens/settings_screen.dart';

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

final _router = GoRouter(
  initialLocation: '/supervisor/dashboard',
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        return AppShell(child: child);
      },
      routes: [
        GoRoute(
          path: '/supervisor/dashboard',
          pageBuilder: (context, state) => _fadePage(state, const DashboardScreen()),
        ),
        GoRoute(
          path: '/supervisor/tasks',
          pageBuilder: (context, state) => _fadePage(state, const TaskListScreen()),
        ),
        GoRoute(
          path: '/supervisor/create',
          pageBuilder: (context, state) => _fadePage(state, const CreateTaskScreen()),
        ),
        GoRoute(
          path: '/supervisor/reviews',
          pageBuilder: (context, state) => _fadePage(state, const ReviewsScreen()),
        ),
        GoRoute(
          path: '/janitor/tasks',
          pageBuilder: (context, state) => _fadePage(state, const MyTasksScreen()),
        ),
        GoRoute(
          path: '/janitor/queue',
          pageBuilder: (context, state) => _fadePage(state, const OfflineQueueScreen()),
        ),
        GoRoute(
          path: '/settings',
          pageBuilder: (context, state) => _fadePage(state, const SettingsScreen()),
        ),
      ],
    ),
  ],
);

class WHMSApp extends StatelessWidget {
  const WHMSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'WHMS — Woloo Hygiene Management',
      theme: AppTheme.lightTheme,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final role = context.watch<RoleNotifier>().value;
    final currentRoute = GoRouterState.of(context).uri.toString();
    final taskNotifier = context.watch<TaskNotifier>();
    final queueNotifier = context.watch<OfflineQueueNotifier>();
    final connectivity = context.watch<ConnectivityNotifier>();

    final pendingCount = taskNotifier.pendingCount;
    final reviewCount = taskNotifier.reviewCount;
    final queueCount = queueNotifier.pendingCount;
    final isOffline = connectivity.isOffline;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const _PulsingDot(),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'WHMS — Woloo Hygiene Management',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          // Role switcher
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RoleButton(
                  label: 'Supervisor',
                  isActive: role == UserRole.supervisor,
                  onTap: () {
                    context.read<RoleNotifier>().value = UserRole.supervisor;
                    context.go('/supervisor/dashboard');
                  },
                ),
                _RoleButton(
                  label: 'Janitor',
                  isActive: role == UserRole.janitor,
                  onTap: () {
                    context.read<RoleNotifier>().value = UserRole.janitor;
                    context.go('/janitor/tasks');
                  },
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Animated offline banner
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: isOffline
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    color: AppColors.amber100,
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_off, size: 16, color: AppColors.amber500),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'You are offline — submissions are queued',
                            style: TextStyle(
                              color: AppColors.amber500,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (queueCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.amber500,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$queueCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(
        context,
        role,
        currentRoute,
        pendingCount,
        reviewCount,
        queueCount,
        isOffline,
      ),
    );
  }

  Widget _buildBottomNav(
    BuildContext context,
    UserRole role,
    String currentRoute,
    int pendingCount,
    int reviewCount,
    int queueCount,
    bool isOffline,
  ) {
    if (role == UserRole.supervisor) {
      final index = switch (currentRoute) {
        '/supervisor/dashboard' => 0,
        '/supervisor/tasks' => 1,
        '/supervisor/create' => 2,
        '/supervisor/reviews' => 3,
        _ => 0,
      };
      return NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          final routes = [
            '/supervisor/dashboard',
            '/supervisor/tasks',
            '/supervisor/create',
            '/supervisor/reviews',
          ];
          context.go(routes[i]);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              backgroundColor: AppColors.red500,
              child: const Icon(Icons.list_alt_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              backgroundColor: AppColors.red500,
              child: const Icon(Icons.list_alt),
            ),
            label: 'All Tasks',
          ),
          const NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'Create Task',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: reviewCount > 0,
              label: Text('$reviewCount'),
              backgroundColor: AppColors.amber500,
              child: const Icon(Icons.rate_review_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: reviewCount > 0,
              label: Text('$reviewCount'),
              backgroundColor: AppColors.amber500,
              child: const Icon(Icons.rate_review),
            ),
            label: 'Reviews',
          ),
        ],
      );
    } else {
      final index = switch (currentRoute) {
        '/janitor/tasks' => 0,
        '/janitor/queue' => 1,
        _ => 0,
      };
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Network status bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.gray100,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isOffline ? AppColors.red500 : AppColors.green500,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isOffline ? 'Offline' : 'Online',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isOffline ? AppColors.red500 : AppColors.green500,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    context.read<ConnectivityNotifier>().toggleManualOverride();
                  },
                  child: Text(
                    isOffline ? 'Restore Online' : 'Simulate Offline',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.blue500,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) {
              final routes = ['/janitor/tasks', '/janitor/queue'];
              context.go(routes[i]);
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.task_outlined),
                selectedIcon: Icon(Icons.task),
                label: 'My Tasks',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: queueCount > 0,
                  label: Text('$queueCount'),
                  backgroundColor: AppColors.amber500,
                  child: const Icon(Icons.cloud_sync_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: queueCount > 0,
                  label: Text('$queueCount'),
                  backgroundColor: AppColors.amber500,
                  child: const Icon(Icons.cloud_sync),
                ),
                label: 'Offline Queue',
              ),
            ],
          ),
        ],
      );
    }
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: AppColors.green300,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.green300.withValues(alpha: _animation.value * 0.6),
              blurRadius: 6 * _animation.value,
              spreadRadius: 2 * _animation.value,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _RoleButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? AppColors.green800 : Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
