import 'package:flutter/foundation.dart';

@immutable
class CareerListing {
  final String title;
  final String country;
  final String experienceLevel;
  final String educationLevel;
  final int year;
  final double salary;

  const CareerListing({
    required this.title,
    required this.country,
    required this.experienceLevel,
    required this.educationLevel,
    required this.year,
    required this.salary,
  });

  factory CareerListing.fromJson(Map<String, dynamic> json) {
    return CareerListing(
      title: json['job_title'] as String? ?? '',
      country: json['country'] as String? ?? '',
      experienceLevel: json['experience_level'] as String? ?? '',
      educationLevel: json['education_level'] as String? ?? '',
      year: (json['year'] as num?)?.toInt() ?? 0,
      salary: (json['salary'] as num?)?.toDouble() ?? 0,
    );
  }
}

