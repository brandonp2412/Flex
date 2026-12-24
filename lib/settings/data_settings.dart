import 'package:flex/settings/setting_toggle.dart';
import 'package:flex/settings/settings_section.dart';
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flex/app_permissions_dialog.dart';
import 'package:flex/database/database.dart';
import 'package:flex/delete_records_button.dart';
import 'package:flex/export_data.dart';
import 'package:flex/import_data.dart';
import 'package:flex/l10n/generated/app_localizations.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/main.dart';
import 'package:flex/settings/backup_archive.dart';
import 'package:flex/storage/app_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

Future<void> notifyAutomaticBackupEnabled(AppLocalizations l10n) async {
  if (kIsWeb) return;

  if (Platform.isAndroid || Platform.isIOS) {
    final permission = await Permission.notification.request();
    if (!permission.isGranted) return;
  }

  const darwin = DarwinInitializationSettings();
  const android = AndroidInitializationSettings(
    '@drawable/baseline_arrow_downward_24',
  );
  final linux = LinuxInitializationSettings(
    defaultActionName: l10n.openNotification,
  );
  final init = InitializationSettings(
    android: android,
    iOS: darwin,
    macOS: darwin,
    linux: linux,
  );
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(settings: init);
  await plugin.show(
    id: 4,
    title: l10n.automaticBackupsEnabled,
    body: l10n.automaticBackupNotificationBody,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'backup-settings',
        l10n.backupSettingsChannel,
        channelDescription: l10n.backupSettingsChannelDescription,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
      linux: LinuxNotificationDetails(),
    ),
  );
}

Future<void> tapBackup(bool value, AppLocalizations l10n) async {
  if (kIsWeb || !Platform.isAndroid) return;

  if (!value) {
    await db.settings.update().write(
      const SettingsCompanion(automaticBackups: Value(false)),
    );
    return;
  }

  try {
    final selectedPath = await androidChannel.invokeMethod<String>('pick');
    if (selectedPath == null) return;

    await db.settings.update().write(
      const SettingsCompanion(automaticBackups: Value(true)),
    );
    await notifyAutomaticBackupEnabled(l10n);
  } catch (_) {
    await db.settings.update().write(
      const SettingsCompanion(automaticBackups: Value(false)),
    );
    rethrow;
  }
}

List<SettingsSection> getDataSettings(
  String term,
  Setting settings,
  BuildContext context,
) {
  final l10n = context.l10n;
  bool matches(Iterable<String> values) => settingMatches(term, values);
  return [
    SettingsSection(
      children: [
        if (matches([
              l10n.automaticBackup,
              l10n.automaticBackupNotificationBody,
            ]) &&
            !kIsWeb &&
            Platform.isAndroid)
          ListTile(
            key: const Key('automaticBackupTile'),
            title: Text(l10n.automaticBackup, textAlign: TextAlign.start),
            leading: settings.automaticBackups
                ? const Icon(Icons.timer)
                : const Icon(Icons.timer_outlined),
            onTap: () => tapBackup(!settings.automaticBackups, l10n),
            trailing: Switch(
              key: const Key('automaticBackupSwitch'),
              value: settings.automaticBackups,
              onChanged: (value) => tapBackup(value, l10n),
            ),
          ),
        if (matches([l10n.appPermissions, l10n.appPermissionsDescription]) &&
            !kIsWeb &&
            Platform.isAndroid)
          ListTile(
            title: Text(l10n.appPermissions, textAlign: TextAlign.start),
            subtitle: Text(
              l10n.appPermissionsDescription,
              textAlign: TextAlign.start,
            ),
            leading: const Icon(Icons.admin_panel_settings_outlined),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showAppPermissionsDialog(context),
          ),
        if (matches([l10n.shareDatabase]) && !kIsWeb && !Platform.isLinux)
          ListTile(
            onTap: () async {
              final workDir = await (await getTemporaryDirectory()).createTemp(
                'flex-share-',
              );
              try {
                final archive = await createBackupArchive(
                  databasePath: (await getDatabaseFile()).path,
                  workingDirectory: workDir,
                );
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(archive.path, mimeType: 'application/zip')],
                  ),
                );
              } finally {
                await workDir.delete(recursive: true);
              }
            },
            title: Text(l10n.shareDatabase),
            leading: const Icon(Icons.share),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
      ],
    ),
    SettingsSection(
      children: [
        if (matches([l10n.exportData, 'manual backup'])) const ExportData(),
        if (matches([l10n.importData, 'restore'])) ImportData(ctx: context),
      ],
    ),
    SettingsSection(
      children: [
        if (matches([l10n.deleteRecords])) DeleteRecordsButton(ctx: context),
      ],
    ),
  ];
}
