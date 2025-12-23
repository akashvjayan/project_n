// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:employee_location_tracking/main.dart';

void main() {
  testWidgets('EmployeeLocationApp builds tracking screen',
      (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const EmployeeLocationApp());

    // Verify that the tracking screen is shown.
    expect(find.text('Employee Location Tracking'), findsOneWidget);
  });
}
