// Basic Flutter widget test for Grade Tracker app.

import 'package:flutter_test/flutter_test.dart';
import 'package:pr92/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('App loads and shows Semesters screen', (WidgetTester tester) async {
    await tester.pumpWidget(const GradeTrackerApp());
    await tester.pumpAndSettle();

    expect(find.text('Семестри'), findsOneWidget);
  });
}
