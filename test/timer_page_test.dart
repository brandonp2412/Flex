import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flex/timer/timer_page.dart';
import 'package:flex/timer/timer_state.dart';
import 'package:flex/timer/timer_progress_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_app.dart';

class RecordingExpiryTimer extends TimerState {
  final expiredTitles = <String?>[];

  @override
  Future<void> notify(
    String? title,
    String? alarmSound,
    bool enableSound,
    bool keepRinging,
  ) async {
    expiredTitles.add(title);
  }
}

void main() {
  testWidgets('stopwatch circle fills over five minutes and stays full', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();

    for (final seconds in [0, 75, 150, 300, 360]) {
      await harness.pump(
        tester,
        Scaffold(
          body: StopwatchProgressIndicator(
            startedAt: null,
            accumulated: Duration(seconds: seconds),
            isRunning: false,
            timerState: harness.timerState,
            onRestart: () {},
          ),
        ),
      );

      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .value,
        (seconds / 300).clamp(0.0, 1.0),
      );
    }
    expect(find.text('06:00'), findsOneWidget);
    harness.timerState.dispose();
  });

  testWidgets('extending a timer retains remaining duration and title', (
    tester,
  ) async {
    final timer = RecordingExpiryTimer();
    final harness = await FlexTestHarness.create(timerState: timer);
    final settings = await harness.database.settings.select().getSingle();
    await timer.startTimer(
      'Bench',
      const Duration(minutes: 2),
      '',
      false,
      false,
    );
    await timer.addOneMinute(settings);
    expect(timer.timer.total, const Duration(minutes: 3));
    await tester.pump(const Duration(seconds: 65));
    expect(timer.timer.isRunning(), isTrue);
    expect(timer.expiredTitles, isEmpty);
    await tester.pump(const Duration(seconds: 120));
    expect(timer.timer.isRunning(), isFalse);
    expect(timer.expiredTitles, ['Bench']);
    await timer.addOneMinute(settings);
    expect(timer.timer.total, const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 65));
    expect(timer.expiredTitles, ['Bench', null]);
    timer.dispose();
  });

  testWidgets('Timer state resets after manual stop', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final timerState = harness.timerState;

    await timerState.startTimer(
      'Test Timer',
      const Duration(seconds: 10),
      '',
      false,
      true,
    );
    await tester.pump();

    expect(timerState.timer.isRunning(), isTrue);

    await tester.pump(const Duration(seconds: 2));

    await timerState.stopTimer();
    await tester.pump();

    expect(timerState.timer.isRunning(), isFalse);

    await timerState.startTimer(
      'Test Timer 2',
      const Duration(seconds: 10),
      '',
      false,
      true,
    );
    await tester.pump();

    expect(timerState.timer.isRunning(), isTrue);
    final remaining = timerState.timer.getRemaining();
    expect(remaining.compareTo(Duration.zero), greaterThanOrEqualTo(0));
    expect(
      remaining.compareTo(const Duration(seconds: 10)),
      lessThanOrEqualTo(0),
    );

    await timerState.stopTimer();
    timerState.dispose();
  });

  testWidgets('TimerPage displays stop button when timer is running', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final timerState = harness.timerState;

    await harness.pump(tester, const TimerPage());

    expect(find.text('Stop'), findsNothing);

    await timerState.startTimer(
      'Test Timer',
      const Duration(seconds: 10),
      '',
      false,
      true,
    );
    await tester.pump();

    expect(find.text('Stop'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();

    expect(find.text('Stop'), findsNothing);

    timerState.dispose();
  });

  testWidgets('Timer and stopwatch keep the same text size', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final timerState = harness.timerState;

    await harness.pump(
      tester,
      Scaffold(
        body: StopwatchProgressIndicator(
          startedAt: null,
          accumulated: const Duration(
            minutes: 1,
            seconds: 2,
            milliseconds: 345,
          ),
          isRunning: false,
          timerState: timerState,
          onRestart: () {},
        ),
      ),
    );

    final stopwatchTime = tester.widget<Text>(find.text('01:02'));
    final stopwatchMilliseconds = tester.widget<Text>(find.text('.345'));

    expect(
      stopwatchMilliseconds.style!.fontSize,
      lessThan(stopwatchTime.style!.fontSize!),
    );
    expect(
      stopwatchMilliseconds.style!.color!.a,
      lessThan(stopwatchTime.style!.color!.a),
    );

    await timerState.startTimer(
      'Test Timer',
      const Duration(seconds: 10),
      '',
      false,
      true,
    );
    await harness.pump(
      tester,
      const Scaffold(body: TimerCircularProgressIndicator()),
    );
    await tester.pump(const Duration(milliseconds: 16));

    final timerTimeFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          RegExp(r'^\d{2}:\d{2}$').hasMatch(widget.data ?? ''),
    );
    final timerMillisecondsFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Text && RegExp(r'^\.\d{3}$').hasMatch(widget.data ?? ''),
    );

    expect(timerTimeFinder, findsOneWidget);
    expect(timerMillisecondsFinder, findsOneWidget);

    final timerTime = tester.widget<Text>(timerTimeFinder);
    final timerMilliseconds = tester.widget<Text>(timerMillisecondsFinder);

    expect(timerTime.style!.fontSize, stopwatchTime.style!.fontSize);
    expect(
      timerMilliseconds.style!.fontSize,
      stopwatchMilliseconds.style!.fontSize,
    );
    expect(
      timerMilliseconds.style!.fontSize,
      lessThan(timerTime.style!.fontSize!),
    );
    expect(
      timerMilliseconds.style!.color!.a,
      lessThan(timerTime.style!.color!.a),
    );

    await timerState.stopTimer();
    timerState.dispose();
  });

  testWidgets('desktop timer circle clears the app bar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await FlexTestHarness.create();
    final timerState = harness.timerState;

    await harness.pump(tester, const TimerPage());
    await timerState.startTimer(
      'Test Timer',
      const Duration(seconds: 10),
      '',
      false,
      true,
    );
    await tester.pump();

    final appBarRect = tester.getRect(find.byType(AppBar));
    final circleRect = tester.getRect(find.byType(CircularProgressIndicator));

    expect(circleRect.top - appBarRect.bottom, greaterThanOrEqualTo(24));

    await timerState.stopTimer();
    timerState.dispose();
  });

  testWidgets('desktop timer actions stack below +1 minute', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await FlexTestHarness.create();
    final timerState = harness.timerState;

    await harness.pump(tester, const TimerPage());

    final addMinute = find.widgetWithText(TextButton, '+1 minute');
    final startStopwatch = find.widgetWithText(FilledButton, 'Start stopwatch');

    expect(addMinute, findsOneWidget);
    expect(startStopwatch, findsOneWidget);
    expect(
      tester.getCenter(startStopwatch).dx,
      closeTo(tester.getCenter(addMinute).dx, 1),
    );
    expect(
      tester.getTopLeft(startStopwatch).dy,
      greaterThan(tester.getBottomLeft(addMinute).dy),
    );

    await timerState.startTimer(
      'Test Timer',
      const Duration(seconds: 10),
      '',
      false,
      true,
    );
    await tester.pump();

    final stopTimer = find.widgetWithText(FilledButton, 'Stop timer');
    expect(stopTimer, findsOneWidget);
    expect(
      tester.getCenter(stopTimer).dx,
      closeTo(tester.getCenter(addMinute).dx, 1),
    );
    expect(
      tester.getTopLeft(stopTimer).dy,
      greaterThan(tester.getBottomLeft(addMinute).dy),
    );

    await timerState.stopTimer();
    timerState.dispose();
  });

  testWidgets('timer circle stays fixed when a rest timer starts', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final timerState = harness.timerState;

    await harness.pump(tester, const TimerPage());

    final idleCircle = find.byKey(const ValueKey('stopwatch-ring'));
    expect(idleCircle, findsOneWidget);
    final idleRect = tester.getRect(idleCircle);

    await timerState.startTimer(
      'Test Timer',
      const Duration(seconds: 10),
      '',
      false,
      true,
    );
    await tester.pump();

    final runningCircle = find.byType(CircularProgressIndicator);
    expect(runningCircle, findsOneWidget);
    final runningRect = tester.getRect(runningCircle);

    expect(runningRect, idleRect);

    await timerState.stopTimer();
    timerState.dispose();
  });

  testWidgets('stopwatch circle stays fixed across start and pause', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final timerState = harness.timerState;

    await harness.pump(tester, const TimerPage());

    final circleFinder = find.byKey(const ValueKey('stopwatch-ring'));
    expect(circleFinder, findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .value,
      0,
    );
    final idleRect = tester.getRect(circleFinder);
    final timeFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          RegExp(r'^\d{2}:\d{2}$').hasMatch(widget.data ?? ''),
    );
    final millisFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Text && RegExp(r'^\.\d{3}$').hasMatch(widget.data ?? ''),
    );
    final idleTimeRect = tester.getRect(timeFinder);
    final idleMillisRect = tester.getRect(millisFinder);

    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 50));
    final runningRect = tester.getRect(circleFinder);
    final runningTimeRect = tester.getRect(timeFinder);
    final runningMillisRect = tester.getRect(millisFinder);

    await tester.tap(find.text('Pause'));
    await tester.pump(const Duration(milliseconds: 50));
    final pausedRect = tester.getRect(circleFinder);
    final pausedTimeRect = tester.getRect(timeFinder);
    final pausedMillisRect = tester.getRect(millisFinder);

    expect(runningRect, idleRect);
    expect(pausedRect, idleRect);
    expect(runningTimeRect, idleTimeRect);
    expect(pausedTimeRect, idleTimeRect);
    expect(runningMillisRect, idleMillisRect);
    expect(pausedMillisRect, idleMillisRect);

    timerState.dispose();
  });
}
