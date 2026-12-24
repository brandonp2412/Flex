import 'package:drafter/drafter.dart';
import 'package:drafter/painting.dart';
import 'package:flex/graph/flex_line_chart.dart';
import 'package:flex/graph/flex_line_chart_layout.dart';
import 'package:material_ui/material_ui.dart';

class FlexLineTooltipPainter extends CustomPainter {
  final ValueNotifier<int?> activeIndex;
  final ChartScene scene;
  final DrafterThemeColors theme;
  final ColorScheme colors;
  final String Function(PlotMark mark) rowLabel;

  FlexLineTooltipPainter({
    required this.activeIndex,
    required this.scene,
    required this.theme,
    required this.colors,
    required this.rowLabel,
  }) : super(repaint: activeIndex);

  @override
  void paint(Canvas canvas, Size size) {
    final index = activeIndex.value;
    final bounds = scene.bounds;
    if (index == null || bounds == null) return;

    final marks = ChartHitTest.marksAtIndex(scene, index);
    if (marks.isEmpty) return;

    final x = scene.scale?.xForIndex(index) ?? marks.first.center.dx;
    drawTrackball(
      canvas,
      x: x,
      top: bounds.top,
      bottom: bounds.bottom,
      lineColor: theme.crosshair,
    );
    final centerPaint = Paint()..color = colors.surface;
    final ringPaint = Paint();
    for (final mark in marks) {
      canvas
        ..drawCircle(mark.center, 5.5, ringPaint..color = mark.color)
        ..drawCircle(mark.center, 3.5, centerPaint);
    }
    final title = marks.first.label.isEmpty ? null : marks.first.label;
    drawFlexChartTooltip(
      canvas,
      anchor: Offset(
        x,
        FlexLineChart.tooltipTopForMarks(
          [for (final mark in marks) mark.center.dy],
          rowCount: marks.length,
          hasTitle: title != null,
        ),
      ),
      container: size,
      title: title,
      background: colors.surfaceContainerHighest,
      border: colors.outlineVariant,
      textColor: colors.onSurface,
      mutedTextColor: colors.onSurfaceVariant,
      rows: [
        for (final mark in marks)
          TooltipRow(rowLabel(mark), swatch: mark.color),
      ],
    );
  }

  @override
  bool shouldRepaint(covariant FlexLineTooltipPainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.theme != theme ||
      oldDelegate.colors != colors ||
      oldDelegate.rowLabel != rowLabel;
}
