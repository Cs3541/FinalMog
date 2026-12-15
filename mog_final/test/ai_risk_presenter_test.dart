import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mog_final/models/ai_risk_model.dart';
import 'package:mog_final/presenters/ai_risk_presenter.dart';
import 'package:mog_final/views/ai_risk_screen.dart';

void main() {
  test('AI risk is grouped by country and sorted highest risk first', () async {
    final presenter = AiRiskPresenter();
    final comparisons = await presenter.loadPositionRisk('Software Engineer');

    expect(comparisons, isNotEmpty);
    expect(
      comparisons.every(
        (comparison) =>
            comparison.positionTitle == 'Software Engineer' &&
            comparison.records.every(
              (record) => record.title == 'Software Engineer',
            ),
      ),
      isTrue,
    );
    expect(
      comparisons.map((comparison) => comparison.country).toSet(),
      hasLength(comparisons.length),
    );
    for (var index = 1; index < comparisons.length; index++) {
      expect(
        comparisons[index - 1].averageRiskScore,
        greaterThanOrEqualTo(comparisons[index].averageRiskScore),
      );
    }
    expect(comparisons.first, isA<AiRiskModel>());
    expect(comparisons.first.records.first.aiRiskCategory, isNotNull);
  });

  testWidgets('AI risk screen compares countries for a selected position', (
    tester,
  ) async {
    final presenter = AiRiskPresenter();
    final firstCountry = (await presenter.loadPositionRisk('Software Engineer'))
        .first
        .country;
    await tester.pumpWidget(
      MaterialApp(
        home: AiRiskScreen(
          positionTitle: 'Software Engineer',
          presenter: presenter,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('AI Risk'), findsOneWidget);
    expect(find.text('Software Engineer'), findsOneWidget);
    expect(find.textContaining('average AI risk'), findsWidgets);
    expect(find.textContaining('Medium Risk'), findsWidgets);

    await tester.tap(find.text(firstCountry));
    await tester.pumpAndSettle();
    expect(find.text('AI risk score'), findsWidgets);
    expect(find.text('Risk category'), findsWidgets);
    expect(find.text('Job survival class'), findsWidgets);
    expect(find.text('Salary bucket'), findsWidgets);
    expect(find.text('Job openings'), findsWidgets);
  });
}
