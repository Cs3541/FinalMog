import '../models/ai_risk_model.dart';
import '../models/career_search_model.dart';
import 'career_search_presenter.dart';

class AiRiskPresenter {
  AiRiskPresenter({CareerSearchPresenter? careerSearchPresenter})
    : _careerSearchPresenter = careerSearchPresenter ?? CareerSearchPresenter();

  final CareerSearchPresenter _careerSearchPresenter;

  Future<List<AiRiskModel>> loadPositionRisk(String positionTitle) async {
    if (_careerSearchPresenter.listings.isEmpty) {
      await _careerSearchPresenter.loadSampleData();
    }
    final normalizedTitle = positionTitle.trim().toLowerCase();
    final records = _careerSearchPresenter.listings.where(
      (listing) => listing.title.toLowerCase() == normalizedTitle,
    );
    final recordsByCountry = <String, List<CareerListing>>{};
    for (final record in records) {
      recordsByCountry.putIfAbsent(record.country, () => []).add(record);
    }

    final comparisons =
        recordsByCountry.entries
            .map(
              (entry) => AiRiskModel(
                positionTitle: positionTitle,
                country: entry.key,
                records: entry.value,
              ),
            )
            .toList()
          ..sort((first, second) {
            final scoreComparison = second.averageRiskScore.compareTo(
              first.averageRiskScore,
            );
            return scoreComparison != 0
                ? scoreComparison
                : first.country.compareTo(second.country);
          });
    return List.unmodifiable(comparisons);
  }
}
