import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/controller.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../ui/widgets.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthItems = app.visibleExpenses(ExpenseFilters(from: monthStart, to: now));
    final byCat = <String, int>{};
    final byNeed = <Necessity, int>{
      Necessity.necessary: 0,
      Necessity.optional: 0,
      Necessity.luxury: 0,
    };
    for (final e in monthItems) {
      byCat[e.categoryId] = (byCat[e.categoryId] ?? 0) + e.amountPaise;
      byNeed[e.necessity] = (byNeed[e.necessity] ?? 0) + e.amountPaise;
    }
    final months = <BarChartGroupData>[];
    final labels = <int, String>{};
    for (var i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final end = DateTime(d.year, d.month + 1, 1).subtract(const Duration(milliseconds: 1));
      final spent = app.spentInRange(from: d, to: end);
      final x = 5 - i;
      labels[x] = '${d.month}';
      months.add(
        BarChartGroupData(
          x: x,
          barRods: [
            BarChartRodData(toY: spent / 100, width: 16, color: Theme.of(context).colorScheme.primary),
          ],
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final catColors = [
      scheme.primary,
      scheme.tertiary,
      scheme.secondary,
      Colors.orange,
      Colors.indigo,
      Colors.teal,
      Colors.pink,
      Colors.brown,
    ];
    final catEntries = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('This month by category', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: catEntries.isEmpty
                ? const EmptyState(icon: Icons.pie_chart_outline, title: 'No spend this month')
                : PieChart(
                    PieChartData(
                      sections: [
                        for (var i = 0; i < catEntries.length; i++)
                          PieChartSectionData(
                            value: catEntries[i].value.toDouble(),
                            title: app.categoryById(catEntries[i].key).name,
                            color: catColors[i % catColors.length],
                            radius: 70,
                            titleStyle: const TextStyle(fontSize: 10, color: Colors.white),
                          ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 24),
          Text('Last 6 months', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                barGroups: months,
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Text(labels[v.toInt()] ?? ''),
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Necessity mix', style: Theme.of(context).textTheme.titleMedium),
          ...Necessity.values.map(
            (n) => ListTile(
              title: Text(necessityLabel(n)),
              trailing: Text(formatPaise(byNeed[n] ?? 0)),
            ),
          ),
        ],
      ),
    );
  }
}
