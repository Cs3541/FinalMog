import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mog_final/models/career_search_model.dart';
import 'package:mog_final/models/saved_ai_jobs_model.dart';
import 'package:mog_final/presenters/career_search_presenter.dart';
import 'package:mog_final/views/career_search_screen.dart';
import 'package:mog_final/views/saved_ai_jobs_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('career listings load their primary skill and demand score', () async {
    final presenter = CareerSearchPresenter();
    await presenter.loadSampleData();

    final listing = presenter.search('Software Engineer').first;
    expect(listing.primarySkill, 'Java');
    expect(listing.skillDemandScore, 80);
  });

  test('career search filters by primary skill and demand range', () async {
    final presenter = CareerSearchPresenter();
    await presenter.loadSampleData();

    final results = presenter.search(
      'Software Engineer',
      primarySkill: 'Java',
      minSkillDemandScore: 80,
      maxSkillDemandScore: 80,
    );

    expect(results, isNotEmpty);
    expect(
      results.every(
        (listing) =>
            listing.primarySkill == 'Java' && listing.skillDemandScore == 80,
      ),
      isTrue,
    );
    expect(presenter.primarySkills, contains('Java'));
    expect(presenter.minimumSkillDemandScore, 60);
    expect(presenter.maximumSkillDemandScore, 99);
  });

  testWidgets('career results show the primary skill red and unbolded', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CareerSearchScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Software Engineer');
    await tester.pump();

    final skillLine = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText() == 'Primary skill: Java',
      ),
    );
    final skillText = (skillLine.text as TextSpan).children!.single as TextSpan;
    final skillSpan = skillText.children!.last as TextSpan;
    expect(skillSpan.style?.color, Colors.red);
    expect(skillSpan.style?.fontWeight, isNull);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText() == 'Skill demand score: 80',
      ),
      findsWidgets,
    );
  });

  testWidgets('career filters include skills and a demand range', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CareerSearchScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.tap(find.text('Filter jobs'));
    await tester.pumpAndSettle();

    expect(find.text('Primary skill'), findsOneWidget);
    expect(find.byType(RangeSlider), findsOneWidget);
  });

  test('saved AI jobs persist and do not duplicate records', () async {
    const listing = CareerListing(
      title: 'Software Engineer',
      country: 'USA',
      experienceLevel: 'Senior',
      educationLevel: 'Bachelor',
      year: 2025,
      salary: 100000,
      primarySkill: 'Java',
      skillDemandScore: 80,
    );
    final model = SavedAiJobsModel();

    await model.add(listing);
    await model.add(listing);

    final savedJobs = await model.load();
    expect(savedJobs, hasLength(1));
    expect(savedJobs.single.id, listing.id);

    await model.remove(listing);
    expect(await model.load(), isEmpty);
  });

  testWidgets('AI jobs can be saved and opened on the saved jobs page', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CareerSearchScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Software Engineer');
    await tester.pump();
    await tester.tap(find.byTooltip('Save AI job').first);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(find.byTooltip('Remove saved AI job'), findsWidgets);

    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byTooltip(RegExp(r'^Saved AI jobs')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('Saved AI Jobs'), findsOneWidget);
    expect(find.text('Software Engineer'), findsWidgets);
  });

  testWidgets('AI jobs can be compared from the search screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CareerSearchScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    final searchField = find.byType(TextField);
    await tester.enterText(searchField, 'Software Engineer');
    await tester.pump();
    var compareButton = find.byTooltip('Add to comparison').first;
    await tester.ensureVisible(compareButton);
    await tester.tap(compareButton);
    await tester.pump();

    await tester.enterText(searchField, 'Data Scientist');
    await tester.pump();
    compareButton = find.byTooltip('Add to comparison').first;
    await tester.ensureVisible(compareButton);
    await tester.tap(compareButton);
    await tester.pump();

    await tester.tap(find.byTooltip('Compare selected AI jobs (2/2)'));
    await tester.pumpAndSettle();

    expect(find.text('Compare AI Jobs'), findsOneWidget);
    expect(find.text('Skill demand score'), findsOneWidget);
  });

  testWidgets('career search opens AI risk for currently shown job titles', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CareerSearchScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Software Engineer');
    await tester.pump();

    await tester.tap(find.byTooltip(RegExp('Show AI risk for shown jobs')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('AI Risk by Country'), findsOneWidget);
    expect(find.text('India'), findsOneWidget);
    expect(find.text('USA'), findsOneWidget);
  });

  testWidgets('saved AI jobs can be compared from the saved jobs screen', (
    tester,
  ) async {
    final model = SavedAiJobsModel();
    await model.add(
      const CareerListing(
        title: 'Software Engineer',
        country: 'USA',
        experienceLevel: 'Senior',
        educationLevel: 'Bachelor',
        year: 2025,
        salary: 100000,
        primarySkill: 'Java',
        skillDemandScore: 80,
      ),
    );
    await model.add(
      const CareerListing(
        title: 'Data Scientist',
        country: 'Canada',
        experienceLevel: 'Mid',
        educationLevel: 'Master',
        year: 2024,
        salary: 95000,
        primarySkill: 'Python',
        skillDemandScore: 92,
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: SavedAiJobsScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Add to comparison').first);
    await tester.pump();
    await tester.tap(find.byTooltip('Add to comparison').first);
    await tester.pump();
    await tester.tap(find.byTooltip('Compare selected AI jobs (2/2)'));
    await tester.pumpAndSettle();

    expect(find.text('Compare AI Jobs'), findsOneWidget);
    expect(find.text('Primary skill'), findsOneWidget);
  });

  testWidgets('saved AI jobs open their AI risk country comparison', (
    tester,
  ) async {
    await SavedAiJobsModel().add(
      const CareerListing(
        title: 'Software Engineer',
        country: 'USA',
        experienceLevel: 'Senior',
        educationLevel: 'Bachelor',
        year: 2025,
        salary: 100000,
        primarySkill: 'Java',
        skillDemandScore: 80,
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: SavedAiJobsScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.tap(find.text('AI risk'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('AI Risk by Country'), findsOneWidget);
    expect(find.text('India'), findsOneWidget);
    expect(find.text('USA'), findsOneWidget);
  });
}
