import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../data/demo_data.dart';

class ReachViewsChart extends StatelessWidget {
  final List<DailyTrendPoint> points;
  final String title;

  const ReachViewsChart({
    super.key,
    required this.points,
    this.title = 'REACH & VIEWS (7 DAYS)',
  });

  @override
  Widget build(BuildContext context) {
    final viewSpots = <FlSpot>[];
    final reachSpots = <FlSpot>[];
    var maxPointValue = 0.0;

    for (var i = 0; i < points.length; i++) {
      viewSpots.add(FlSpot(i.toDouble(), points[i].views / 1000));
      reachSpots.add(FlSpot(i.toDouble(), points[i].reach / 1000));
      final views = points[i].views / 1000;
      final reach = points[i].reach / 1000;
      if (views > maxPointValue) maxPointValue = views;
      if (reach > maxPointValue) maxPointValue = reach;
    }
    final maxY = ((maxPointValue / 4).ceil() + 1) * 4.0;
    final interval = maxY / 4;
    final maxX = points.length > 1 ? (points.length - 1).toDouble() : 1.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
              Row(
                children: [
                  _LegendDot(label: 'Views', dashed: false),
                  const SizedBox(width: 12),
                  _LegendDot(label: 'Reach', dashed: true),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 185,
            child: points.isEmpty
                ? const Center(
                    child: Text(
                      'No insights available yet',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: maxX,
                      minY: 0,
                      maxY: maxY,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: interval,
                        getDrawingHorizontalLine: (_) => const FlLine(
                          color: AppColors.border,
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            interval: interval,
                            getTitlesWidget: (value, meta) {
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  '${value.toInt()}k',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 10,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= points.length) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  points[idx].day,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => AppColors.surfaceElevated,
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final isViews = spot.barIndex == 0;
                              return LineTooltipItem(
                                '${isViews ? "Views" : "Reach"}: ${spot.y.toStringAsFixed(1)}k',
                                TextStyle(
                                  color: isViews
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: viewSpots,
                          isCurved: true,
                          color: AppColors.textPrimary,
                          barWidth: 2.4,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: const Color(0x14FFFFFF),
                          ),
                        ),
                        LineChartBarData(
                          spots: reachSpots,
                          isCurved: true,
                          color: AppColors.textSecondary,
                          barWidth: 2.0,
                          dashArray: const [6, 4],
                          dotData: const FlDotData(show: false),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final bool dashed;

  const _LegendDot({required this.label, required this.dashed});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 2,
          color: dashed ? AppColors.textSecondary : AppColors.textPrimary,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}
