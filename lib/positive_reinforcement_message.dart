import 'package:drift/drift.dart';
import 'package:flex/app_message.dart';
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/main.dart';
import 'package:flutter/material.dart';

void showPositiveReinforcementMessage(BuildContext context, String message) {
  final database = db;
  showAppMessage(
    message,
    action: SnackBarAction(
      label: context.l10n.turnOffPositiveReinforcement,
      onPressed: () async {
        await database.settings.update().write(
          const SettingsCompanion(notifications: Value(false)),
        );
      },
    ),
  );
}
