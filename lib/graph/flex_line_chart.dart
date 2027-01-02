import 'package:drafter/painting.dart' show ChartFormatting;
import 'package:flex/database/database.dart';
import 'package:flex/utils.dart';
import 'package:line_chart/line_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

export 'package:flex/graph/flex_grouped_line_chart.dart';
export 'package:line_chart/line_chart.dart'
    show LineChartPoint, LineChartSeries;

/// Flex's line chart: a thin wrapper around the shared package [LineChart]
/// that reads curve, gridline and fill settings from [Setting] and formats
/// x-axis dates with the app's short date format. [timeBasedXAxis] places
/// points by their continuous x value instead of evenly spaced columns.
class FlexLineChart extends StatelessWidget {
  final List<LineChartPoint> points;
  final Color? lineColor;
  final List<DateTime> dates;
  final bool? hideBottom;
  final bool? hideLeft;
  final bool? showTrendLine;
  final bool timeBasedXAxis;
  final String Function(int index) tooltipText;
  final ValueChanged<int>? onPointSelected;

  const FlexLineChart({
    super.key,
    required this.points,
    this.lineColor,
    required this.tooltipText,
    this.dates = const [],
    this.onPointSelected,
    this.hideBottom,
    this.hideLeft,
    this.showTrendLine = true,
    this.timeBasedXAxis = false,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<Setting>();
    final colorScheme = Theme.of(context).colorScheme;

    return LineChart(
      series: [
        LineChartSeries(
          points: points,
          color: lineColor ?? colorScheme.primary,
          fill: true,
        ),
        if (showTrendLine == true)
          LineChartSeries(
            points: linearTrendLine(points),
            color: colorScheme.secondary,
            curved: false,
            dashed: true,
            strokeWidth: 2,
          ),
      ],
      xLabels: [
        if (hideBottom != true)
          for (
            var index = 0;
            index < points.length && index < dates.length;
            index++
          )
            formatDisplayDate(context, dates[index], settings.shortDateFormat),
      ],
      pointCount: points.length,
      xAxisPositions: timeBasedXAxis
          ? [for (final point in points) point.x]
          : null,
      yLabelFormatter: ChartFormatting.format,
      tooltipRowLabel: (mark) => tooltipText(mark.index),
      curveLines: settings.curveLines,
      curveSmoothness: settings.curveSmoothness ?? 0.35,
      showGridlines: settings.showChartGridlines,
      fillChartArea: settings.fillChartArea,
      showLeftLabels: hideLeft != true,
      showBottomLabels: hideBottom != true,
      onPointSelected: onPointSelected,
    );
  }
}
