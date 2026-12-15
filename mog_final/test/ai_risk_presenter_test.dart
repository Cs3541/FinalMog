import 'package:flutter_test/flutter_test.dart';

import 'package:mog_final/models/career_search_model.dart';
import 'package:mog_final/presenters/ai_risk_presenter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('compares a position across countries using CSV risk records', () async {
    final presenter = AiRiskPresenter();
    await presenter.loadSampleData();

    final summaries = presenter.summariesForJobs([
      const CareerListing(
        title: 'data scientist',
        country: 'USA',
        experienceLevel: 'Senior',
        educationLevel: 'Master',
        year: 2022,
        salary: 61931.03,
        primarySkill: 'Python',
        skillDemandScore: 88,
      ),
    ]);

    expect(summaries.map((summary) => summary.jobTitle).toSet(), {
      'Data Scientist',
    });
    expect(
      summaries.map((summary) => summary.country).toSet(),
      containsAll({'USA', 'Canada', 'India', 'Australia', 'Germany'}),
    );
    for (final summary in summaries) {
      expect(summary.records, isNotEmpty);
      expect(
        summary.averageRiskScore,
        closeTo(
          summary.records
                  .map((record) => record.riskScore)
                  .reduce((a, b) => a + b) /
              summary.records.length,
          0.000001,
        ),
      );
    }

    final usa = summaries.firstWhere((summary) => summary.country == 'USA');
    final sourceRecord = usa.records.firstWhere(
      (record) => record.year == 2022,
    );
    expect(sourceRecord.riskScore, 0.32);
    expect(sourceRecord.riskCategory, 'Medium Risk');
    expect(sourceRecord.jobOpenings, 39158);
    expect(sourceRecord.jobSurvivalClass, 2);
    expect(sourceRecord.salaryBucket, 'High');
  });
}
