import 'package:flutter/material.dart';

import '../services/firestore_read_service.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.icon,
    this.collection,
    this.valueStream,
    this.valueText,
    this.subtitle,
    this.trend,
    this.color,
  }) : assert(
         collection != null || valueStream != null,
         'Provide either collection or valueStream.',
       );

  final String title;
  final String? collection;
  final Stream<int>? valueStream;
  final String Function(int value)? valueText;
  final String? subtitle;
  final String? trend;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: StreamBuilder<int>(
          stream:
              valueStream ??
              const FirestoreReadService().collectionCount(collection!),
          builder: (context, snapshot) {
            final count = snapshot.data ?? 0;
            final value = snapshot.hasError
                ? '--'
                : snapshot.hasData
                ? valueText?.call(count) ?? count.toString()
                : '...';

            return Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: accent),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        value,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (subtitle != null || trend != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          trend ?? subtitle!,
                          style: TextStyle(
                            color: trend != null
                                ? const Color(0xFF059669)
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
