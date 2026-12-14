import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mog_final/models/ai_career_search_model.dart';
import 'package:mog_final/presenters/ai_career_search_presenter.dart';
import 'package:mog_final/views/ai_career_search_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('CSV parser reads quoted fields and numeric job data', () {
    const csv =
        'job_title,country,experience_level,education_level,year,salary,'
        'ai_risk_score,primary_skill,skill_demand_score,job_openings,'
        'ai_risk_category\n'
        '"AI, Researcher",USA,Senior,Master,2026,123456.78,0.42,Python,88,120,'
        'Medium Risk\n';

    final jobs = AICareerSearchModel.parseCsv(csv);

    expect(jobs, hasLength(1));
    expect(jobs.single.jobTitle, 'AI, Researcher');
    expect(jobs.single.salary, 123456.78);
    expect(jobs.single.jobOpenings, 120);
  });

  test('presenter uses the latest non-future year for career insights', () {
    final presenter = AICareerSearchPresenter(
      currentYear: 2026,
      jobs: [
        _job(
          year: 2025,
          country: 'USA',
          salary: 70000,
          risk: 0.3,
          category: 'Low Risk',
          skill: 'Python',
          demand: 80,
          openings: 100,
        ),
        _job(
          country: 'USA',
          salary: 80000,
          risk: 0.6,
          category: 'Medium Risk',
          skill: 'Python',
          demand: 90,
          openings: 50,
        ),
        _job(
          country: 'USA',
          salary: 90000,
          risk: 0.7,
          category: 'High Risk',
          skill: 'Python',
          demand: 70,
          openings: 25,
        ),
        _job(
          country: 'Canada',
          salary: 95000,
          risk: 0.2,
          category: 'Low Risk',
          skill: 'Java',
          demand: 95,
          openings: 200,
        ),
        _job(
          year: 2027,
          country: 'India',
          salary: 60000,
          risk: 0.9,
          category: 'High Risk',
          skill: 'Future Skill',
          demand: 100,
          openings: 10000,
        ),
      ],
    );

    presenter.searchByTitle('data scientist');

    expect(presenter.analysisYear, 2026);
    expect(presenter.matchingJobs, hasLength(3));
    expect(presenter.jobRequirements, hasLength(2));
    final usaRequirements = presenter.jobRequirements.firstWhere(
      (requirement) => requirement.country == 'USA',
    );
    expect(usaRequirements.lowestSalary, 80000);
    expect(usaRequirements.highestSalary, 90000);
    expect(usaRequirements.recordCount, 2);
    expect(presenter.countryRisk.first.country, 'USA');
    expect(presenter.countryRisk.first.averageRiskScore, closeTo(0.65, 0.001));
    expect(presenter.skillDemand.first.skill, 'Java');
    expect(presenter.skillDemand.first.totalOpenings, 200);
    expect(presenter.skillDemand.last.totalOpenings, 75);

    expect(presenter.availableCountries, ['Canada', 'USA']);
    presenter.sortRiskBy(RiskSortOrder.lowToHigh);
    expect(presenter.countryRisk.first.country, 'Canada');
    presenter.filterByCountry('Canada');
    expect(presenter.matchingJobs, hasLength(1));
    expect(presenter.countryRisk.single.country, 'Canada');
    expect(presenter.skillDemand.single.skill, 'Java');
  });

  test('dataset asset loads and exposes current-year records', () async {
    final jobs = await AICareerSearchModel.loadJobs();
    final presenter = AICareerSearchPresenter(jobs: jobs);

    expect(jobs, hasLength(12343));
    expect(presenter.analysisYear, isNotNull);
    expect(
      presenter.matchingJobs.every((job) => job.year == presenter.analysisYear),
      isTrue,
    );
  });

  testWidgets('AI career screen searches roles and shows market comparisons', (
    tester,
  ) async {
    final presenter = AICareerSearchPresenter(
      currentYear: 2026,
      jobs: [
        _job(country: 'USA', openings: 120),
        _job(
          country: 'Canada',
          risk: 0.2,
          category: 'Low Risk',
          skill: 'Java',
          demand: 90,
          openings: 80,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(home: AICareerSearchScreen(presenter: presenter)),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('AI risk by country'), findsOneWidget);
    expect(find.text('Skills with the most openings'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('ai-career-country-filter')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('ai-career-risk-sort')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ai-career-country-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Canada').last);
    await tester.pumpAndSettle();
    expect(presenter.selectedCountry, 'Canada');

    await tester.tap(find.byKey(const ValueKey('ai-career-risk-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Low to high'));
    await tester.pumpAndSettle();
    expect(presenter.riskSortOrder, RiskSortOrder.lowToHigh);

    await tester.enterText(find.byType(TextField), 'Data Scientist');
    await tester.pump();

    expect(find.text('Job requirements'), findsOneWidget);
    expect(find.textContaining('records for matching titles'), findsOneWidget);
    expect(find.textContaining('Salary '), findsWidgets);
  });
}

AICareerJob _job({
  int year = 2026,
  String title = 'Data Scientist',
  String country = 'USA',
  double salary = 80000,
  double risk = 0.5,
  String category = 'Medium Risk',
  String skill = 'Python',
  double demand = 80,
  int openings = 100,
}) {
  return AICareerJob(
    jobTitle: title,
    country: country,
    experienceLevel: 'Senior',
    educationLevel: 'Master',
    year: year,
    salary: salary,
    aiRiskScore: risk,
    primarySkill: skill,
    skillDemandScore: demand,
    jobOpenings: openings,
    aiRiskCategory: category,
  );
}
