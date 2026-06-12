import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/responsive_grid.dart';
import '../../../widgets/section_card.dart';

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseService.firestore.collection('payments').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final payments =
                snapshot.data?.docs.map((doc) => doc.data()).toList() ?? [];
            final now = DateTime.now();
            final today = _revenue(payments, (date) => sameDay(date, now));
            final monthly = _revenue(payments, (date) => sameMonth(date, now));
            final total = _revenue(payments, (_) => true);
            final methods = _methodTotals(payments);
            return Column(
              children: [
                ResponsiveGrid(
                  children: [
                    _RevenueCard(
                      title: "Today's Revenue",
                      value: money(today),
                      color: const Color(0xFF16A34A),
                    ),
                    _RevenueCard(
                      title: 'Monthly Revenue',
                      value: money(monthly),
                      color: const Color(0xFFF59E0B),
                    ),
                    _RevenueCard(
                      title: 'Total Revenue',
                      value: money(total),
                      color: const Color(0xFF2563EB),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 900;
                    final revenue = SectionCard(
                      title: 'Revenue Chart',
                      subtitle: 'Last 7 days',
                      child: SizedBox(
                        height: 280,
                        child: LineChart(_revenueChart(payments)),
                      ),
                    );
                    final methodsCard = SectionCard(
                      title: 'Payment Methods',
                      subtitle: 'Share by method',
                      child: SizedBox(
                        height: 280,
                        child: _PaymentPie(methods: methods),
                      ),
                    );
                    if (!wide) {
                      return Column(
                        children: [
                          revenue,
                          const SizedBox(height: 20),
                          methodsCard,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 2, child: revenue),
                        const SizedBox(width: 20),
                        Expanded(child: methodsCard),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

num _revenue(
  List<Map<String, dynamic>> payments,
  bool Function(DateTime date) test,
) {
  return payments.fold<num>(0, (total, payment) {
    final date = dateOf(payment, ['createdAt', 'paidAt', 'date']);
    if (date == null || !test(date)) {
      return total;
    }
    return total + numberOf(payment, ['amount', 'total', 'price']);
  });
}

Map<String, num> _methodTotals(List<Map<String, dynamic>> payments) {
  final totals = {'Credit Card': 0, 'Google Pay': 0, 'Apple Pay': 0};
  for (final payment in payments) {
    totals[paymentMethod(payment)] =
        (totals[paymentMethod(payment)] ?? 0) +
        numberOf(payment, ['amount', 'total', 'price']).round();
  }
  return totals;
}

LineChartData _revenueChart(List<Map<String, dynamic>> payments) {
  final now = DateTime.now();
  final totals = List<num>.filled(7, 0);
  for (final payment in payments) {
    final date = dateOf(payment, ['createdAt', 'paidAt', 'date']);
    if (date == null) {
      continue;
    }
    final index = 6 - daysAgo(date, now);
    if (index >= 0 && index < totals.length) {
      totals[index] += numberOf(payment, ['amount', 'total', 'price']);
    }
  }
  return LineChartData(
    gridData: const FlGridData(show: false),
    titlesData: const FlTitlesData(
      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
    ),
    borderData: FlBorderData(show: false),
    lineBarsData: [
      LineChartBarData(
        isCurved: true,
        color: const Color(0xFF2563EB),
        barWidth: 3,
        dotData: const FlDotData(show: false),
        spots: [
          for (var i = 0; i < totals.length; i++)
            FlSpot(i.toDouble(), totals[i].toDouble()),
        ],
      ),
    ],
  );
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.payments_outlined, color: color),
            const SizedBox(height: 14),
            Text(title),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _PaymentPie extends StatelessWidget {
  const _PaymentPie({required this.methods});

  final Map<String, num> methods;

  @override
  Widget build(BuildContext context) {
    final total = methods.values.fold<num>(
      0,
      (valueTotal, value) => valueTotal + value,
    );
    final colors = {
      'Credit Card': const Color(0xFF2563EB),
      'Google Pay': const Color(0xFF16A34A),
      'Apple Pay': const Color(0xFF111827),
    };
    return Column(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: 42,
              sections: [
                for (final entry in methods.entries)
                  PieChartSectionData(
                    value: entry.value.toDouble(),
                    color: colors[entry.key],
                    title: total == 0
                        ? '0%'
                        : '${((entry.value / total) * 100).round()}%',
                    radius: 72,
                    titleStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 12,
          children: [
            for (final entry in methods.entries)
              Chip(
                avatar: CircleAvatar(
                  backgroundColor: colors[entry.key],
                  radius: 6,
                ),
                label: Text(entry.key),
              ),
          ],
        ),
      ],
    );
  }
}
