import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firestore_read_service.dart';

class FirestoreColumn {
  const FirestoreColumn(this.label, this.field);

  final String label;
  final String field;
}

class FirestoreDataTable extends StatelessWidget {
  const FirestoreDataTable({
    super.key,
    required this.title,
    required this.collection,
    required this.columns,
    this.orderBy,
    this.limit = 50,
    this.emptyMessage,
  });

  final String title;
  final String collection;
  final List<FirestoreColumn> columns;
  final String? orderBy;
  final int limit;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: const FirestoreReadService().collectionStream(
                collection,
                orderBy: orderBy,
                limit: limit,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _TableStateMessage(
                    icon: Icons.error_outline,
                    message:
                        'Unable to read $collection. Check Firestore rules and indexes.',
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return _TableStateMessage(
                    icon: Icons.inbox_outlined,
                    message: emptyMessage ?? 'No records found.',
                  );
                }

                return Scrollbar(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: [
                        for (final column in columns)
                          DataColumn(label: Text(column.label)),
                      ],
                      rows: [
                        for (final doc in docs)
                          DataRow(
                            cells: [
                              for (final column in columns)
                                DataCell(
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 260,
                                    ),
                                    child: Text(
                                      _formatValue(
                                        doc.data()[column.field],
                                        doc.id,
                                        column.field,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _formatValue(Object? value, String id, String field) {
  if (field == 'id') {
    return id;
  }

  if (value == null) {
    return '-';
  }

  if (value is Timestamp) {
    final date = value.toDate();
    return '${date.year}-${_two(date.month)}-${_two(date.day)} '
        '${_two(date.hour)}:${_two(date.minute)}';
  }

  if (value is num) {
    return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2);
  }

  if (value is bool) {
    return value ? 'Yes' : 'No';
  }

  return value.toString();
}

String _two(int value) => value.toString().padLeft(2, '0');

class _TableStateMessage extends StatelessWidget {
  const _TableStateMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(icon, size: 34, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
