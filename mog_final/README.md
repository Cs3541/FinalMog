# mog_final

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## AI Career Insights

The AI Careers tab loads `lib/Jobs - AI Jobs.csv` and follows an MVP structure:

- `models/ai_career_search_model.dart` parses the job dataset.
- `presenters/ai_career_search_presenter.dart` filters roles and summarizes
  requirements, country AI risk, and skill demand.
- `views/ai_career_search_screen.dart` presents the search and comparisons.

Insights use the latest dataset year that is not later than the current year.
Role results show experience, education, and country-specific salary ranges
(the dataset does not specify a salary currency); country risk is averaged by
country, and skills are ranked by total job openings with demand score shown
for context.
