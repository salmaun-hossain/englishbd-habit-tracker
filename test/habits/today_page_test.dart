import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habit_tracker/core/storage/habit_database.dart';
import 'package:habit_tracker/production_app.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  testWidgets('creating a daily habit closes the dialog and persists it', (
    tester,
  ) async {
    final store = (await tester.runAsync(
      () => HabitDatabase.open(
        factory: databaseFactoryFfi,
        filePath: inMemoryDatabasePath,
      ),
    ))!;
    await tester.pumpWidget(
      MaterialApp(home: TodayPage(databaseOverride: store)),
    );
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create habit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Read a book');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Read a book'), findsOneWidget);
    final rows = (await tester.runAsync(() => store.activeHabits()))!;
    expect(rows.single['name'], 'Read a book');
    await tester.tap(find.byTooltip('Archive habit'));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Read a book'), findsNothing);
    await tester.tap(find.byTooltip('Archived habits'));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore'));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Read a book'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('count habit can record and reduce partial progress', (
    tester,
  ) async {
    const channel = MethodChannel('englishbd.habit.preview');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => 'Asia/Dhaka');
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final store = (await tester.runAsync(
      () => HabitDatabase.open(
        factory: databaseFactoryFfi,
        filePath: inMemoryDatabasePath,
      ),
    ))!;
    await tester.pumpWidget(
      MaterialApp(home: TodayPage(databaseOverride: store)),
    );
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create habit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Water');
    await tester.tap(find.text('Yes / no'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '2');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 / 2 times'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase progress'));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 times'), findsOneWidget);
    await tester.tap(find.byTooltip('Decrease progress'));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 / 2 times'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
