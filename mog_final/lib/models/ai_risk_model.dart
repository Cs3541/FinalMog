import 'package:flutter/foundation.dart';

import 'career_search_model.dart';

@immutable
class AiRiskModel {
  AiRiskModel({
    required this.positionTitle,
    required this.country,
    required List<CareerListing> records,
  }) : records = List.unmodifiable(records) {
    if (records.isEmpty ||
        records.any(
          (record) =>
              record.aiRiskScore == null ||
              record.title.toLowerCase() != positionTitle.toLowerCase() ||
              record.country != country,
        )) {
      throw ArgumentError(
        'AI risk records must match their position and country.',
      );
    }
  }

  final String positionTitle;
  final String country;
  final List<CareerListing> records;

  double get averageRiskScore =>
      records.map((record) => record.aiRiskScore!).reduce((a, b) => a + b) /
      records.length;

  String get riskCategory {
    if (averageRiskScore < 0.3) return 'Low Risk';
    if (averageRiskScore < 0.6) return 'Medium Risk';
    return 'High Risk';
  }
}
