import 'package:drafter/painting.dart' show ChartFormatting;
import 'package:flex/database/database.dart';
import 'package:line_chart/line_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Multiple series over shared categorical x labels, as used by the global
/// progress graph. Every series fills its area like the single-series chart.
class FlexGroupedLineChart extends StatelessWidget {
  final List<LineChartSeries> series;
  final List<String> xLabels;
  final String Function(int seriesIndex, int xIndex) tooltipText;
  final bool showLeftLabels;
  final bool bottomLabels;

  const FlexGroupedLineChart({
    super.key,
    required this.series,
    required this.xLabels,
    required this.tooltipText,
    this.showLeftLabels = true,
    this.bottomLabels = false,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<Setting>();

    return LineChart(
      series: [
        for (final line in series)
          LineChartSeries(
            points: line.points,
            color: line.color,
            name: line.name,
            curved: line.curved,
            fill: true,
            dashed: line.dashed,
            strokeWidth: line.strokeWidth,
          ),
      ],
      xLabels: xLabels,
      pointCount: xLabels.length,
      yLabelFormatter: ChartFormatting.format,
      tooltipRowLabel: (mark) => tooltipText(mark.seriesIndex, mark.index),
      curveLines: settings.curveLines,
      curveSmoothness: settings.curveSmoothness ?? 0.35,
      showGridlines: settings.showChartGridlines,
      fillChartArea: settings.fillChartArea,
      showLeftLabels: showLeftLabels,
      showBottomLabels: bottomLabels,
    );
  }
}
