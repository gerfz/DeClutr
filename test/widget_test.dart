// This is a basic Flutter widget test for DeClutr app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:declutr/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Initialize SharedPreferences for testing
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(prefs: prefs));

    // Verify that the app launches
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
