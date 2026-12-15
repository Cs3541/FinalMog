import 'dart:convert';

import 'package:flutter/foundation.dart';

@immutable
class CareerListing {
  final String title;
  final String country;
  final String experienceLevel;
  final String educationLevel;
  final int year;
  final double salary;
  final String primarySkill;
  final int skillDemandScore;
  final double? aiRiskScore;
  final String? aiRiskCategory;
  final int? jobSurvivalClass;
  final String? salaryBucket;
  final int? jobOpenings;

  const CareerListing({
    required this.title,
    required this.country,
    required this.experienceLevel,
    required this.educationLevel,
    required this.year,
    required this.salary,
    required this.primarySkill,
    required this.skillDemandScore,
    this.aiRiskScore,
    this.aiRiskCategory,
    this.jobSurvivalClass,
    this.salaryBucket,
    this.jobOpenings,
  });

  String get id => jsonEncode(toJson());

  Map<String, Object?> toJson() => {
    'title': title,
    'country': country,
    'experienceLevel': experienceLevel,
    'educationLevel': educationLevel,
    'year': year,
    'salary': salary,
    'primarySkill': primarySkill,
    'skillDemandScore': skillDemandScore,
    'aiRiskScore': aiRiskScore,
    'aiRiskCategory': aiRiskCategory,
    'jobSurvivalClass': jobSurvivalClass,
    'salaryBucket': salaryBucket,
    'jobOpenings': jobOpenings,
  };

  factory CareerListing.fromJson(Map<String, dynamic> json) {
    final title = json['title'];
    final country = json['country'];
    final experienceLevel = json['experienceLevel'];
    final educationLevel = json['educationLevel'];
    final year = json['year'];
    final salary = json['salary'];
    final primarySkill = json['primarySkill'];
    final skillDemandScore = json['skillDemandScore'];
    final aiRiskScore = json['aiRiskScore'];
    final aiRiskCategory = json['aiRiskCategory'];
    final jobSurvivalClass = json['jobSurvivalClass'];
    final salaryBucket = json['salaryBucket'];
    final jobOpenings = json['jobOpenings'];
    if (title is! String ||
        country is! String ||
        experienceLevel is! String ||
        educationLevel is! String ||
        year is! num ||
        salary is! num ||
        primarySkill is! String ||
        skillDemandScore is! num ||
        (aiRiskScore != null && aiRiskScore is! num) ||
        (aiRiskCategory != null && aiRiskCategory is! String) ||
        (jobSurvivalClass != null && jobSurvivalClass is! num) ||
        (salaryBucket != null && salaryBucket is! String) ||
        (jobOpenings != null && jobOpenings is! num)) {
      throw const FormatException('Saved AI job has invalid fields.');
    }

    return CareerListing(
      title: title,
      country: country,
      experienceLevel: experienceLevel,
      educationLevel: educationLevel,
      year: year.toInt(),
      salary: salary.toDouble(),
      primarySkill: primarySkill,
      skillDemandScore: skillDemandScore.toInt(),
      aiRiskScore: (aiRiskScore as num?)?.toDouble(),
      aiRiskCategory: aiRiskCategory as String?,
      jobSurvivalClass: (jobSurvivalClass as num?)?.toInt(),
      salaryBucket: salaryBucket as String?,
      jobOpenings: (jobOpenings as num?)?.toInt(),
    );
  }

  factory CareerListing.fromCsvRow(Map<String, String> row) {
    String requiredField(String name) {
      final value = row[name];
      if (value == null || value.trim().isEmpty) {
        throw FormatException('Missing required AI jobs CSV field: $name');
      }
      return value.trim();
    }

    return CareerListing(
      title: requiredField('job_title'),
      country: requiredField('country'),
      experienceLevel: requiredField('experience_level'),
      educationLevel: requiredField('education_level'),
      year: int.parse(requiredField('year')),
      salary: double.parse(requiredField('salary')),
      primarySkill: requiredField('primary_skill'),
      skillDemandScore: int.parse(requiredField('skill_demand_score')),
      aiRiskScore: double.parse(requiredField('ai_risk_score')),
      aiRiskCategory: requiredField('ai_risk_category'),
      jobSurvivalClass: int.parse(requiredField('job_survival_class')),
      salaryBucket: requiredField('salary_bucket'),
      jobOpenings: int.parse(requiredField('job_openings')),
    );
  }
}
