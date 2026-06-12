import 'package:dash/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SmartPark theme smoke test', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Text('SmartPark Admin')),
      ),
    );

    expect(find.text('SmartPark Admin'), findsOneWidget);
  });
}
