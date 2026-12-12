import 'package:flutter/services.dart' show rootBundle;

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

  Map<String, dynamic> toJson() {
    return {
      'company': company,
      'jobTitle': jobTitle,
      'location': location,
      'salaryRange': salaryRange,
    };
  }

  factory JobSearchModel.fromCsvRow(List<String> row) {
    return JobSearchModel(
      company: row.isNotEmpty ? row[0] : '',
      jobTitle: row.length > 1 ? row[1] : '',
      location: row.length > 2 ? row[2] : '',
      salaryRange: row.length > 3 ? row[3] : '',
    );
  }

  int? get maxSalaryK {
    final matches = RegExp(r'\$(\d+)K').allMatches(salaryRange ?? '');
    if (matches.isEmpty) return null;
    return matches.map((m) => int.parse(m.group(1)!)).reduce((a, b) => a > b ? a : b);
  }

  static Future<List<JobSearchModel>> loadJobs() async {
    final data = await rootBundle.loadString('lib/jobs.csv');
    return data
        .split(RegExp(r'\r?\n'))
        .skip(1)
        .where((line) => line.trim().isNotEmpty)
        .map((line) => JobSearchModel.fromCsvRow(_parseCsvLine(line)))
        .toList();
  }

  static List<String> _parseCsvLine(String line) {
    final fields = <String>[];
    final buffer = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (c == ',' && !inQuotes) {
        fields.add(buffer.toString().trim());
        buffer.clear();
      } else {
        buffer.write(c);
      }
    }
    fields.add(buffer.toString().trim());
    return fields;
  }
}