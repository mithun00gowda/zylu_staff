import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../data/dashboard.dart';

/// Chart conventions (dataviz skill): thin marks, 2px lines, hairline solid grid,
/// rounded 4px data ends, a tooltip on every mark, text in text colours (never the series colour).

const _axisStyle = TextStyle(fontSize: 11, color: AppColors.textSecondary);
const _tooltipBg = AppColors.sidebar;

double _niceMax(int maxValue) {
  if (maxValue <= 4) return 4;
  final step = math.max(1, (maxValue / 4).ceil());
  return (step * 4).toDouble() + (maxValue % step == 0 ? step : 0);
}

FlGridData _grid(double interval) => FlGridData(
  drawVerticalLine: false,
  horizontalInterval: interval,
  getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.gridline, strokeWidth: 1),
);

/// Hires per year: area chart, one series (no legend).
class HiresChart extends StatelessWidget {
  const HiresChart({super.key, required this.data});

  final List<YearCount> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox(height: 220);
    final maxY = _niceMax(data.map((d) => d.count).reduce(math.max));
    final spots = [for (final (i, d) in data.indexed) FlSpot(i.toDouble(), d.count.toDouble())];

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          minX: 0,
          maxX: (data.length - 1).toDouble(),
          gridData: _grid(maxY / 4),
          borderData: FlBorderData(
            show: true,
            border: const Border(bottom: BorderSide(color: AppColors.axis)),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: maxY / 4,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(v.toInt().toString(), style: _axisStyle),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 26,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= data.length || v != i.toDouble()) return const SizedBox.shrink();
                  return SideTitleWidget(
                    meta: meta,
                    child: Text("'${data[i].year % 100}", style: _axisStyle),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            getTouchedSpotIndicator: (bar, indexes) => [
              for (final _ in indexes)
                TouchedSpotIndicatorData(
                  const FlLine(color: AppColors.axis, strokeWidth: 1),
                  FlDotData(
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 5,
                      color: AppColors.seriesOther,
                      strokeWidth: 2,
                      strokeColor: Colors.white,
                    ),
                  ),
                ),
            ],
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => _tooltipBg,
              tooltipBorderRadius: BorderRadius.circular(8),
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${data[s.x.toInt()].year}\n',
                    const TextStyle(color: Color(0xFFBDB8D6), fontSize: 11),
                    children: [
                      TextSpan(
                        text: '${s.y.toInt()} ${s.y == 1 ? 'hire' : 'hires'}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: AppColors.seriesOther,
              barWidth: 2,
              dotData: FlDotData(
                // Only mark the latest year (selective labelling); hover shows the rest.
                checkToShowDot: (spot, _) => spot.x == spots.last.x,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.seriesOther,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.seriesOther.withValues(alpha: 0.18), AppColors.seriesOther.withValues(alpha: 0.0)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tenure distribution: columns over ordered buckets, one hue.
class TenureChart extends StatelessWidget {
  const TenureChart({super.key, required this.data});

  final List<LabeledCount> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox(height: 200);
    final maxY = _niceMax(data.map((d) => d.count).reduce(math.max));

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: _grid(maxY / 4),
          borderData: FlBorderData(
            show: true,
            border: const Border(bottom: BorderSide(color: AppColors.axis)),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: maxY / 4,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(v.toInt().toString(), style: _axisStyle),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              axisNameWidget: const Text('Years of service', style: _axisStyle),
              axisNameSize: 18,
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(data[v.toInt()].label, style: _axisStyle),
                ),
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => _tooltipBg,
              tooltipBorderRadius: BorderRadius.circular(8),
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${data[group.x].label} yrs\n',
                const TextStyle(color: Color(0xFFBDB8D6), fontSize: 11),
                children: [
                  TextSpan(
                    text: '${rod.toY.toInt()} staff',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          barGroups: [
            for (final (i, d) in data.indexed)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: d.count.toDouble(),
                    width: 26,
                    color: AppColors.seriesOther,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Headcount by branch: stacked horizontal bars (long-serving vs other staff),
/// 2px surface gap between segments, legend above, total at the end, tooltip on hover.
class BranchBars extends StatelessWidget {
  const BranchBars({super.key, required this.data});

  final List<BranchCount> data;

  @override
  Widget build(BuildContext context) {
    final maxTotal = data.isEmpty ? 1 : data.map((d) => d.total).reduce(math.max);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            LegendSwatch(color: AppColors.seriesLongServing, label: 'Long-serving (5+ yrs)'),
            LegendSwatch(color: AppColors.seriesOther, label: 'Other staff'),
          ],
        ),
        const SizedBox(height: 14),
        for (final d in data)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Tooltip(
              message: '${d.branch}\n${d.highlighted} long-serving · ${d.others} other staff',
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      d.branch,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Expanded(
                    // FractionallySizedBox (not LayoutBuilder) so this card works inside IntrinsicHeight rows.
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: maxTotal == 0 ? 0 : d.total / maxTotal,
                        child: SizedBox(
                          height: 16,
                          child: Row(
                            children: [
                              if (d.highlighted > 0)
                                Expanded(
                                  flex: d.highlighted,
                                  child: _segment(AppColors.seriesLongServing, left: true, right: d.others == 0),
                                ),
                              if (d.highlighted > 0 && d.others > 0) const SizedBox(width: 2),
                              if (d.others > 0)
                                Expanded(
                                  flex: d.others,
                                  child: _segment(AppColors.seriesOther, left: d.highlighted == 0, right: true),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${d.total}',
                      textAlign: TextAlign.right,
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _segment(Color color, {required bool left, required bool right}) => Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.horizontal(
        left: left ? const Radius.circular(4) : Radius.zero,
        right: right ? const Radius.circular(4) : Radius.zero,
      ),
    ),
  );
}

/// Roles: meter list (name, bar, figure per row), ranked, one hue.
class RoleMeters extends StatelessWidget {
  const RoleMeters({super.key, required this.data, required this.total});

  final List<LabeledCount> data;
  final int total;

  @override
  Widget build(BuildContext context) {
    final maxCount = data.isEmpty ? 1 : data.map((d) => d.count).reduce(math.max);
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final d in data)
          Tooltip(
            message: '${d.label}: ${d.count} staff (${total == 0 ? 0 : (d.count * 100 / total).round()}%)',
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(d.label, style: theme.textTheme.bodySmall)),
                      Text('${d.count}', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: d.count / maxCount,
                      minHeight: 6,
                      color: AppColors.seriesOther,
                      backgroundColor: const Color(0xFFEFEEF5),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class LegendSwatch extends StatelessWidget {
  const LegendSwatch({super.key, required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(label, style: _axisStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ],
  );
}
