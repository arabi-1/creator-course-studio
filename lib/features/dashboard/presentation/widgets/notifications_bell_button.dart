import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../dashboard_providers.dart';

/// Shared AppBar notifications bell with live unread badge count.
class NotificationsBellButton extends ConsumerWidget {
  const NotificationsBellButton({
    super.key,
    required this.notificationsRoute,
  });

  final String notificationsRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => context.push(notificationsRoute),
      icon: Badge(
        isLabelVisible: unreadCount > 0,
        backgroundColor: AppColors.coral,
        textColor: Colors.white,
        label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
