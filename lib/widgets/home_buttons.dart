import 'package:flutter/material.dart';

import '../models/calendar_event_store.dart';
import '../models/job_seeker_profile.dart';
import '../views/calendar_page.dart';
import '../views/profile_screen.dart';

class HomeButtons {
  const HomeButtons({
    required this.eventStore,
    required this.profileStore,
    required this.onLogout,
    required this.isDarkMode,
    required this.onDarkModeChanged,
  });

  final CalendarEventStore eventStore;
  final JobSeekerProfileStore profileStore;
  final VoidCallback onLogout;
  final bool isDarkMode;
  final ValueChanged<bool> onDarkModeChanged;

  Widget calendar(BuildContext context) {
    return _build(
      context,
      tooltip: 'Calendar',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => CalendarPage(eventStore: eventStore),
          ),
        );
      },
      icon: Icons.calendar_month,
    );
  }

  Widget profile(BuildContext context) {
    return _build(
      context,
      tooltip: 'Profile',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => ProfileScreen(
              profileStore: profileStore,
              isDarkMode: isDarkMode,
              onDarkModeChanged: onDarkModeChanged,
            ),
          ),
        );
      },
      icon: Icons.person_outline,
    );
  }

  Widget logout(BuildContext context) {
    return _build(
      context,
      tooltip: 'Log out',
      onPressed: () => _confirmLogout(context),
      icon: Icons.logout,
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Calendar events and profile details from this session will be cleared.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (!context.mounted || confirmed != true) return;

    onLogout();
  }

  Widget _build(
    BuildContext context, {
    required String tooltip,
    required VoidCallback onPressed,
    required IconData icon,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      shape: const CircleBorder(),
      color: colors.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }
}
