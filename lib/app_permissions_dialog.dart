import 'package:drift/drift.dart' hide Column;
import 'package:flex/access_card.dart';
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/main.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

Future<void> showAppPermissionsDialog(
  BuildContext context, {
  bool required = false,
  Setting? settings,
}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: !required,
    builder: (context) => PopScope(
      canPop: !required,
      child: _AppPermissionsDialog(settings: settings),
    ),
  );
}

class _AppPermissionsDialog extends StatefulWidget {
  final Setting? settings;

  const _AppPermissionsDialog({this.settings});

  @override
  State<_AppPermissionsDialog> createState() => _AppPermissionsDialogState();
}

class _AppPermissionsDialogState extends State<_AppPermissionsDialog> {
  bool _notificationsOk = false;
  bool _batteryExempt = false;
  bool _alarmsOk = false;

  @override
  void initState() {
    super.initState();
    _refreshPermissionStatus();
  }

  Future<void> _refreshPermissionStatus() async {
    final notificationsOk = await Permission.notification.isGranted;
    final batteryExempt = await Permission.ignoreBatteryOptimizations.isGranted;
    final alarmsOk = await Permission.scheduleExactAlarm.isGranted;
    if (!mounted) return;

    setState(() {
      _notificationsOk = notificationsOk;
      _batteryExempt = batteryExempt;
      _alarmsOk = alarmsOk;
    });
  }

  Future<void> _requestNotification() async {
    await db.settings.update().write(
      const SettingsCompanion(notificationPermissionRequested: Value(true)),
    );
    final status = await Permission.notification.request();
    if (status.isPermanentlyDenied) await openAppSettings();
    await _refreshPermissionStatus();
  }

  Future<void> _request(Permission permission) async {
    final status = await permission.request();
    if (status.isPermanentlyDenied) await openAppSettings();
    await _refreshPermissionStatus();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings ?? context.watch<Setting>();
    final needsTimer = settings.restTimers;
    final needsAlerts = settings.notifications || needsTimer;
    final needed = needsAlerts || needsTimer;
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.admin_panel_settings_outlined,
              color: colors.onPrimaryContainer,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.appAccess,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.appAccessDescription,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (needsAlerts)
                AccessCard(
                  icon: Icons.notifications_outlined,
                  title: l10n.notifications,
                  description: needsTimer
                      ? l10n.timerProgressAndRestAlerts
                      : l10n.enabledNotificationsDescription,
                  granted: _notificationsOk,
                  onRequest: _requestNotification,
                ),
              if (needsAlerts && needsTimer) const SizedBox(height: 10),
              if (needsTimer)
                AccessCard(
                  icon: Icons.battery_saver_outlined,
                  title: l10n.backgroundActivity,
                  description: l10n.backgroundActivityDescription,
                  granted: _batteryExempt,
                  onRequest: () =>
                      _request(Permission.ignoreBatteryOptimizations),
                ),
              if (needsTimer) const SizedBox(height: 10),
              if (needsTimer)
                AccessCard(
                  icon: Icons.alarm_outlined,
                  title: l10n.exactAlarms,
                  description: l10n.exactAlarmsDescription,
                  granted: _alarmsOk,
                  onRequest: () => _request(Permission.scheduleExactAlarm),
                ),
              if (!needed)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(l10n.noAdditionalAndroidAccessNeeded),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () async {
              await db.settings.update().write(
                const SettingsCompanion(
                  explainedPermissions: Value(true),
                  notificationPermissionRequested: Value(true),
                ),
              );
              if (!context.mounted) return;
              Navigator.pop(context);
            },
            child: Text(l10n.actionDone),
          ),
        ),
      ],
    );
  }
}
