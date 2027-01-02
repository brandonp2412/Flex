import 'dart:convert';

import 'package:flex/l10n/generated/app_localizations.dart';
import 'package:flex/settings/whats_new.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(this.assets);

  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(assets[key]!));
    return ByteData.sublistView(bytes);
  }
}

Future<String> _latestChangelogPath() async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final changelogPaths =
      manifest
          .listAssets()
          .where(
            (asset) =>
                asset.startsWith('assets/changelogs/') &&
                asset.endsWith('.txt'),
          )
          .toList()
        ..sort((a, b) {
          final aTimestamp = int.parse(a.split('/').last.split('.').first);
          final bTimestamp = int.parse(b.split('/').last.split('.').first);
          return bTimestamp.compareTo(aTimestamp);
        });
  expect(changelogPaths, isNotEmpty);
  return changelogPaths.first;
}

void main() {
  testWidgets('WhatsNew renders bundled English changelogs', (tester) async {
    final latestPath = await _latestChangelogPath();
    final latestContent = await rootBundle.loadString(latestPath);

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WhatsNew(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("What's new?"), findsOneWidget);
    expect(find.text(latestContent), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test(
    'localized changelog loader selects the active language catalog',
    () async {
      const cases = {
        'de': 'Lokalisierter Eintrag',
        'bn': 'স্থানীয়কৃত এন্ট্রি',
        'ur': 'مقامی ترجمہ شدہ اندراج',
        'ms': 'Entri setempat',
      };
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);

      for (final MapEntry(key: language, value: translated) in cases.entries) {
        final path = 'assets/changelogs/l10n/$language.json';
        final bundle = _MemoryAssetBundle({path: '{"123": "$translated"}'});
        final localized = await loadLocalizedChangelogCatalog(bundle, {
          path,
        }, Locale(language));

        expect(localized, {'123': translated}, reason: language);
        expect(manifest.listAssets(), contains(path), reason: language);
      }
    },
  );

  test('localized changelog loader distinguishes Chinese regions', () async {
    const simplifiedPath = 'assets/changelogs/l10n/zh_CN.json';
    const traditionalPath = 'assets/changelogs/l10n/zh_TW.json';
    final bundle = _MemoryAssetBundle({
      simplifiedPath: '{"123": "简体"}',
      traditionalPath: '{"123": "繁體"}',
    });

    final simplified = await loadLocalizedChangelogCatalog(bundle, const {
      simplifiedPath,
      traditionalPath,
    }, const Locale('zh', 'CN'));
    final traditional = await loadLocalizedChangelogCatalog(bundle, const {
      simplifiedPath,
      traditionalPath,
    }, const Locale('zh', 'TW'));

    expect(simplified, {'123': '简体'});
    expect(traditional, {'123': '繁體'});
  });
}
