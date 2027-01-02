import 'package:flex/graph/flex_line_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:line_chart/line_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_app.dart';

void main() {
  test('line graph snaps axes to readable tick boundaries', () {
    final bounds = calculateLineChartYAxis(
      points: const [LineChartPoint(0, 10), LineChartPoint(1, 20)],
    );

    expect(bounds.$1, 7.5);
    expect(bounds.$2, 22.5);

    final positive = calculateLineChartYAxis(
      points: const [LineChartPoint(0, 0.2), LineChartPoint(1, 40.8)],
    );
    expect(positive.$1, 0);
    expect(positive.$2, 50);
  });

  test('x-axis labels preserve both edges while thinning the middle', () {
    expect(
      selectXAxisLabelIndices(
        const [0, 50, 100, 150, 200, 250],
        const [40, 40, 40, 40, 40, 40],
        12,
      ),
      [0, 3, 5],
    );
  });

  test('x-axis interior labels are balanced across the available width', () {
    expect(
      selectXAxisLabelIndices(
        const [0, 50, 100, 150, 200, 250, 300, 350, 400, 450],
        const [40, 40, 40, 40, 40, 40, 40, 40, 40, 40],
        12,
      ),
      [0, 2, 5, 7, 9],
    );
  });

  test('x-axis label count expands when more labels fit', () {
    expect(
      selectXAxisLabelIndices(
        const [0, 70, 140, 210, 280],
        const [30, 30, 30, 30, 30],
        12,
      ),
      [0, 1, 2, 3, 4],
    );
  });

  test('x-axis labels support unordered centers', () {
    expect(
      selectXAxisLabelIndices(const [200, 0, 100], const [20, 20, 20], 5),
      [0, 1, 2],
    );
  });

  test('trend line fits least squares through the points', () {
    final trend = linearTrendLine(const [
      LineChartPoint(0, 0),
      LineChartPoint(1, 2),
      LineChartPoint(2, 4),
    ]);

    expect(trend.length, 2);
    expect(trend.first.y, closeTo(0, 1e-9));
    expect(trend.last.y, closeTo(4, 1e-9));
  });

  for (final brightness in Brightness.values) {
    testWidgets('tooltip follows the ${brightness.name} theme', (tester) async {
      final harness = await FlexTestHarness.create();
      await harness.pump(
        tester,
        Theme(
          data: ThemeData(brightness: brightness),
          child: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: FlexLineChart(
                points: const [LineChartPoint(0, 10), LineChartPoint(1, 20)],
                tooltipText: (index) => 'Point $index',
              ),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(FlexLineChart)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.byType(FlexLineChart),
        paints..rrect(
          color: ThemeData(
            brightness: brightness,
          ).colorScheme.surfaceContainerHighest,
        ),
      );
      await gesture.up();
      await tester.pump();
    });
  }

  test('tooltip floats above the selected dot', () {
    expect(tooltipTopForMarks(const [100], rowCount: 1), 56);
    expect(tooltipTopForMarks(const [140, 90], rowCount: 2), 30);
  });

  testWidgets('dark Material theme supplies dark Drafter colors to the chart', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();

    await harness.pump(
      tester,
      Theme(
        data: ThemeData.dark(),
        child: Scaffold(
          body: SizedBox(
            width: 300,
            height: 200,
            child: FlexLineChart(
              points: const [LineChartPoint(0, 10), LineChartPoint(1, 20)],
              showTrendLine: false,
              tooltipText: (_) => '',
            ),
          ),
        ),
      ),
    );

    final drafterTheme = tester.widget<DrafterTheme>(
      find.descendant(
        of: find.byType(FlexLineChart),
        matching: find.byType(DrafterTheme),
      ),
    );

    expect(drafterTheme.colors, DrafterThemeColors.dark);

    final chartCanvas = tester.widget<ChartCanvas>(
      find.descendant(
        of: find.byType(FlexLineChart),
        matching: find.byType(ChartCanvas),
      ),
    );
    final renderer = chartCanvas.renderer as dynamic;
    expect(renderer.axisLabelColor, ThemeData.dark().colorScheme.onSurface);
  });

  testWidgets('trend line is drawn as a dashed secondary series', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.pump(
      tester,
      Scaffold(
        body: SizedBox(
          width: 300,
          height: 200,
          child: FlexLineChart(
            points: const [
              LineChartPoint(0, 10),
              LineChartPoint(1, 20),
              LineChartPoint(2, 30),
            ],
            hideBottom: true,
            hideLeft: true,
            tooltipText: (_) => '',
          ),
        ),
      ),
    );

    final chartCanvas = tester.widget<ChartCanvas>(
      find.descendant(
        of: find.byType(FlexLineChart),
        matching: find.byType(ChartCanvas),
      ),
    );
    final renderer = chartCanvas.renderer as LineChartRenderer;
    expect(renderer.series.length, 2);
    expect(renderer.series.first.dashed, isFalse);
    expect(renderer.series.last.dashed, isTrue);
    expect(renderer.series.last.strokeWidth, 2);
  });

  testWidgets('touch anywhere vertically activates nearest time-based point', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final tooltipIndexes = <int>[];
    final selectedIndexes = <int>[];

    await harness.pump(
      tester,
      Scaffold(
        body: SizedBox(
          width: 300,
          height: 200,
          child: FlexLineChart(
            points: const [
              LineChartPoint(1000, 10, column: 0),
              LineChartPoint(4000, 20, column: 1),
              LineChartPoint(10000, 15, column: 2),
            ],
            showTrendLine: false,
            hideBottom: true,
            hideLeft: true,
            timeBasedXAxis: true,
            tooltipText: (index) {
              tooltipIndexes.add(index);
              return 'Point $index';
            },
            onPointSelected: selectedIndexes.add,
          ),
        ),
      ),
    );

    final finder = find.byType(FlexLineChart);
    final topLeft = tester.getTopLeft(finder);

    final gesture = await tester.startGesture(topLeft + const Offset(103, 180));
    await tester.pump();

    expect(tooltipIndexes, contains(1));
    expect(selectedIndexes, contains(1));

    await gesture.up();
    await tester.pump();
  });

  testWidgets('tooltip stays active when selection rebuilds its parent', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final tooltipIndexes = <int>[];

    await harness.pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: SizedBox(
            width: 300,
            height: 200,
            child: FlexLineChart(
              points: const [
                LineChartPoint(0, 10, column: 0),
                LineChartPoint(1, 20, column: 1),
                LineChartPoint(2, 15, column: 2),
              ],
              showTrendLine: false,
              hideBottom: true,
              hideLeft: true,
              tooltipText: (index) {
                tooltipIndexes.add(index);
                return 'Point $index';
              },
              onPointSelected: (_) => setState(() {}),
            ),
          ),
        ),
      ),
    );

    final finder = find.byType(FlexLineChart);
    final topLeft = tester.getTopLeft(finder);
    tooltipIndexes.clear();

    final gesture = await tester.startGesture(topLeft + const Offset(150, 180));
    await tester.pump();

    expect(tooltipIndexes, contains(1));

    await gesture.up();
    await tester.pump();
  });

  testWidgets('horizontal drag scrubs the tooltip across columns', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final tooltipIndexes = <int>[];

    await harness.pump(
      tester,
      Scaffold(
        body: SizedBox(
          width: 300,
          height: 200,
          child: FlexLineChart(
            points: const [
              LineChartPoint(0, 10, column: 0),
              LineChartPoint(1, 20, column: 1),
              LineChartPoint(2, 15, column: 2),
              LineChartPoint(3, 25, column: 3),
            ],
            showTrendLine: false,
            hideBottom: true,
            hideLeft: true,
            tooltipText: (index) {
              tooltipIndexes.add(index);
              return 'Point $index';
            },
          ),
        ),
      ),
    );

    final finder = find.byType(FlexLineChart);
    final topLeft = tester.getTopLeft(finder);
    final gesture = await tester.startGesture(topLeft + const Offset(16, 180));
    await tester.pump();

    tooltipIndexes.clear();
    await gesture.moveTo(topLeft + const Offset(105, 180));
    await tester.pump();

    expect(tooltipIndexes, contains(1));

    await gesture.up();
    await tester.pump();
  });

  testWidgets('long press scrub wins against horizontal page swiping', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final tooltipIndexes = <int>[];

    final pageController = PageController();
    addTearDown(pageController.dispose);

    await harness.pump(
      tester,
      Scaffold(
        body: PageView(
          controller: pageController,
          children: [
            Center(
              child: SizedBox(
                width: 300,
                height: 200,
                child: FlexLineChart(
                  points: const [
                    LineChartPoint(0, 10, column: 0),
                    LineChartPoint(1, 20, column: 1),
                    LineChartPoint(2, 15, column: 2),
                  ],
                  showTrendLine: false,
                  hideBottom: true,
                  hideLeft: true,
                  tooltipText: (index) {
                    tooltipIndexes.add(index);
                    return 'Point $index';
                  },
                ),
              ),
            ),
            const Center(child: Text('Second page')),
          ],
        ),
      ),
    );

    final finder = find.byType(FlexLineChart);
    final topLeft = tester.getTopLeft(finder);
    final gesture = await tester.startGesture(topLeft + const Offset(284, 180));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));

    tooltipIndexes.clear();
    await gesture.moveTo(topLeft + const Offset(16, 180));
    await tester.pump();

    expect(tooltipIndexes, contains(0));
    expect(pageController.page, closeTo(0, 0.001));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(pageController.page, closeTo(0, 0.001));
  });

  testWidgets('long press then horizontal drag scrubs the tooltip', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final tooltipIndexes = <int>[];

    await harness.pump(
      tester,
      Scaffold(
        body: SizedBox(
          width: 300,
          height: 200,
          child: FlexLineChart(
            points: const [
              LineChartPoint(0, 10, column: 0),
              LineChartPoint(1, 20, column: 1),
              LineChartPoint(2, 15, column: 2),
            ],
            showTrendLine: false,
            hideBottom: true,
            hideLeft: true,
            tooltipText: (index) {
              tooltipIndexes.add(index);
              return 'Point $index';
            },
          ),
        ),
      ),
    );

    final finder = find.byType(FlexLineChart);
    final topLeft = tester.getTopLeft(finder);
    final gesture = await tester.startGesture(topLeft + const Offset(16, 180));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));

    tooltipIndexes.clear();
    await gesture.moveTo(topLeft + const Offset(284, 180));
    await tester.pump();

    expect(tooltipIndexes, contains(2));

    await gesture.up();
    await tester.pump();
  });

  testWidgets('grouped graph touch activates all rows at nearest column', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final tooltipIndexes = <(int, int)>[];

    await harness.pump(
      tester,
      Scaffold(
        body: SizedBox(
          width: 300,
          height: 200,
          child: FlexGroupedLineChart(
            series: const [
              LineChartSeries(
                points: [
                  LineChartPoint(0, 10, column: 0),
                  LineChartPoint(1, 20, column: 1),
                ],
                color: Colors.blue,
                name: 'A',
              ),
              LineChartSeries(
                points: [
                  LineChartPoint(0, 15, column: 0),
                  LineChartPoint(1, 25, column: 1),
                ],
                color: Colors.green,
                name: 'B',
              ),
            ],
            xLabels: const ['First', 'Second'],
            tooltipText: (seriesIndex, xIndex) {
              tooltipIndexes.add((seriesIndex, xIndex));
              return '$seriesIndex:$xIndex';
            },
          ),
        ),
      ),
    );

    final finder = find.byType(FlexGroupedLineChart);
    final gesture = await tester.startGesture(
      tester.getTopLeft(finder) + const Offset(284, 180),
    );
    await tester.pump();

    expect(tooltipIndexes, contains((0, 1)));
    expect(tooltipIndexes, contains((1, 1)));

    await gesture.up();
    await tester.pump();
  });
}
