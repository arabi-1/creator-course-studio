import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/studio_ui_components.dart';
import '../dashboard_providers.dart';

/// Shared AppBar notifications bell with live unread badge count.
class NotificationsBellButton extends ConsumerWidget {
  const NotificationsBellButton({
    super.key,
    required this.notificationsRoute,
    this.onHeroSurface = false,
  });

  final String notificationsRoute;
  final bool onHeroSurface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return StudioCircleIconButton(
      icon: Icons.notifications_outlined,
      tooltip: 'Notifications',
      onHeroSurface: onHeroSurface,
      badgeCount: unreadCount,
      onTap: () => context.push(notificationsRoute),
    );
  }
}
