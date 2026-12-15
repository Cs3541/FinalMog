import 'package:flutter/foundation.dart';

@immutable
class AiRiskRecord {
  const AiRiskRecord({
    required this.jobTitle,
    required this.country,
    required this.experienceLevel,
    required this.educationLevel,
    required this.year,
    required this.salary,
    required this.riskScore,
    required this.primarySkill,
    required this.skillDemandScore,
    required this.jobOpenings,
    required this.jobSurvivalClass,
    required this.salaryBucket,
    required this.riskCategory,
  });

  final String jobTitle;
  final String country;
  final String experienceLevel;
  final String educationLevel;
  final int year;
  final double salary;
  final double riskScore;
  final String primarySkill;
  final int skillDemandScore;
  final int jobOpenings;
  final int jobSurvivalClass;
  final String salaryBucket;
  final String riskCategory;

  factory AiRiskRecord.fromCsvRow(Map<String, String> row) {
    String requiredField(String name) {
      final value = row[name];
      if (value == null || value.trim().isEmpty) {
        throw FormatException('Missing required AI risk CSV field: $name');
      }
      return value.trim();
    }

    final riskScore = double.parse(requiredField('ai_risk_score'));
    if (!riskScore.isFinite || riskScore < 0 || riskScore > 1) {
      throw const FormatException('AI risk score must be between 0 and 1.');
    }
    return AiRiskRecord(
      jobTitle: requiredField('job_title'),
      country: requiredField('country'),
      experienceLevel: requiredField('experience_level'),
      educationLevel: requiredField('education_level'),
      year: int.parse(requiredField('year')),
      salary: double.parse(requiredField('salary')),
      riskScore: riskScore,
      primarySkill: requiredField('primary_skill'),
      skillDemandScore: int.parse(requiredField('skill_demand_score')),
      jobOpenings: int.parse(requiredField('job_openings')),
      jobSurvivalClass: int.parse(requiredField('job_survival_class')),
      salaryBucket: requiredField('salary_bucket'),
      riskCategory: requiredField('ai_risk_category'),
    );
  }
}

@immutable
class AiRiskCountrySummary {
  AiRiskCountrySummary({
    required this.jobTitle,
    required this.country,
    required List<AiRiskRecord> records,
  }) : records = List.unmodifiable(records);

  final String jobTitle;
  final String country;
  final List<AiRiskRecord> records;

  double get averageRiskScore =>
      records.map((record) => record.riskScore).reduce((a, b) => a + b) /
      records.length;

  double get minimumRiskScore =>
      records.map((record) => record.riskScore).reduce((a, b) => a < b ? a : b);

  double get maximumRiskScore =>
      records.map((record) => record.riskScore).reduce((a, b) => a > b ? a : b);

  String get mostCommonRiskCategory {
    final categoryCounts = <String, int>{};
    for (final record in records) {
      categoryCounts.update(
        record.riskCategory,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    return categoryCounts.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
  }
}
