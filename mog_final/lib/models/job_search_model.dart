//module for job search model
class JobSearchModel {
  String? company;
  String? jobTitle;
  String? location;
  String? salaryRange;

  JobSearchModel({
    this.company,
    this.jobTitle,
    this.location,
    this.salaryRange,
  });

  // Method to convert JobSearchModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'company': company,
      'jobTitle': jobTitle,
      'location': location,
      'salaryRange': salaryRange,
    };
  }

  // Method to create JobSearchModel from CSV file (jobs.csv) with columns: company, jobTitle, location, salaryRange and header row
  factory JobSearchModel.fromCsv(Map<String, String> csvRow) {
    return JobSearchModel(
      company: csvRow['company'],
      jobTitle: csvRow['jobTitle'],
      location: csvRow['location'],
      salaryRange: csvRow['salaryRange'],
    );
  }
}