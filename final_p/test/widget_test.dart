import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:final_p/main.dart';  // Your app

void main() {
  testWidgets('BBLF App loads HomePage', (WidgetTester tester) async {
    // Build our app and trigger a frame
    await tester.pumpWidget(const BBLFApp());

    // Verify app bar exists
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('BBLF'), findsOneWidget);

    // Verify loading indicator shows initially
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Simulate API call completion (after a few pumps)
    await tester.pumpAndSettle();
  });
}
