import 'package:material_ui/material_ui.dart';
import 'package:fzu_assistant/common/widgets.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';
import 'package:fzu_assistant/router/app_routes.dart';
import 'package:fzu_assistant/service/calendar_sync_service.dart';
import 'package:fzu_assistant/service/course_reminder_service.dart';
import 'package:fzu_assistant/service/windows_background_service.dart';

/// Shared platform feature entries for settings and the welcome guide.
class PlatformSettingsSection extends StatelessWidget {
  const PlatformSettingsSection({super.key});

  static bool get supported =>
      CourseReminderService.androidSupported ||
      WindowsBackgroundService.supported;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final androidSupported = CourseReminderService.androidSupported;
    final windowsSupported = WindowsBackgroundService.supported;

    return SettingsSection.list(
      title: l10n.settingsPlatformSection,
      children: [
        if (androidSupported) ...[
          ChevronListTile(
            leading: const Icon(Icons.sync),
            title: Text(l10n.scheduleSync),
            subtitle: Text(l10n.scheduleSyncDescription),
            onTap: () => context.pushNamed(AppRoutes.scheduleSyncSettings),
          ),
          if (CalendarSyncService.supported)
            ChevronListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text(l10n.calendarSync),
              subtitle: Text(l10n.calendarSyncDescription),
              onTap: () => context.pushNamed(AppRoutes.calendarExport),
            ),
          ChevronListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(l10n.courseReminderSettings),
            subtitle: Text(l10n.courseReminderSettingsSubtitle),
            onTap: () => context.pushNamed(AppRoutes.courseReminderSettings),
          ),
          ChevronListTile(
            leading: const Icon(Icons.timelapse),
            title: Text(l10n.courseLiveUpdates),
            subtitle: Text(l10n.courseLiveUpdatesSubtitle),
            onTap: () => context.pushNamed(AppRoutes.courseLiveUpdates),
          ),
          ChevronListTile(
            leading: const Icon(Icons.widgets_outlined),
            title: Text(l10n.nextCourseWidgetSettings),
            subtitle: Text(l10n.nextCourseWidgetDescription),
            onTap: () => context.pushNamed(AppRoutes.nextCourseWidgetSettings),
          ),
          ChevronListTile(
            leading: const Icon(Icons.admin_panel_settings_outlined),
            title: Text(l10n.permissionManagement),
            subtitle: Text(l10n.permissionManagementSubtitle),
            onTap: () => context.pushNamed(AppRoutes.androidPermissions),
          ),
        ],
        if (windowsSupported) ...[
          ChevronListTile(
            leading: const Icon(Icons.desktop_windows_outlined),
            title: Text(l10n.windowsBackground),
            subtitle: Text(l10n.windowsBackgroundDescription),
            onTap: () => context.pushNamed(AppRoutes.windowsBackground),
          ),
          ChevronListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(l10n.courseReminderSettings),
            subtitle: Text(l10n.courseReminderSettingsSubtitle),
            onTap: () => context.pushNamed(AppRoutes.windowsNotifications),
          ),
          ChevronListTile(
            leading: const Icon(Icons.timelapse),
            title: Text(l10n.courseLiveUpdates),
            subtitle: Text(l10n.courseLiveUpdatesSubtitle),
            onTap: () => context.pushNamed(AppRoutes.windowsCourseLiveUpdates),
          ),
        ],
      ],
    );
  }
}
