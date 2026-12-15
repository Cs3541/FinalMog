import 'package:flutter/services.dart';

import '../models/ai_risk_model.dart';
import '../models/career_search_model.dart';
import '../models/csv_row_parser.dart';

class AiRiskPresenter {
  static const _requiredFields = {
    'job_title',
    'country',
    'experience_level',
    'education_level',
    'year',
    'salary',
    'ai_risk_score',
    'primary_skill',
    'skill_demand_score',
    'job_openings',
    'job_survival_class',
    'salary_bucket',
    'ai_risk_category',
  };

  List<AiRiskRecord> _records = const [];

  Future<void> loadSampleData() async {
    final csvText = (await rootBundle.loadString('lib/ai_jobs.csv'))
        .replaceFirst('\uFEFF', '');
    final lines = csvText
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      throw const FormatException('AI risk CSV is empty.');
    }

    final headers = parseCsvRow(lines.first);
    if (!_requiredFields.every(headers.contains)) {
      throw const FormatException('AI risk CSV is missing required columns.');
    }

    final records = <AiRiskRecord>[];
    for (final line in lines.skip(1)) {
      final values = parseCsvRow(line);
      if (values.length != headers.length) {
        throw const FormatException('AI risk CSV row has an unexpected shape.');
      }
      records.add(
        AiRiskRecord.fromCsvRow(
          Map<String, String>.fromIterables(headers, values),
        ),
      );
    }
    _records = List.unmodifiable(records);
  }

  List<AiRiskCountrySummary> summariesForJobs(Iterable<CareerListing> jobs) {
    final jobTitles = jobs.map((job) => job.title.toLowerCase()).toSet();
    final groupedRecords = <String, List<AiRiskRecord>>{};
    for (final record in _records) {
      if (!jobTitles.contains(record.jobTitle.toLowerCase())) continue;
      final key = '${record.jobTitle}\u0000${record.country}';
      groupedRecords.putIfAbsent(key, () => []).add(record);
    }

    final summaries = groupedRecords.values
        .map(
          (records) => AiRiskCountrySummary(
            jobTitle: records.first.jobTitle,
            country: records.first.country,
            records: records,
          ),
        )
        .toList();
    summaries.sort((a, b) {
      final byTitle = a.jobTitle.compareTo(b.jobTitle);
      if (byTitle != 0) return byTitle;
      final byRisk = b.averageRiskScore.compareTo(a.averageRiskScore);
      return byRisk != 0 ? byRisk : a.country.compareTo(b.country);
    });
    return List.unmodifiable(summaries);
  }
}
