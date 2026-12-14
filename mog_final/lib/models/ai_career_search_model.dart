import 'package:flutter/services.dart' show rootBundle;

class AICareerJob {
  const AICareerJob({
    required this.jobTitle,
    required this.country,
    required this.experienceLevel,
    required this.educationLevel,
    required this.year,
    required this.salary,
    required this.aiRiskScore,
    required this.primarySkill,
    required this.skillDemandScore,
    required this.jobOpenings,
    required this.aiRiskCategory,
  });

  final String jobTitle;
  final String country;
  final String experienceLevel;
  final String educationLevel;
  final int year;
  final double salary;
  final double aiRiskScore;
  final String primarySkill;
  final double skillDemandScore;
  final int jobOpenings;
  final String aiRiskCategory;

  factory AICareerJob.fromCsvRow(Map<String, String> row) {
    String requiredValue(String key) {
      final value = row[key]?.trim();
      if (value == null || value.isEmpty) {
        throw FormatException('Missing "$key" value in AI jobs CSV row.');
      }
      return value;
    }

    double requiredDouble(String key) => double.parse(requiredValue(key));
    int requiredInt(String key) => int.parse(requiredValue(key));

    return AICareerJob(
      jobTitle: requiredValue('job_title'),
      country: requiredValue('country'),
      experienceLevel: requiredValue('experience_level'),
      educationLevel: requiredValue('education_level'),
      year: requiredInt('year'),
      salary: requiredDouble('salary'),
      aiRiskScore: requiredDouble('ai_risk_score'),
      primarySkill: requiredValue('primary_skill'),
      skillDemandScore: requiredDouble('skill_demand_score'),
      jobOpenings: requiredInt('job_openings'),
      aiRiskCategory: requiredValue('ai_risk_category'),
    );
  }
}

class AICareerSearchModel {
  static const assetPath = 'lib/Jobs - AI Jobs.csv';

  static Future<List<AICareerJob>> loadJobs() async {
    final csv = await rootBundle.loadString(assetPath);
    return parseCsv(csv);
  }

  static List<AICareerJob> parseCsv(String csv) {
    final rows = _parseCsvRows(csv);
    if (rows.isEmpty) {
      throw const FormatException('The AI jobs CSV is empty.');
    }

    final headers = rows.first;
    if (headers.isNotEmpty) {
      headers[0] = headers[0].replaceFirst('\uFEFF', '');
    }
    final headerIndexes = <String, int>{
      for (var index = 0; index < headers.length; index++)
        headers[index]: index,
    };
    const requiredHeaders = [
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
      'ai_risk_category',
    ];
    for (final header in requiredHeaders) {
      if (!headerIndexes.containsKey(header)) {
        throw FormatException('The AI jobs CSV is missing "$header".');
      }
    }

    final jobs = <AICareerJob>[];
    for (var rowNumber = 1; rowNumber < rows.length; rowNumber++) {
      final values = rows[rowNumber];
      if (values.every((value) => value.trim().isEmpty)) continue;
      if (values.length != headers.length) {
        throw FormatException(
          'Invalid AI jobs CSV row ${rowNumber + 1}: '
          'expected ${headers.length} columns, found ${values.length}.',
        );
      }

      final row = <String, String>{
        for (final header in requiredHeaders)
          header: values[headerIndexes[header]!],
      };
      try {
        jobs.add(AICareerJob.fromCsvRow(row));
      } on FormatException catch (error) {
        throw FormatException(
          'Invalid AI jobs CSV row ${rowNumber + 1}: $error',
        );
      }
    }
    return jobs;
  }

  static List<List<String>> _parseCsvRows(String csv) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    void finishField() {
      row.add(field.toString().trim());
      field.clear();
    }

    void finishRow() {
      finishField();
      rows.add(row);
      row = <String>[];
    }

    for (var index = 0; index < csv.length; index++) {
      final character = csv[index];
      if (character == '"') {
        if (inQuotes && index + 1 < csv.length && csv[index + 1] == '"') {
          field.write('"');
          index++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (character == ',' && !inQuotes) {
        finishField();
      } else if ((character == '\n' || character == '\r') && !inQuotes) {
        if (character == '\r' &&
            index + 1 < csv.length &&
            csv[index + 1] == '\n') {
          index++;
        }
        finishRow();
      } else {
        field.write(character);
      }
    }

    if (field.length > 0 || row.isNotEmpty) finishRow();
    if (inQuotes) {
      throw const FormatException('The AI jobs CSV has an unclosed quote.');
    }
    return rows;
  }
}
