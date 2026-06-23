import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/dashboard/views/dashboard_view.dart';
import '../../features/chapters/views/chapters_list_view.dart';
import '../../features/chapters/views/chapter_details_view.dart';
import '../../features/quiz/views/quiz_view.dart';
import '../../features/iex/views/iex_view.dart';
import 'navigation_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/dashboard',
  routes: [
    // Bottom Tab shell layout
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return NavigationShell(navigationShell: navigationShell);
      },
      branches: [
        // Branch 1: Dashboard
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard',
              builder: (context, state) => const DashboardView(),
            ),
          ],
        ),
        // Branch 2: Curriculum / Chapters
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/chapters',
              builder: (context, state) => const ChaptersListView(),
              routes: [
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: _rootNavigatorKey, // Overlay shell
                  builder: (context, state) {
                    final id = state.pathParameters['id'] ?? '';
                    return ChapterDetailsView(chapterId: id);
                  },
                ),
                GoRoute(
                  path: ':id/quiz',
                  parentNavigatorKey: _rootNavigatorKey, // Overlay shell
                  builder: (context, state) {
                    final id = state.pathParameters['id'] ?? '';
                    return QuizView(chapterId: id);
                  },
                ),
              ],
            ),
          ],
        ),
        // Branch 3: iex Terminal
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/iex',
              builder: (context, state) => const IexView(),
            ),
          ],
        ),
      ],
    ),
  ],
);
