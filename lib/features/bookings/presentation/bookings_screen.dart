import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/section_card.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  String _search = '';
  String _status = 'All';

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: [
        SectionCard(
          title: 'Active Reservations',
          subtitle: 'Customer reservations currently relevant to operations',
          trailing: SizedBox(
            width: 360,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search customer or slot',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => _search = value),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _status,
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All')),
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'Reserved',
                      child: Text('Reserved'),
                    ),
                    DropdownMenuItem(
                      value: 'Confirmed',
                      child: Text('Confirmed'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _status = value ?? 'All'),
                ),
              ],
            ),
          ),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseService.firestore
                .collection('bookings')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final query = _search.trim().toLowerCase();
              final rows = (snapshot.data?.docs ?? [])
                  .map((doc) => doc.data())
                  .where(isActiveReservation)
                  .where((booking) {
                    final status = textOf(booking, ['status'], or: 'Active');
                    final matchesStatus =
                        _status == 'All' ||
                        normalized(status) == normalized(_status);
                    final searchable =
                        '${customerName(booking)} ${slotLabel(booking)} $status'
                            .toLowerCase();
                    return matchesStatus && searchable.contains(query);
                  })
                  .toList();

              if (rows.isEmpty) {
                return const Text('No matching active reservations.');
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Customer Name')),
                    DataColumn(label: Text('Slot')),
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Time')),
                    DataColumn(label: Text('Duration')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: [
                    for (final booking in rows)
                      DataRow(
                        cells: [
                          DataCell(Text(customerName(booking))),
                          DataCell(Text(slotLabel(booking))),
                          DataCell(
                            Text(
                              shortDate(
                                dateOf(booking, [
                                  'startTime',
                                  'date',
                                  'createdAt',
                                ]),
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              shortTime(dateOf(booking, ['startTime', 'date'])),
                            ),
                          ),
                          DataCell(Text(durationText(booking))),
                          DataCell(
                            _StatusBadge(
                              textOf(booking, ['status'], or: 'Active'),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      backgroundColor: const Color(0xFF0891B2).withValues(alpha: 0.12),
      side: BorderSide.none,
      labelStyle: const TextStyle(
        color: Color(0xFF0891B2),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
