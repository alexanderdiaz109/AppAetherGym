import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aether_gym/main.dart';

void main() {
  testWidgets('Aether Gym App Smoke Test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AetherGymApp());

    // Verify that the title 'AETHER' exists.
    expect(find.text('AETHER'), findsOneWidget);
  });
}
