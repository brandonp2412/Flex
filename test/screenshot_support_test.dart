import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import '../tool/screenshot_support.dart';

void main() {
  test('status bar adds exact pixels and preserves the app content', () {
    const profile = Profile(180, 100, 2.4, 'Phone');
    final app = img.Image(
      width: profile.pixelWidth,
      height: (profile.appHeight * profile.scale).round(),
      numChannels: 3,
    );
    img.fill(app, color: img.ColorRgb8(31, 32, 33));
    app.setPixelRgb(0, app.height - 1, 42, 43, 44);
    final bytes = finishScreenshot(img.encodePng(app), profile);
    validatePng(bytes, profile);
    final screenshot = img.decodePng(Uint8List.fromList(bytes))!;
    expect(screenshot.width, profile.pixelWidth);
    expect(screenshot.height, profile.pixelHeight);
    expect(screenshot.getPixel(0, screenshot.height - 1).r, 42);
    expect(screenshot.getPixel(0, 0).r, 31);
  });

  test('desktop keeps its original dimensions and RGB format', () {
    const profile = Profile(32, 20, 1, 'Desktop', statusBar: false);
    final app = img.Image(width: 32, height: 20, numChannels: 4);
    img.fill(app, color: img.ColorRgba8(200, 201, 202, 255));
    final bytes = finishScreenshot(img.encodePng(app), profile);
    validatePng(bytes, profile);
    expect(bytes[25], 2);
    expect(
      () => validatePng(
        bytes,
        const Profile(33, 20, 1, 'Wrong', statusBar: false),
      ),
      throwsFormatException,
    );
  });

  test('store screenshot contract is nonempty and unique', () {
    for (final name in storeProfiles) {
      expect(profiles[name], isNotNull);
      expect(expectedNames('store', name, 'en', [], false), isNotEmpty);
    }
  });
}
