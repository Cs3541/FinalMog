import 'package:flutter/services.dart';

import '../models/career_search_model.dart';

class CareerSearchPresenter {
  static const _requiredFields = {
    'job_title',
    'country',
    'experience_level',
    'education_level',
    'year',
    'salary',
    'primary_skill',
    'skill_demand_score',
    'ai_risk_score',
    'ai_risk_category',
    'job_survival_class',
    'salary_bucket',
    'job_openings',
  };

  List<CareerListing> _listings = const [];

  int get listingCount => _listings.length;
  List<CareerListing> get listings => _listings;

  List<String> get countries => _options((listing) => listing.country);
  List<String> get experienceLevels =>
      _options((listing) => listing.experienceLevel);
  List<String> get educationLevels =>
      _options((listing) => listing.educationLevel);
  List<String> get primarySkills => _options((listing) => listing.primarySkill);

  int? get minimumSkillDemandScore =>
      _skillDemandScore((a, b) => a < b ? a : b);
  int? get maximumSkillDemandScore =>
      _skillDemandScore((a, b) => a > b ? a : b);

  Future<void> loadSampleData() async {
    final csvText = (await rootBundle.loadString('lib/ai_jobs.csv'))
        .replaceFirst('\uFEFF', '');
    final lines = csvText
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      throw const FormatException('AI jobs CSV is empty');
    }

    final headers = _parseCsvLine(lines.first);
    if (!_requiredFields.every(headers.contains)) {
      throw const FormatException('AI jobs CSV is missing required columns');
    }

    final listings = <CareerListing>[];
    for (final line in lines.skip(1)) {
      final values = _parseCsvLine(line);
      if (values.length != headers.length) {
        throw const FormatException('AI jobs CSV row has an unexpected shape');
      }
      listings.add(
        CareerListing.fromCsvRow(
          Map<String, String>.fromIterables(headers, values),
        ),
      );
    }
    _listings = List.unmodifiable(listings);
  }

  List<CareerListing> search(
    String query, {
    String? country,
    String? experienceLevel,
    String? educationLevel,
    String? primarySkill,
    int? minSkillDemandScore,
    int? maxSkillDemandScore,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty &&
        country == null &&
        experienceLevel == null &&
        educationLevel == null &&
        primarySkill == null &&
        minSkillDemandScore == null &&
        maxSkillDemandScore == null) {
      return const [];
    }

    return _listings
        .where(
          (listing) =>
              (normalizedQuery.isEmpty ||
                  listing.title.toLowerCase().contains(normalizedQuery)) &&
              _matches(listing.country, country) &&
              _matches(listing.experienceLevel, experienceLevel) &&
              _matches(listing.educationLevel, educationLevel) &&
              _matches(listing.primarySkill, primarySkill) &&
              (minSkillDemandScore == null ||
                  listing.skillDemandScore >= minSkillDemandScore) &&
              (maxSkillDemandScore == null ||
                  listing.skillDemandScore <= maxSkillDemandScore),
        )
        .toList(growable: false);
  }

  int? _skillDemandScore(int Function(int, int) select) {
    if (_listings.isEmpty) return null;
    return _listings.map((listing) => listing.skillDemandScore).reduce(select);
  }

  List<String> _options(String Function(CareerListing) select) {
    return _listings
        .map(select)
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  bool _matches(String value, String? selected) {
    return selected == null || value.toLowerCase() == selected.toLowerCase();
  }

  List<String> _parseCsvLine(String line) {
    final fields = <String>[];
    final buffer = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final character = line[i];
      if (character == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (character == ',' && !inQuotes) {
        fields.add(buffer.toString().trim());
        buffer.clear();
      } else {
        buffer.write(character);
      }
    }
    fields.add(buffer.toString().trim());
    return fields;
  }
}
