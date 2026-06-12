import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/responsive_grid.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/stat_card.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: [
        const ResponsiveGrid(
          children: [
            StatCard(
              title: 'Total Customers',
              collection: 'users',
              icon: Icons.people_alt_outlined,
              color: Color(0xFF2563EB),
              trend: 'Customer base',
            ),
            StatCard(
              title: 'Total Bookings',
              collection: 'bookings',
              icon: Icons.event_available_outlined,
              color: Color(0xFF16A34A),
              trend: 'All time',
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Customers',
          subtitle: 'Customer contact details and booking activity',
          trailing: SizedBox(
            width: 300,
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search customers',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _search = value),
            ),
          ),
          child: StreamBuilder<List<QuerySnapshot<Map<String, dynamic>>>>(
            stream: _customerStreams(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final users = snapshot.data?[0].docs ?? [];
              final bookings = snapshot.data?[1].docs ?? [];
              final query = _search.trim().toLowerCase();

              final filtered = users.where((doc) {
                final data = doc.data();
                final searchable =
                    '${customerName(data)} ${textOf(data, ['email'])} ${textOf(data, ['phone', 'phoneNumber'])}'
                        .toLowerCase();
                return searchable.contains(query);
              }).toList();

              if (filtered.isEmpty) {
                return const Text('No customers found.');
              }

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Phone')),
                    DataColumn(label: Text('Total Bookings')),
                  ],
                  rows: [
                    for (final user in filtered)
                      DataRow(
                        cells: [
                          DataCell(Text(customerName(user.data()))),
                          DataCell(Text(textOf(user.data(), ['email']))),
                          DataCell(
                            Text(textOf(user.data(), ['phone', 'phoneNumber'])),
                          ),
                          DataCell(
                            Text(_bookingCountFor(user, bookings).toString()),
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

Stream<List<QuerySnapshot<Map<String, dynamic>>>> _customerStreams() async* {
  final controller =
      StreamController<List<QuerySnapshot<Map<String, dynamic>>>>();
  QuerySnapshot<Map<String, dynamic>>? latestUsers;
  QuerySnapshot<Map<String, dynamic>>? latestBookings;

  void emit() {
    if (latestUsers != null && latestBookings != null) {
      controller.add([latestUsers!, latestBookings!]);
    }
  }

  final usersSub = FirebaseService.firestore
      .collection('users')
      .snapshots()
      .listen((value) {
        latestUsers = value;
        emit();
      }, onError: controller.addError);
  final bookingsSub = FirebaseService.firestore
      .collection('bookings')
      .snapshots()
      .listen((value) {
        latestBookings = value;
        emit();
      }, onError: controller.addError);

  controller.onCancel = () async {
    await usersSub.cancel();
    await bookingsSub.cancel();
  };

  yield* controller.stream;
}

int _bookingCountFor(
  QueryDocumentSnapshot<Map<String, dynamic>> user,
  List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings,
) {
  final userData = user.data();
  final email = textOf(userData, ['email'], or: '').toLowerCase();
  final name = customerName(userData).toLowerCase();
  return bookings.where((booking) {
    final data = booking.data();
    return textOf(data, ['userId', 'customerId'], or: '') == user.id ||
        textOf(data, ['email', 'customerEmail'], or: '').toLowerCase() ==
            email ||
        customerName(data).toLowerCase() == name;
  }).length;
}
