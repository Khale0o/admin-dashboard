import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/section_card.dart';

class ParkingStatusScreen extends StatelessWidget {
  const ParkingStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: [
        SectionCard(
          title: 'Live Parking Status',
          subtitle: 'A visual operating board for your parking spaces',
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseService.firestore.collection('Slots').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final slots =
                  snapshot.data?.docs.map((doc) => doc.data()).toList() ?? [];
              if (slots.isEmpty) {
                return const Text('No parking slots found.');
              }
              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns = (constraints.maxWidth / 260).floor().clamp(
                    1,
                    slots.length,
                  );
                  return GridView.builder(
                    itemCount: slots.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 2.45,
                    ),
                    itemBuilder: (context, index) {
                      return _ParkingSlotCard(data: slots[index]);
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ParkingSlotCard extends StatelessWidget {
  const _ParkingSlotCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final status = slotStatus(data);
    final (icon, color) = switch (status) {
      'Occupied' => (
        Icons.directions_car_filled_outlined,
        const Color(0xFFEF4444),
      ),
      'Reserved' => (Icons.event_available_outlined, const Color(0xFFF59E0B)),
      _ => (Icons.check_circle_outline, const Color(0xFF16A34A)),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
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
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slotLabel(data),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.circle, color: color, size: 11),
                    const SizedBox(width: 7),
                    Text(status),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
