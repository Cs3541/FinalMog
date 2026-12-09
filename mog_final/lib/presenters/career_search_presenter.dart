import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/career_search_model.dart';

class CareerSearchPresenter {
  List<CareerListing> _listings = const [];

  int get listingCount => _listings.length;

  Future<void> loadSampleData() async {
    final jsonText = await rootBundle.loadString('assets/ai_jobs.json');
    final decoded = jsonDecode(jsonText) as List<dynamic>;
    _listings = List.unmodifiable(
      decoded.map(
        (row) => CareerListing.fromJson(
          Map<String, dynamic>.from(row as Map),
        ),
      ),
    );
  }

  List<CareerListing> search(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return const [];
    }

    return _listings
        .where(
          (listing) => listing.title.toLowerCase().contains(normalizedQuery),
        )
        .toList(growable: false);
  }
}

