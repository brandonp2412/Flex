import 'dart:io';
import 'dart:convert';
import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver_extended.dart';
import 'package:path/path.dart' as p;
import '../tool/screenshot_support.dart';

Future<void> main() async {
  final env = Platform.environment;
  final profile = env['SCREENSHOT_CAMERA'] == 'true'
      ? const Profile(1200, 900, 1, 'Phone')
      : profiles[env['SCREENSHOT_PROFILE']]!;
  final expected = (jsonDecode(env['SCREENSHOT_EXPECTED']!) as List)
      .cast<String>()
      .toSet();
  final output = Directory(env['SCREENSHOT_OUTPUT']!)
    ..createSync(recursive: true);
  final driver = await FlutterDriver.connect(
    logCommunicationToFile: false,
    timeout: const Duration(seconds: 60),
  );
  final captured = <String>{};
  await integrationDriver(
    driver: driver,
    onScreenshot: (name, bytes, [_]) async {
      final fileName = '$name.png';
      if (!expected.contains(fileName) || !captured.add(fileName)) {
        return false;
      }
      await File(
        p.join(output.path, fileName),
      ).writeAsBytes(finishScreenshot(bytes, profile));
      return true;
    },
    responseDataCallback: (_) async {
      if (captured.length != expected.length) {
        throw StateError(
          'Missing screenshots: ${expected.difference(captured)}',
        );
      }
    },
  );
}
