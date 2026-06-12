import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/responsive_grid.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/stat_card.dart';

class DashboardHomeScreen extends StatelessWidget {
  const DashboardHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      header: const _OwnerGreeting(),
      children: const [
        _DashboardKpis(),
        SizedBox(height: 20),
        _LiveParkingPreview(),
        SizedBox(height: 20),
        _ActiveReservationPreview(),
      ],
    );
  }
}

class _OwnerGreeting extends StatelessWidget {
  const _OwnerGreeting();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Live operating overview for your parking facility.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Chip(
          avatar: const Icon(Icons.bolt_outlined, size: 18),
          label: const Text('Real-time'),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ],
    );
  }
}

class _DashboardKpis extends StatelessWidget {
  const _DashboardKpis();

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseService.firestore;
    return ResponsiveGrid(
      minItemWidth: 255,
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: firestore.collection('Slots').snapshots(),
          builder: (context, snapshot) {
            final slots =
                snapshot.data?.docs.map((doc) => doc.data()).toList() ?? [];
            final total = slots.length;
            final occupied = slots.where(isOccupiedSlot).length;
            return _MetricCard(
              title: 'Occupied Slots',
              value: '$occupied / $total',
              subtitle: 'Slots Occupied',
              icon: Icons.local_parking_outlined,
              color: const Color(0xFFEF4444),
              loading: snapshot.connectionState == ConnectionState.waiting,
            );
          },
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: firestore.collection('Slots').snapshots(),
          builder: (context, snapshot) {
            final slots =
                snapshot.data?.docs.map((doc) => doc.data()).toList() ?? [];
            final available = slots.where(isAvailableSlot).length;
            return _MetricCard(
              title: 'Available Slots',
              value: available.toString(),
              subtitle: 'Available now',
              icon: Icons.event_seat_outlined,
              color: const Color(0xFF16A34A),
              loading: snapshot.connectionState == ConnectionState.waiting,
            );
          },
        ),
        StatCard(
          title: 'Active Reservations',
          icon: Icons.confirmation_number_outlined,
          valueStream: FirebaseService.firestore
              .collection('bookings')
              .snapshots()
              .map(
                (snapshot) => snapshot.docs
                    .where((doc) => isActiveReservation(doc.data()))
                    .length,
              ),
          trend: 'Operational',
          color: const Color(0xFF0891B2),
        ),
        StatCard(
          title: "Today's Bookings",
          icon: Icons.today_outlined,
          valueStream: firestore.collection('bookings').snapshots().map((
            snapshot,
          ) {
            final now = DateTime.now();
            return snapshot.docs.where((doc) {
              final date = dateOf(doc.data(), [
                'createdAt',
                'date',
                'startTime',
              ]);
              return date != null && sameDay(date, now);
            }).length;
          }),
          trend: 'Updated live',
          color: const Color(0xFF2563EB),
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: firestore.collection('payments').snapshots(),
          builder: (context, snapshot) {
            final now = DateTime.now();
            final revenue = (snapshot.data?.docs ?? []).fold<num>(0, (
              total,
              doc,
            ) {
              final data = doc.data();
              final date = dateOf(data, ['createdAt', 'paidAt', 'date']);
              return date != null && sameMonth(date, now)
                  ? total + numberOf(data, ['amount', 'total', 'price'])
                  : total;
            });
            return _MetricCard(
              title: 'Monthly Revenue',
              value: money(revenue),
              subtitle: 'This month',
              icon: Icons.trending_up_outlined,
              color: const Color(0xFFF59E0B),
              loading: snapshot.connectionState == ConnectionState.waiting,
            );
          },
        ),
        StatCard(
          title: 'Active QR Codes',
          icon: Icons.qr_code_2_outlined,
          valueStream: firestore
              .collection('qr_codes')
              .snapshots()
              .map(
                (snapshot) =>
                    snapshot.docs.where((doc) => isActiveQr(doc.data())).length,
              ),
          trend: 'Ready for entry',
          color: const Color(0xFF7C3AED),
        ),
        StatCard(
          title: 'Expired QR Codes',
          icon: Icons.timer_off_outlined,
          valueStream: firestore
              .collection('qr_codes')
              .snapshots()
              .map(
                (snapshot) => snapshot.docs
                    .where((doc) => isExpiredQr(doc.data()))
                    .length,
              ),
          trend: 'Auto-tracked',
          color: const Color(0xFFDC2626),
        ),
        const StatCard(
          title: 'Total Users',
          collection: 'users',
          icon: Icons.people_alt_outlined,
          trend: 'Customer base',
          color: Color(0xFF0D9488),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.loading = false,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  Text(
                    loading ? '...' : value,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveParkingPreview extends StatelessWidget {
  const _LiveParkingPreview();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Live Parking Status',
      subtitle: 'Current slot availability across the facility',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseService.firestore.collection('Slots').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final slots = snapshot.data?.docs ?? [];
          if (slots.isEmpty) {
            return const Text('No parking slots configured yet.');
          }
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [for (final doc in slots) _SlotTile(data: doc.data())],
          );
        },
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final status = slotStatus(data);
    final color = switch (status) {
      'Occupied' => const Color(0xFFEF4444),
      'Reserved' => const Color(0xFFF59E0B),
      _ => const Color(0xFF16A34A),
    };
    return Container(
      width: 190,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, color: color, size: 13),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slotLabel(data),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(status),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveReservationPreview extends StatelessWidget {
  const _ActiveReservationPreview();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Active Reservations',
      subtitle: 'Current bookings that need operational attention',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseService.firestore.collection('bookings').snapshots(),
        builder: (context, snapshot) {
          final bookings = (snapshot.data?.docs ?? [])
              .map((doc) => doc.data())
              .where(isActiveReservation)
              .take(5)
              .toList();
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (bookings.isEmpty) {
            return const Text('No active reservations right now.');
          }
          return Column(
            children: [
              for (final booking in bookings)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(customerName(booking)),
                  subtitle: Text(
                    '${slotLabel(booking)} • ${shortDate(dateOf(booking, ['startTime', 'date', 'createdAt']))} • ${shortTime(dateOf(booking, ['startTime', 'date']))}',
                  ),
                  trailing: const _StatusBadge(
                    label: 'Active',
                    color: Color(0xFF0891B2),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color.withValues(alpha: 0.18)),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w700),
    );
  }
}
