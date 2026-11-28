import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habit_tracker/main.dart';

void main() {
  testWidgets(
    'prototype opens creation screen without persisting sample records',
    (tester) async {
      await tester.pumpWidget(const HabitPreview());
      await tester.pumpAndSettle();
      expect(find.text('DESIGN PREVIEW · FICTIONAL DATA'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Create a habit'), 250);
      await tester.tap(find.text('Create a habit'));
      await tester.pumpAndSettle();
      expect(find.text('Create a habit'), findsOneWidget);
      expect(find.text('Habit name'), findsOneWidget);
    },
  );
  testWidgets('review screens render with enlarged text on a compact phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final concept in ['a', 'b', 'c']) {
      for (final screen in [
        'home',
        'create',
        'templates',
        'details',
        'checkin',
        'weekly',
        'monthly',
        'progress',
        'heatmap',
        'reminders',
        'widget',
        'premium',
        'settings',
        'empty',
        'error',
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 800),
                textScaler: TextScaler.linear(1.25),
              ),
              child: PreviewScreen(
                key: ValueKey(screen),
                screen: screen,
                concept: concept,
                dark: false,
                onScreen: (_) {},
                onTheme: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$concept / $screen');
      }
    }
  });
}
