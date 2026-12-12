// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mog_final/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async => null,
        );
  });

  testWidgets('goal cards show status based on due date', (
    WidgetTester tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    SharedPreferences.setMockInitialValues({
      'career_goal_items':
          '''
        [
          {"id":1,"name":"No due date","type":"goal"},
          {"id":2,"name":"Later goal","type":"goal","dueDate":"${today.add(const Duration(days: 8)).toIso8601String()}"},
          {"id":3,"name":"Due today","type":"goal","dueDate":"${today.toIso8601String()}"},
          {"id":4,"name":"Past goal","type":"goal","dueDate":"${today.subtract(const Duration(days: 1)).toIso8601String()}"}
        ]
      ''',
    });

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();

    expect(find.text('Ongoing'), findsNWidgets(2));
    expect(find.text('Due soon'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
  });

  testWidgets('completing a goal persists and is preserved when edited', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'career_goal_items':
          '[{"id":1,"name":"Build a portfolio","type":"goal"}]',
    });

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();

    final checkbox = find.byKey(const ValueKey('goal-completion-1'));
    expect(tester.widget<Checkbox>(checkbox).value, isFalse);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
    expect(find.text('Completed'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();

    final reloadedCheckbox = find.byKey(const ValueKey('goal-completion-1'));
    expect(tester.widget<Checkbox>(reloadedCheckbox).value, isTrue);

    await tester.tap(find.byTooltip('Options for Build a portfolio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-name-field')),
      'Finish my portfolio',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Finish my portfolio'), findsOneWidget);
    expect(tester.widget<Checkbox>(reloadedCheckbox).value, isTrue);
  });

  testWidgets('card menus edit and delete goals and folders', (
    WidgetTester tester,
  ) async {
    final dueDate = DateUtils.dateOnly(
      DateTime.now().add(const Duration(days: 10)),
    );
    SharedPreferences.setMockInitialValues({
      'career_goal_items':
          '''
        [
          {"id":1,"name":"Original goal","type":"goal","dueDate":"${dueDate.toIso8601String()}","goalTerm":"shortTerm","description":"Original goal description"},
          {"id":2,"name":"Original folder","type":"folder","description":"Original folder description"}
        ]
      ''',
    });

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options for Original goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-name-field')),
      'Updated goal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('goal-description-field')),
      'Updated goal description',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Updated goal'), findsOneWidget);
    expect(find.text('Updated goal description'), findsOneWidget);
    expect(find.text('Short-term goal'), findsOneWidget);

    await tester.tap(find.byTooltip('Options for Original folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('folder-name-field')),
      'Updated folder',
    );
    await tester.enterText(
      find.byKey(const ValueKey('folder-description-field')),
      'Updated folder description',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Updated folder'), findsOneWidget);
    expect(find.text('Updated folder description'), findsOneWidget);

    await tester.tap(find.byTooltip('Options for Updated goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete goal?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Updated goal'), findsNothing);
    expect(find.text('Updated folder'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('Updated goal'), findsNothing);
    expect(find.text('Updated folder'), findsOneWidget);
    expect(find.text('Updated folder description'), findsOneWidget);
  });

  testWidgets('folders show empty state and support add, move, and remove', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'career_goal_items': '''
        [
          {"id":1,"name":"Standalone goal","type":"goal"},
          {"id":2,"name":"Career folder","type":"folder"},
          {"id":3,"name":"Study folder","type":"folder"}
        ]
      ''',
    });

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Career folder'));
    await tester.pumpAndSettle();

    expect(find.text('This folder is empty.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add-existing-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Standalone goal'));
    await tester.pumpAndSettle();
    expect(find.text('Standalone goal'), findsOneWidget);

    await tester.tap(find.byTooltip('Options for Standalone goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from folder'));
    await tester.pumpAndSettle();
    expect(find.text('This folder is empty.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to goals'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options for Standalone goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study folder').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Study folder'));
    await tester.pumpAndSettle();
    expect(find.text('Standalone goal'), findsOneWidget);
    await tester.tap(find.byTooltip('Options for Standalone goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from folder'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back to goals'));
    await tester.pumpAndSettle();
    expect(find.text('Standalone goal'), findsOneWidget);
  });

  testWidgets('drag handles reorder and persist goal and folder cards', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'career_goal_items': '''
        [
          {"id":1,"name":"First goal","type":"goal"},
          {"id":2,"name":"Second folder","type":"folder"}
        ]
      ''',
    });

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();

    final dragHandle = tester.getCenter(find.byIcon(Icons.drag_handle).first);
    final target = tester.getCenter(find.text('Second folder'));
    await tester.timedDragFrom(
      dragHandle,
      target - dragHandle,
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Second folder')).dy,
      lessThan(tester.getTopLeft(find.text('First goal')).dy),
    );

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Second folder')).dy,
      lessThan(tester.getTopLeft(find.text('First goal')).dy),
    );
  });

  testWidgets('goal terms are optional and can be short or long term', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Create a goal'), findsOneWidget);
    expect(find.text('Create a folder'), findsOneWidget);

    await tester.tap(find.text('Create a goal'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-name-field')),
      'Become a manager',
    );
    await tester.ensureVisible(find.text('Short term'));
    await tester.tap(find.text('Short term'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set due date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('goal-description-field')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('goal-description-field')),
      'Practice public speaking',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Become a manager'), findsOneWidget);
    expect(find.text('Practice public speaking'), findsOneWidget);
    expect(find.text('Short-term goal'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Short-term goal'),
        matching: find.byType(Chip),
      ),
      findsOneWidget,
    );
    final dueDateLabel = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          (widget.data?.startsWith('Due ') ?? false) &&
          widget.data != 'Due soon',
    );
    expect(
      find.ancestor(of: dueDateLabel, matching: find.byType(Chip)),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.text('Due soon')).dy,
      lessThan(tester.getTopLeft(find.text('Short-term goal')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Short-term goal')).dy,
      lessThan(tester.getTopLeft(dueDateLabel).dy),
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data?.startsWith('Due ') ?? false) &&
            widget.data != 'Due soon',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name for this folder.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('folder-name-field')),
      'Leadership',
    );
    await tester.pump();
    expect(find.text('Enter a name for this folder.'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('folder-description-field')),
      'Mentorship and team development',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Leadership'), findsOneWidget);
    expect(find.text('Mentorship and team development'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('Become a manager'), findsOneWidget);
    expect(find.text('Practice public speaking'), findsOneWidget);
    expect(find.text('Leadership'), findsOneWidget);
    expect(find.text('Mentorship and team development'), findsOneWidget);
    expect(find.text('Short-term goal'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data?.startsWith('Due ') ?? false) &&
            widget.data != 'Due soon',
      ),
      findsOneWidget,
    );
  });

  testWidgets('long-term category is selectable and can be omitted', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a goal'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-name-field')),
      'Change careers',
    );
    await tester.ensureVisible(find.text('Long term'));
    await tester.tap(find.text('Long term'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a goal'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-name-field')),
      'Finish this week',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Change careers'), findsOneWidget);
    expect(find.text('Long-term goal'), findsOneWidget);
    expect(find.text('Finish this week'), findsOneWidget);
    expect(find.text('Short-term goal'), findsNothing);
  });
}
