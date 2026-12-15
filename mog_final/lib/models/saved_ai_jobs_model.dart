import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'career_search_model.dart';

class SavedAiJobsModel {
  static const _storageKey = 'saved_ai_jobs';

  Future<List<CareerListing>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedJobs = preferences.getString(_storageKey);
    if (savedJobs == null) return const [];

    final decoded = jsonDecode(savedJobs);
    if (decoded is! List) {
      throw const FormatException('Saved AI jobs are not a list.');
    }
    return decoded
        .map((job) {
          if (job is! Map) {
            throw const FormatException('Saved AI job is not an object.');
          }
          return CareerListing.fromJson(Map<String, dynamic>.from(job));
        })
        .toList(growable: false);
  }

  Future<List<CareerListing>> add(CareerListing job) async {
    final jobs = await load();
    if (jobs.any((savedJob) => savedJob.id == job.id)) {
      return jobs;
    }
    return _save([...jobs, job]);
  }

  Future<List<CareerListing>> remove(CareerListing job) async {
    final jobs = await load();
    final updatedJobs = jobs
        .where((savedJob) => savedJob.id != job.id)
        .toList();
    if (updatedJobs.length == jobs.length) return jobs;
    return _save(updatedJobs);
  }

  Future<List<CareerListing>> _save(List<CareerListing> jobs) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(jobs.map((job) => job.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Could not save your AI jobs on this device.');
    }
    return List.unmodifiable(jobs);
  }
}
