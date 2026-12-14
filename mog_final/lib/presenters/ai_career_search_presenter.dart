import '../models/ai_career_search_model.dart';

class JobRequirementSummary {
  const JobRequirementSummary({
    required this.jobTitle,
    required this.country,
    required this.experienceLevel,
    required this.educationLevel,
    required this.lowestSalary,
    required this.highestSalary,
    required this.recordCount,
  });

  final String jobTitle;
  final String country;
  final String experienceLevel;
  final String educationLevel;
  final double lowestSalary;
  final double highestSalary;
  final int recordCount;
}

class CountryRiskSummary {
  const CountryRiskSummary({
    required this.country,
    required this.averageRiskScore,
    required this.mostCommonRiskCategory,
    required this.recordCount,
  });

  final String country;
  final double averageRiskScore;
  final String mostCommonRiskCategory;
  final int recordCount;
}

class SkillDemandSummary {
  const SkillDemandSummary({
    required this.skill,
    required this.totalOpenings,
    required this.averageDemandScore,
  });

  final String skill;
  final int totalOpenings;
  final double averageDemandScore;
}

enum RiskSortOrder { lowToHigh, highToLow }

class AICareerSearchPresenter {
  AICareerSearchPresenter({this.jobs = const [], int? currentYear})
    : _currentYear = currentYear ?? DateTime.now().year;

  final int _currentYear;
  List<AICareerJob> jobs;
  String _titleQuery = '';
  String selectedCountry = '';
  RiskSortOrder riskSortOrder = RiskSortOrder.highToLow;
  bool isLoading = false;

  int? get analysisYear {
    final availableYears = jobs
        .where((job) => job.year <= _currentYear)
        .map((job) => job.year);
    if (availableYears.isEmpty) return null;
    return availableYears.reduce(
      (first, second) => first > second ? first : second,
    );
  }

  Future<void> loadJobs() async {
    isLoading = true;
    try {
      jobs = await AICareerSearchModel.loadJobs();
    } finally {
      isLoading = false;
    }
  }

  void searchByTitle(String query) {
    _titleQuery = query.trim().toLowerCase();
  }

  List<String> get availableCountries {
    final year = analysisYear;
    if (year == null) return const [];
    return jobs
        .where((job) => job.year == year)
        .map((job) => job.country)
        .toSet()
        .toList()
      ..sort();
  }

  void filterByCountry(String country) {
    selectedCountry = country;
  }

  void sortRiskBy(RiskSortOrder order) {
    riskSortOrder = order;
  }

  List<AICareerJob> get matchingJobs {
    final year = analysisYear;
    if (year == null) return const [];
    return jobs.where((job) {
      return job.year == year &&
          (selectedCountry.isEmpty || job.country == selectedCountry) &&
          (_titleQuery.isEmpty ||
              job.jobTitle.toLowerCase().contains(_titleQuery));
    }).toList();
  }

  List<JobRequirementSummary> get jobRequirements {
    final grouped = <String, List<AICareerJob>>{};
    for (final job in matchingJobs) {
      final key =
          '${job.jobTitle}\u0000${job.country}\u0000'
          '${job.experienceLevel}\u0000${job.educationLevel}';
      grouped.putIfAbsent(key, () => []).add(job);
    }

    return grouped.values.map((jobs) {
      final first = jobs.first;
      final salaries = jobs.map((job) => job.salary).toList();
      return JobRequirementSummary(
        jobTitle: first.jobTitle,
        country: first.country,
        experienceLevel: first.experienceLevel,
        educationLevel: first.educationLevel,
        lowestSalary: salaries.reduce((a, b) => a < b ? a : b),
        highestSalary: salaries.reduce((a, b) => a > b ? a : b),
        recordCount: jobs.length,
      );
    }).toList()..sort((first, second) {
      final titleOrder = first.jobTitle.compareTo(second.jobTitle);
      if (titleOrder != 0) return titleOrder;
      final countryOrder = first.country.compareTo(second.country);
      if (countryOrder != 0) return countryOrder;
      final levelOrder = first.experienceLevel.compareTo(
        second.experienceLevel,
      );
      return levelOrder != 0
          ? levelOrder
          : first.educationLevel.compareTo(second.educationLevel);
    });
  }

  List<CountryRiskSummary> get countryRisk {
    final grouped = <String, List<AICareerJob>>{};
    for (final job in matchingJobs) {
      grouped.putIfAbsent(job.country, () => []).add(job);
    }

    return grouped.entries.map((entry) {
      final jobs = entry.value;
      final categories = <String, int>{};
      for (final job in jobs) {
        categories.update(
          job.aiRiskCategory,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
      final commonCategory = categories.entries.reduce(
        (first, second) => first.value >= second.value ? first : second,
      );
      return CountryRiskSummary(
        country: entry.key,
        averageRiskScore:
            jobs.map((job) => job.aiRiskScore).reduce((a, b) => a + b) /
            jobs.length,
        mostCommonRiskCategory: commonCategory.key,
        recordCount: jobs.length,
      );
    }).toList()..sort((first, second) {
      final comparison = first.averageRiskScore.compareTo(
        second.averageRiskScore,
      );
      return riskSortOrder == RiskSortOrder.lowToHigh
          ? comparison
          : -comparison;
    });
  }

  List<SkillDemandSummary> get skillDemand {
    final grouped = <String, List<AICareerJob>>{};
    for (final job in matchingJobs) {
      grouped.putIfAbsent(job.primarySkill, () => []).add(job);
    }

    return grouped.entries.map((entry) {
      final jobs = entry.value;
      return SkillDemandSummary(
        skill: entry.key,
        totalOpenings: jobs.fold(0, (total, job) => total + job.jobOpenings),
        averageDemandScore:
            jobs.map((job) => job.skillDemandScore).reduce((a, b) => a + b) /
            jobs.length,
      );
    }).toList()..sort((first, second) {
      final openingsOrder = second.totalOpenings.compareTo(first.totalOpenings);
      return openingsOrder != 0
          ? openingsOrder
          : second.averageDemandScore.compareTo(first.averageDemandScore);
    });
  }
}
