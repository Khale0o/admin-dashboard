import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/business_data.dart';
import '../../../services/firebase_service.dart';
import '../../../widgets/page_scaffold.dart';
import '../../../widgets/responsive_grid.dart';
import '../../../widgets/section_card.dart';

class IotControlScreen extends StatelessWidget {
  const IotControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controlRef = FirebaseService.firestore.doc('iot_commands/control');
    return PageScaffold(
      children: [
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: controlRef.snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.data?.data() ?? {};
            final gate = textOf(data, ['gate'], or: 'unknown');
            final led = textOf(data, ['led'], or: 'unknown');
            final updatedAt = dateOf(data, ['updatedAt']);
            return ResponsiveGrid(
              children: [
                _StateCard(
                  title: 'Gate Status',
                  value: gate,
                  icon: Icons.door_sliding_outlined,
                ),
                _StateCard(
                  title: 'LED Status',
                  value: led,
                  icon: Icons.lightbulb_outline,
                ),
                _StateCard(
                  title: 'Last Command Time',
                  value: updatedAt == null
                      ? '-'
                      : '${shortDate(updatedAt)} ${shortTime(updatedAt)}',
                  icon: Icons.schedule_outlined,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'IoT Control Center',
          subtitle: 'Confirmed commands write only to iot_commands/control',
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _CommandButton(
                label: 'Open Gate',
                icon: Icons.lock_open_outlined,
                onConfirmed: () => _sendCommand(gate: 'open'),
              ),
              _CommandButton(
                label: 'Close Gate',
                icon: Icons.lock_outline,
                onConfirmed: () => _sendCommand(gate: 'closed'),
              ),
              _CommandButton(
                label: 'Turn LED Green',
                icon: Icons.light_mode_outlined,
                onConfirmed: () => _sendCommand(led: 'green'),
              ),
              _CommandButton(
                label: 'Turn LED Red',
                icon: Icons.warning_amber_outlined,
                onConfirmed: () => _sendCommand(led: 'red'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _sendCommand({String? gate, String? led}) {
  final payload = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
  if (gate != null) {
    payload['gate'] = gate;
  }
  if (led != null) {
    payload['led'] = led;
  }
  return FirebaseService.firestore
      .doc('iot_commands/control')
      .set(payload, SetOptions(merge: true));
}

class _CommandButton extends StatelessWidget {
  const _CommandButton({
    required this.label,
    required this.icon,
    required this.onConfirmed,
  });

  final String label;
  final IconData icon;
  final Future<void> Function() onConfirmed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(label),
            content: Text('Send "$label" command to the parking hardware?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await onConfirmed();
        }
      },
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(child: Icon(icon)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title),
                  const SizedBox(height: 6),
                  Text(value, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
