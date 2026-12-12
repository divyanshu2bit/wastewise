import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/palette.dart';
import '../../data/food_item.dart';

class WeeklySavingsChart extends StatelessWidget {
  const WeeklySavingsChart({super.key, required this.items});
  final List<FoodItem> items;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().dateOnly;
    final dates = List.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
    );
    final totals = dates.map((date) {
      return items
          .where((item) {
            final used = item.consumedAt;
            return item.isConsumed &&
                used != null &&
                used.year == date.year &&
                used.month == date.month &&
                used.day == date.day;
          })
          .fold<double>(0, (sum, item) => sum + item.price);
    }).toList();
    final highest = totals.fold<double>(0, (a, b) => math.max(a, b).toDouble());
    final maxY = highest == 0 ? 5.0 : highest * 1.25;
    final interval = maxY / 4;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Food value rescued',
              style: TextStyle(
                color: ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Estimated value of food you used, by day this week',
              style: TextStyle(color: ink.withValues(alpha: .58), fontSize: 11),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  minY: 0,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: ink.withValues(alpha: .08),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                          BarTooltipItem(
                            '\$${rod.toY.toStringAsFixed(2)}',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                    ),
                  ),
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
                        reservedSize: 38,
                        interval: interval,
                        getTitlesWidget: (value, _) => Text(
                          '\$${value.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: ink.withValues(alpha: .55),
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        getTitlesWidget: (value, _) {
                          final index = value.toInt();
                          if (index < 0 || index >= dates.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text(
                              DateFormat('E').format(dates[index]),
                              style: TextStyle(
                                color: ink.withValues(alpha: .58),
                                fontSize: 10,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(
                    totals.length,
                    (index) => BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: totals[index],
                          width: 20,
                          color: const Color(0xFF54A879),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxY,
                            color: const Color(0xFFEAF3EB),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                duration: const Duration(milliseconds: 350),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'No historical use dates are inferred for older entries.',
              style: TextStyle(color: ink.withValues(alpha: .5), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class PantryRiskChart extends StatelessWidget {
  const PantryRiskChart({super.key, required this.items});
  final List<FoodItem> items;

  @override
  Widget build(BuildContext context) {
    final active = items.where((item) => !item.isConsumed).toList();
    final high = active.where((item) => item.riskScore >= 70).length;
    final medium = active
        .where((item) => item.riskScore >= 45 && item.riskScore < 70)
        .length;
    final low = active.length - high - medium;
    final values = [high, medium, low];
    const colors = [Color(0xFFDC6252), Color(0xFFE3A83E), Color(0xFF53A77C)];
    const labels = ['High risk', 'Use soon', 'Looking good'];
    final sections = <PieChartSectionData>[];
    for (var index = 0; index < values.length; index++) {
      if (values[index] == 0) continue;
      sections.add(
        PieChartSectionData(
          value: values[index].toDouble(),
          color: colors[index],
          radius: 27,
          title: '${values[index]}',
          titleStyle: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pantry freshness',
              style: TextStyle(
                color: ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Current items grouped by their use-first score',
              style: TextStyle(color: ink.withValues(alpha: .58), fontSize: 11),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(
                  width: 138,
                  height: 138,
                  child: PieChart(
                    PieChartData(
                      sections: sections.isEmpty
                          ? [
                              PieChartSectionData(
                                value: 1,
                                color: const Color(0xFFEAF3EB),
                                radius: 27,
                                showTitle: false,
                              ),
                            ]
                          : sections,
                      sectionsSpace: 3,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    children: List.generate(
                      values.length,
                      (index) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: colors[index],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                labels[index],
                                style: TextStyle(
                                  color: ink.withValues(alpha: .72),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Text(
                              '${values[index]}',
                              style: const TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
