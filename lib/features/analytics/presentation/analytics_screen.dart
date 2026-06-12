import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/section_card.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: [
        StreamBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
          stream: _analyticsStreams(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final bookings =
                snapshot.data?[0].docs.map((doc) => doc.data()).toList() ?? [];
            final payments =
                snapshot.data?[1].docs.map((doc) => doc.data()).toList() ?? [];
            final slots =
                snapshot.data?[2].docs.map((doc) => doc.data()).toList() ?? [];
            return Column(
              children: [
                _ChartGrid(
                  children: [
                    _BarPanel(
                      title: 'Daily Bookings Trend',
                      data: _dailyBookings(bookings),
                      color: const Color(0xFF2563EB),
                    ),
                    _LinePanel(
                      title: 'Revenue Trend',
                      data: _dailyRevenue(payments),
                      color: const Color(0xFF16A34A),
                    ),
                    _BarPanel(
                      title: 'Parking Occupancy Trend',
                      data: _occupancy(slots),
                      color: const Color(0xFFF59E0B),
                    ),
                    _PiePanel(
                      title: 'Payment Method Distribution',
                      methods: _paymentMethods(payments),
                    ),
                    _BarPanel(
                      title: 'Peak Hours Chart',
                      data: _hourBuckets(bookings),
                      color: const Color(0xFF7C3AED),
                    ),
                    _BarPanel(
                      title: 'Most Popular Parking Days',
                      data: _weekdayBuckets(bookings),
                      color: const Color(0xFF0891B2),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SectionCard(
                  title: 'Business Insights',
                  subtitle:
                      'Automatically generated from live booking and payment behavior',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Insight(text: _peakHourInsight(bookings)),
                      _Insight(text: _busiestDayInsight(bookings)),
                      _Insight(text: _paymentInsight(payments)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

Stream<List<QuerySnapshot<Map<String, dynamic>>>> _analyticsStreams() async* {
  final controller =
      StreamController<List<QuerySnapshot<Map<String, dynamic>>>>();
  QuerySnapshot<Map<String, dynamic>>? latestBookings;
  QuerySnapshot<Map<String, dynamic>>? latestPayments;
  QuerySnapshot<Map<String, dynamic>>? latestSlots;

  void emit() {
    if (latestBookings != null &&
        latestPayments != null &&
        latestSlots != null) {
      controller.add([latestBookings!, latestPayments!, latestSlots!]);
    }
  }

  final bookingsSub = FirebaseService.firestore
      .collection('bookings')
      .snapshots()
      .listen((value) {
        latestBookings = value;
        emit();
      }, onError: controller.addError);
  final paymentsSub = FirebaseService.firestore
      .collection('payments')
      .snapshots()
      .listen((value) {
        latestPayments = value;
        emit();
      }, onError: controller.addError);
  final slotsSub = FirebaseService.firestore
      .collection('Slots')
      .snapshots()
      .listen((value) {
        latestSlots = value;
        emit();
      }, onError: controller.addError);

  controller.onCancel = () async {
    await bookingsSub.cancel();
    await paymentsSub.cancel();
    await slotsSub.cancel();
  };

  yield* controller.stream;
}

Map<String, num> _dailyBookings(List<Map<String, dynamic>> bookings) {
  final now = DateTime.now();
  final buckets = <String, num>{};
  for (var i = 6; i >= 0; i--) {
    buckets['-${i}d'] = 0;
  }
  for (final booking in bookings) {
    final date = dateOf(booking, ['createdAt', 'startTime', 'date']);
    if (date == null) {
      continue;
    }
    final ago = daysAgo(date, now);
    if (ago >= 0 && ago <= 6) {
      buckets['-${ago}d'] = (buckets['-${ago}d'] ?? 0) + 1;
    }
  }
  return buckets;
}

Map<String, num> _dailyRevenue(List<Map<String, dynamic>> payments) {
  final now = DateTime.now();
  final buckets = <String, num>{};
  for (var i = 6; i >= 0; i--) {
    buckets['-${i}d'] = 0;
  }
  for (final payment in payments) {
    final date = dateOf(payment, ['createdAt', 'paidAt', 'date']);
    if (date == null) {
      continue;
    }
    final ago = daysAgo(date, now);
    if (ago >= 0 && ago <= 6) {
      buckets['-${ago}d'] =
          (buckets['-${ago}d'] ?? 0) +
          numberOf(payment, ['amount', 'total', 'price']);
    }
  }
  return buckets;
}

Map<String, num> _occupancy(List<Map<String, dynamic>> slots) {
  final occupied = slots.where(isOccupiedSlot).length;
  final available = slots.where(isAvailableSlot).length;
  final reserved = slots.length - occupied - available;
  return {'Occupied': occupied, 'Available': available, 'Reserved': reserved};
}

Map<String, num> _paymentMethods(List<Map<String, dynamic>> payments) {
  final data = {'Credit Card': 0, 'Google Pay': 0, 'Apple Pay': 0};
  for (final payment in payments) {
    data[paymentMethod(payment)] = (data[paymentMethod(payment)] ?? 0) + 1;
  }
  return data;
}

Map<String, num> _hourBuckets(List<Map<String, dynamic>> bookings) {
  final buckets = {
    for (final hour in [8, 11, 14, 17, 20]) hourLabel(hour): 0,
  };
  for (final booking in bookings) {
    final date = dateOf(booking, ['startTime', 'date', 'createdAt']);
    if (date == null) continue;
    final key = hourLabel(
      ([8, 11, 14, 17, 20]..sort(
            (a, b) => (date.hour - a).abs().compareTo((date.hour - b).abs()),
          ))
          .first,
    );
    buckets[key] = (buckets[key] ?? 0) + 1;
  }
  return buckets;
}

Map<String, num> _weekdayBuckets(List<Map<String, dynamic>> bookings) {
  final buckets = {for (var i = 0; i < 7; i++) weekdayName(i): 0};
  for (final booking in bookings) {
    final date = dateOf(booking, ['startTime', 'date', 'createdAt']);
    if (date != null) {
      buckets[weekdayName(weekdayIndex(date))] =
          (buckets[weekdayName(weekdayIndex(date))] ?? 0) + 1;
    }
  }
  return buckets;
}

String _peakHourInsight(List<Map<String, dynamic>> bookings) {
  final buckets = _hourBuckets(bookings);
  final peak = buckets.entries.reduce((a, b) => a.value >= b.value ? a : b);
  return 'Peak traffic occurs around ${peak.key}.';
}

String _busiestDayInsight(List<Map<String, dynamic>> bookings) {
  final buckets = _weekdayBuckets(bookings);
  final peak = buckets.entries.reduce((a, b) => a.value >= b.value ? a : b);
  return '${peak.key} is the busiest parking day.';
}

String _paymentInsight(List<Map<String, dynamic>> payments) {
  final methods = _paymentMethods(payments);
  final top = methods.entries.reduce((a, b) => a.value >= b.value ? a : b);
  return '${top.key} is the most used payment method.';
}

class _ChartGrid extends StatelessWidget {
  const _ChartGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 980;
        return GridView.count(
          crossAxisCount: twoColumns ? 2 : 1,
          crossAxisSpacing: 20,
          mainAxisSpacing: 20,
          childAspectRatio: twoColumns ? 1.85 : 1.65,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: children,
        );
      },
    );
  }
}

class _BarPanel extends StatelessWidget {
  const _BarPanel({
    required this.title,
    required this.data,
    required this.color,
  });

  final String title;
  final Map<String, num> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final values = data.values.toList();
    return SectionCard(
      title: title,
      child: SizedBox(
        height: 190,
        child: BarChart(
          BarChartData(
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
            titlesData: const FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            barGroups: [
              for (var i = 0; i < values.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: values[i].toDouble(),
                      color: color,
                      width: 16,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinePanel extends StatelessWidget {
  const _LinePanel({
    required this.title,
    required this.data,
    required this.color,
  });

  final String title;
  final Map<String, num> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final values = data.values.toList();
    return SectionCard(
      title: title,
      child: SizedBox(
        height: 190,
        child: LineChart(
          LineChartData(
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
            titlesData: const FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < values.length; i++)
                    FlSpot(i.toDouble(), values[i].toDouble()),
                ],
                color: color,
                isCurved: true,
                barWidth: 3,
                dotData: const FlDotData(show: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PiePanel extends StatelessWidget {
  const _PiePanel({required this.title, required this.methods});

  final String title;
  final Map<String, num> methods;

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFF2563EB),
      const Color(0xFF16A34A),
      const Color(0xFF111827),
    ];
    return SectionCard(
      title: title,
      child: SizedBox(
        height: 190,
        child: PieChart(
          PieChartData(
            centerSpaceRadius: 36,
            sections: [
              for (var i = 0; i < methods.entries.length; i++)
                PieChartSectionData(
                  value: methods.entries.elementAt(i).value.toDouble(),
                  title: methods.entries.elementAt(i).key.split(' ').first,
                  color: colors[i],
                  radius: 62,
                  titleStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Insight extends StatelessWidget {
  const _Insight({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.insights_outlined),
      title: Text(text),
    );
  }
}
