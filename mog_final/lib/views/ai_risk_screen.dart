import 'dart:async';

import 'package:flutter/material.dart';

import '../models/ai_risk_model.dart';
import '../models/career_search_model.dart';
import '../presenters/ai_risk_presenter.dart';

class AiRiskScreen extends StatefulWidget {
  const AiRiskScreen({required this.jobs, super.key});

  final List<CareerListing> jobs;

  @override
  State<AiRiskScreen> createState() => _AiRiskScreenState();
}

class _AiRiskScreenState extends State<AiRiskScreen> {
  final _presenter = AiRiskPresenter();
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRiskData());
  }

  Future<void> _loadRiskData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      await _presenter.loadSampleData();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load AI risk data: $error';
        _isLoading = false;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summaries = _presenter.summariesForJobs(widget.jobs);
    final summariesByTitle = <String, List<AiRiskCountrySummary>>{};
    for (final summary in summaries) {
      summariesByTitle.putIfAbsent(summary.jobTitle, () => []).add(summary);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('AI Risk by Country')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => unawaited(_loadRiskData()),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : summaries.isEmpty
          ? const Center(
              child: Text('No AI risk records match these job titles.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Compare average AI risk by country for each shown position. '
                  'Higher scores indicate higher risk; expand a country to '
                  'inspect every matching record from the dataset.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                for (final entry in summariesByTitle.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 8),
                    child: Text(
                      entry.key,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (final summary in entry.value)
                    _CountryRiskCard(summary: summary),
                ],
              ],
            ),
    );
  }
}

class _CountryRiskCard extends StatelessWidget {
  const _CountryRiskCard({required this.summary});

  final AiRiskCountrySummary summary;

  @override
  Widget build(BuildContext context) {
    final scorePercent = summary.averageRiskScore * 100;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        title: Text(
          summary.country,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Average AI risk: ${scorePercent.toStringAsFixed(1)}% '
          '• ${summary.mostCommonRiskCategory} '
          '• ${summary.records.length} dataset records',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${scorePercent.toStringAsFixed(1)}%',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Text('risk'),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Score range: '
                  '${(summary.minimumRiskScore * 100).toStringAsFixed(1)}–'
                  '${(summary.maximumRiskScore * 100).toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                for (final record in summary.records)
                  _RiskRecordDetails(record: record),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskRecordDetails extends StatelessWidget {
  const _RiskRecordDetails({required this.record});

  final AiRiskRecord record;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${record.year} • ${record.experienceLevel} • '
            '${record.educationLevel}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          _detail(
            'AI risk score / category',
            '${(record.riskScore * 100).toStringAsFixed(1)}% / '
                '${record.riskCategory}',
          ),
          _detail(
            'Salary / salary bucket',
            '${record.salary.toStringAsFixed(2)} / ${record.salaryBucket}',
          ),
          _detail(
            'Primary skill / skill demand',
            '${record.primarySkill} / ${record.skillDemandScore}',
          ),
          _detail(
            'Job openings / survival class',
            '${record.jobOpenings} / ${record.jobSurvivalClass}',
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text('$label: $value'),
    );
  }
}
