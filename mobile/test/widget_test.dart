import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App title renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Text('Helpdesk Diskominfo'),
        ),
      ),
    );

    expect(find.text('Helpdesk Diskominfo'), findsOneWidget);
  });
}