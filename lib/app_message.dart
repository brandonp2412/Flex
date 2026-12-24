import 'package:flex/main.dart';
import 'package:material_ui/material_ui.dart';

void showAppMessage(String message, {SnackBarAction? action}) =>
    messengerKey.currentState!.showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        duration: const Duration(seconds: 4),
        persist: false,
      ),
    );
