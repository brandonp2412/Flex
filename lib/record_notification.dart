import 'package:drift/drift.dart';
import 'package:flex/app_message.dart';
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/main.dart';
import 'package:material_ui/material_ui.dart';

void showRecordNotification(BuildContext context) {
  final database = db;
  showAppMessage(
    context.l10n.newPersonalRecord,
    action: SnackBarAction(
      label: context.l10n.turnOffRecordNotifications,
      onPressed: () async {
        await database.settings.update().write(
          const SettingsCompanion(notifications: Value(false)),
        );
      },
    ),
  );
}
