import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/career_search_model.dart';

class CareerSearchPresenter {
  List<CareerListing> _listings = const [];

  int get listingCount => _listings.length;

  List<String> get countries => _options((listing) => listing.country);
  List<String> get experienceLevels =>
      _options((listing) => listing.experienceLevel);
  List<String> get educationLevels =>
      _options((listing) => listing.educationLevel);

  Future<void> loadSampleData() async {
    final jsonText = await rootBundle.loadString('assets/ai_jobs.json');
    final decoded = jsonDecode(jsonText) as List<dynamic>;
    _listings = List.unmodifiable(
      decoded.map(
        (row) => CareerListing.fromJson(Map<String, dynamic>.from(row as Map)),
      ),
    );
  }

  List<CareerListing> search(
    String query, {
    String? country,
    String? experienceLevel,
    String? educationLevel,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty &&
        country == null &&
        experienceLevel == null &&
        educationLevel == null) {
      return const [];
    }

    return _listings
        .where(
          (listing) =>
              (normalizedQuery.isEmpty ||
                  listing.title.toLowerCase().contains(normalizedQuery)) &&
              _matches(listing.country, country) &&
              _matches(listing.experienceLevel, experienceLevel) &&
              _matches(listing.educationLevel, educationLevel),
        )
        .toList(growable: false);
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
}
