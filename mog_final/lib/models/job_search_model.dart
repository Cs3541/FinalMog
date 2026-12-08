//module for job search model
class JobSearchModel {
  String? jobTitle;
  String? location;
  String? company;
  String? jobType;
  String? salaryRange;

  JobSearchModel({
    this.jobTitle,
    this.location,
    this.company,
    this.jobType,
    this.salaryRange,
  });

  // Method to convert JobSearchModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'jobTitle': jobTitle,
      'location': location,
      'company': company,
      'jobType': jobType,
      'salaryRange': salaryRange,
    };
  }

  // Method to create JobSearchModel from JSON
  factory JobSearchModel.fromJson(Map<String, dynamic> json) {
    return JobSearchModel(
      jobTitle: json['jobTitle'],
      location: json['location'],
      company: json['company'],
      jobType: json['jobType'],
      salaryRange: json['salaryRange'],
    );
  }
}