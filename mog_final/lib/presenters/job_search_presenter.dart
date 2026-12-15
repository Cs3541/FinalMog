import '../models/job_search_model.dart';

class JobSearchPresenter {
  final JobSearchModel _criteria;
  List<JobSearchModel> _allJobs = [];
  List<JobSearchModel> results = [];
  bool isLoading = true;

  JobSearchPresenter(this._criteria);

  List<String> get availableCities {
    final cities = _allJobs
        .map((job) => job.location?.trim() ?? '')
        .where((city) => city.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return cities;
  }

  Future<void> loadJobs() async {
    _allJobs = await JobSearchModel.loadJobs();
    results = _allJobs;
    isLoading = false;
  }

  void search() {
    final minSalary = int.tryParse(_criteria.salaryRange?.trim() ?? '');
    results = _allJobs.where((job) {
      return _matches(job.jobTitle, _criteria.jobTitle) &&
          _matches(job.location, _criteria.location) &&
          _matches(job.company, _criteria.company) &&
          (minSalary == null || (job.maxSalaryK ?? 0) >= minSalary);
    }).toList();
  }

  bool _matches(String? value, String? query) {
    final q = query?.trim().toLowerCase() ?? '';
    if (q.isEmpty) return true;
    return (value ?? '').toLowerCase().contains(q);
  }

  Map<String, dynamic> toJson() {
    return _criteria.toJson();
  }
}