import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf_io.dart' as shelf;
import 'package:shelf_static/shelf_static.dart';
import 'package:webdriver/async_io.dart' as wd;
import 'screenshot_support.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('web', defaultsTo: 'build/web')
    ..addOption('output', mandatory: true)
    ..addOption('chromedriver', defaultsTo: 'chromedriver')
    ..addOption('chrome-binary')
    ..addOption('jobs', defaultsTo: '4')
    ..addMultiOption('profiles', allowed: profiles.keys)
    ..addOption('gallery')
    ..addFlag('gallery-only', negatable: false)
    ..addFlag('full', negatable: false)
    ..addMultiOption('themes', allowed: ['store', ...themes.keys]);
  final args = parser.parse(arguments);
  final output = Directory(args.option('output')!);
  final gallery = args.option('gallery');
  final selectedThemes = switch (true) {
    _ when args.multiOption('themes').isNotEmpty => args.multiOption('themes'),
    _ => args.flag('full') ? themes.keys.toList() : ['store'],
  };
  final selectedProfiles = switch (true) {
    _ when args.rest.isNotEmpty => args.rest,
    _ => switch (true) {
      _ when args.multiOption('profiles').isNotEmpty => args.multiOption(
        'profiles',
      ),
      _ =>
        (args.flag('full') || args.flag('gallery-only'))
            ? profiles.keys.toList()
            : storeProfiles,
    },
  };
  if (selectedProfiles.any((name) => !profiles.containsKey(name))) {
    throw ArgumentError('Unknown profile');
  }

  if (!args.flag('gallery-only')) {
    final web = Directory(args.option('web')!);
    if (!File(p.join(web.path, 'main.dart.js')).existsSync()) {
      throw StateError('Build integration_test/screenshot_test.dart first.');
    }
    final server = await shelf.serve(
      createStaticHandler(web.path, defaultDocument: 'index.html'),
      InternetAddress.loopbackIPv4,
      0,
    );
    final portSocket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = portSocket.port;
    await portSocket.close();
    final driver = await Process.start(
      args.option('chromedriver')!,
      ['--port=$port'],
      environment: {'TZ': 'UTC'},
    );
    unawaited(driver.stdout.drain<void>());
    unawaited(driver.stderr.drain<void>());
    final uri = Uri.parse('http://127.0.0.1:$port/');
    try {
      final client = HttpClient();
      try {
        for (var i = 0; ; i++) {
          try {
            final response = await (await client.getUrl(
              uri.resolve('status'),
            )).close();
            if (response.statusCode == 200) {
              await response.drain<void>();
              break;
            }
            await response.drain<void>();
          } on SocketException {
            if (i >= 50) rethrow;
          }
          if (i >= 50) throw StateError('ChromeDriver not ready');
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      } finally {
        client.close(force: true);
      }
      final tasks = [
        for (final theme in selectedThemes)
          for (final profile in selectedProfiles) (theme, profile),
      ];
      final jobs = int.parse(args.option('jobs')!);
      if (jobs < 1) throw ArgumentError('jobs must be positive');
      final staged = await Directory.systemTemp.createTemp(
        'flutter-screenshots-',
      );
      try {
        Future<void> worker() async {
          while (tasks.isNotEmpty) {
            final (theme, name) = tasks.removeAt(0);
            final profile = profiles[name]!;
            final expected = expectedNames(theme);
            final session = await wd.createDriver(
              uri: uri,
              desired: {
                'browserName': 'chrome',
                'goog:loggingPrefs': {'browser': 'ALL'},
                'goog:chromeOptions': {
                  if (args.option('chrome-binary') case final String binary)
                    'binary': binary,
                  'args': [
                    '--headless',
                    '--class=hidden',
                    '--no-sandbox',
                    '--disable-dev-shm-usage',
                    '--lang=en-US',
                    '--force-prefers-reduced-motion',
                  ],
                  'mobileEmulation': {
                    'deviceMetrics': {
                      'width': profile.width,
                      'height': profile.appHeight,
                      'pixelRatio': profile.scale,
                      'mobile': name == 'phoneScreenshots',
                      'touch': name == 'phoneScreenshots',
                    },
                    if (name == 'phoneScreenshots')
                      'userAgent':
                          'Mozilla/5.0 (Linux; Android 15; Pixel 6) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
                  },
                },
              },
            );
            await session.postRequest('goog/cdp/execute', {
              'cmd': 'Page.addScriptToEvaluateOnNewDocument',
              'params': {
                'source':
                    "(()=>{const RealDate=Date;const fixed=RealDate.parse('2026-11-26T23:00:00Z');function FixedDate(...args){if(!new.target)return new RealDate(fixed).toString();return new RealDate(...(args.length?args:[fixed]))}Object.setPrototypeOf(FixedDate,RealDate);FixedDate.prototype=RealDate.prototype;FixedDate.now=()=>fixed;globalThis.Date=FixedDate})()",
              },
            });
            final target = captureDirectory(staged, theme, name);
            await target.create(recursive: true);
            try {
              final url = Uri.http(
                '127.0.0.1:${server.port}',
                '/',
                theme == 'store' ? null : {'gallery': 'full', 'theme': theme},
              );
              final process = await Process.start(
                Platform.resolvedExecutable,
                ['test_driver/screenshot_test.dart'],
                environment: {
                  'FLUTTER_WEB_TEST': 'true',
                  'VM_SERVICE_URL': url.toString(),
                  'DRIVER_SESSION_ID': session.id,
                  'DRIVER_SESSION_URI': session.uri.toString(),
                  'DRIVER_SESSION_SPEC': session.spec.toString(),
                  'DRIVER_SESSION_CAPABILITIES': jsonEncode(
                    session.capabilities,
                  ),
                  'SUPPORT_TIMELINE_ACTION': 'false',
                  'ANDROID_CHROME_ON_EMULATOR': 'false',
                  'SCREENSHOT_PROFILE': name,
                  'SCREENSHOT_THEME': theme,
                  'SCREENSHOT_OUTPUT': target.path,
                  'SCREENSHOT_EXPECTED': jsonEncode(expected.toList()),
                  'TZ': 'UTC',
                },
              );
              final stdoutFuture = process.stdout
                  .transform(utf8.decoder)
                  .forEach(stdout.write);
              final stderrFuture = process.stderr
                  .transform(utf8.decoder)
                  .forEach(stderr.write);
              final result = await process.exitCode.timeout(
                const Duration(minutes: 12),
                onTimeout: () {
                  process.kill();
                  throw StateError('$theme/$name timed out');
                },
              );
              await Future.wait([stdoutFuture, stderrFuture]);
              if (result != 0) {
                throw StateError('$theme/$name failed ($result)');
              }
              final browserLogs = await session.logs
                  .get(wd.LogType.browser)
                  .toList();
              final jsErrors = browserLogs.where(
                (entry) =>
                    entry.level == wd.LogLevel.severe &&
                    (entry.message ?? '').contains('Uncaught'),
              );
              if (jsErrors.isNotEmpty) {
                throw StateError('$theme/$name browser errors: $jsErrors');
              }
              final actual = target
                  .listSync()
                  .whereType<File>()
                  .map((f) => p.basename(f.path))
                  .toSet();
              if (actual.length != expected.length ||
                  !actual.containsAll(expected)) {
                throw StateError(
                  '$theme/$name: unexpected screenshots $actual',
                );
              }
              for (final file in target.listSync().whereType<File>()) {
                validatePng(file.readAsBytesSync(), profile);
              }
              stdout.writeln(
                '$theme/$name: ${actual.length} screenshots passed',
              );
            } catch (_) {
              try {
                await Directory(
                  p.join(output.path, 'failed', theme, name),
                ).create(recursive: true);
                for (final file in target.listSync().whereType<File>()) {
                  await file.copy(
                    p.join(
                      output.path,
                      'failed',
                      theme,
                      name,
                      p.basename(file.path),
                    ),
                  );
                }
                await File(
                  p.join(output.path, '$theme-$name-debug.png'),
                ).writeAsBytes(await session.captureScreenshotAsList());
              } catch (_) {}
              rethrow;
            } finally {
              try {
                await session.quit();
              } catch (_) {}
            }
          }
        }

        await Future.wait(List.generate(jobs, (_) => worker()));
        for (final theme in selectedThemes) {
          for (final name in selectedProfiles) {
            final destination = captureDirectory(output, theme, name);
            await destination.create(recursive: true);
            for (final file in captureDirectory(
              staged,
              theme,
              name,
            ).listSync().whereType<File>()) {
              await file.copy(p.join(destination.path, p.basename(file.path)));
            }
          }
        }
      } finally {
        await staged.delete(recursive: true);
      }
    } finally {
      driver.kill();
      await driver.exitCode;
      await server.close(force: true);
    }
  }
  if (gallery != null) buildGallery(output, Directory(gallery));
}
