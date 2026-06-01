import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gsys_app/main.dart';

void main() {
  testWidgets('Home page opens student login form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('GSYS'), findsWidgets);
    expect(find.text('Welcome to GSYS'), findsOneWidget);
    expect(find.text('Student Login'), findsOneWidget);
    expect(find.text('Guardian Login'), findsOneWidget);

    await tester.tap(find.text('Student Login'));
    await tester.pumpAndSettle();

    expect(find.text('Student Login'), findsOneWidget);
    expect(find.text('Email or username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.byType(FilledButton), findsOneWidget);
  });
}
