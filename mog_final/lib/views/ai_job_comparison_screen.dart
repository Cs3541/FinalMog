import 'package:flutter/material.dart';

import '../models/career_search_model.dart';

class AiJobComparisonScreen extends StatelessWidget {
  const AiJobComparisonScreen({required this.jobs, super.key})
    : assert(jobs.length == 2);

  final List<CareerListing> jobs;

  @override
  Widget build(BuildContext context) {
    final first = jobs[0];
    final second = jobs[1];
    return Scaffold(
      appBar: AppBar(title: const Text('Compare AI Jobs')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ComparisonRow(
            label: 'Job title',
            first: first.title,
            second: second.title,
            isHeading: true,
          ),
          _ComparisonRow(
            label: 'Country',
            first: first.country,
            second: second.country,
          ),
          _ComparisonRow(
            label: 'Experience',
            first: first.experienceLevel,
            second: second.experienceLevel,
          ),
          _ComparisonRow(
            label: 'Education',
            first: first.educationLevel,
            second: second.educationLevel,
          ),
          _ComparisonRow(
            label: 'Primary skill',
            first: first.primarySkill,
            second: second.primarySkill,
            valueColor: Colors.red,
          ),
          _ComparisonRow(
            label: 'Skill demand score',
            first: first.skillDemandScore.toString(),
            second: second.skillDemandScore.toString(),
          ),
          _ComparisonRow(
            label: 'Year',
            first: first.year.toString(),
            second: second.year.toString(),
          ),
          _ComparisonRow(
            label: 'Salary as listed',
            first: first.salary.toStringAsFixed(0),
            second: second.salary.toStringAsFixed(0),
            valueColor: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.label,
    required this.first,
    required this.second,
    this.isHeading = false,
    this.valueColor,
  });

  final String label;
  final String first;
  final String second;
  final bool isHeading;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    first,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: valueColor,
                      fontWeight: isHeading ? FontWeight.w700 : null,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    second,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: valueColor,
                      fontWeight: isHeading ? FontWeight.w700 : null,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
