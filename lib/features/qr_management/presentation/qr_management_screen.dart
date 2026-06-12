import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/responsive_grid.dart';
import '../../../widgets/section_card.dart';
import '../../../widgets/stat_card.dart';

class QrManagementScreen extends StatelessWidget {
  const QrManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final qrStream = FirebaseService.firestore
        .collection('qr_codes')
        .snapshots();
    return PageScaffold(
      children: [
        ResponsiveGrid(
          children: [
            StatCard(
              title: 'Active QR',
              icon: Icons.qr_code_2_outlined,
              valueStream: qrStream.map(
                (snapshot) =>
                    snapshot.docs.where((doc) => isActiveQr(doc.data())).length,
              ),
              color: const Color(0xFF16A34A),
            ),
            StatCard(
              title: 'Used QR',
              icon: Icons.qr_code_scanner_outlined,
              valueStream: qrStream.map(
                (snapshot) =>
                    snapshot.docs.where((doc) => isUsedQr(doc.data())).length,
              ),
              color: const Color(0xFF2563EB),
            ),
            StatCard(
              title: 'Expired QR',
              icon: Icons.timer_off_outlined,
              valueStream: qrStream.map(
                (snapshot) => snapshot.docs
                    .where((doc) => isExpiredQr(doc.data()))
                    .length,
              ),
              color: const Color(0xFFDC2626),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'QR Management',
          subtitle: 'Track QR validity without exposing raw QR values',
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: qrStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows =
                  snapshot.data?.docs.map((doc) => doc.data()).toList() ?? [];
              if (rows.isEmpty) {
                return const Text('No QR codes found.');
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Customer')),
                    DataColumn(label: Text('QR Status')),
                    DataColumn(label: Text('Generated Date')),
                    DataColumn(label: Text('Expiry Date')),
                  ],
                  rows: [
                    for (final qr in rows)
                      DataRow(
                        cells: [
                          DataCell(Text(customerName(qr))),
                          DataCell(_QrBadge(qrStatus(qr))),
                          DataCell(
                            Text(
                              shortDate(
                                dateOf(qr, ['createdAt', 'generatedAt']),
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              shortDate(
                                dateOf(qr, ['expiresAt', 'expiryDate']),
                              ),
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

class _QrBadge extends StatelessWidget {
  const _QrBadge(this.status);

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Expired' => const Color(0xFFDC2626),
      'Used' => const Color(0xFF2563EB),
      _ => const Color(0xFF16A34A),
    };
    return Chip(
      label: Text(status),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide.none,
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w700),
    );
  }
}
