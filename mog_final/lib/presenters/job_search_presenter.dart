import '../models/job_search_model.dart';

class JobSearchPresenter {
  final JobSearchModel _jobSearchModel;

  JobSearchPresenter(this._jobSearchModel);

  // Method to get job title
  String? get jobTitle => _jobSearchModel.jobTitle;

  // Method to get location
  String? get location => _jobSearchModel.location;

  // Method to get company
  String? get company => _jobSearchModel.company;

  // Method to get job type
  String? get jobType => _jobSearchModel.jobType;

  // Method to get salary range
  String? get salaryRange => _jobSearchModel.salaryRange;

  // Method to convert presenter data to JSON
  Map<String, dynamic> toJson() {
    return _jobSearchModel.toJson();
  }
}