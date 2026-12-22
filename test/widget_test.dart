
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembako_mart/app.dart';

void main() {
  testWidgets('Sembako Mart app renders', (WidgetTester tester) async {
    await tester.pumpWidget(const SembakoMartApp());

    expect(find.text('SEMBAKO MART'), findsOneWidget);

    // Membersihkan widget tree dan membatalkan timer SplashScreen.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
