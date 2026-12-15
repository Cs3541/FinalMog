import 'dart:async';

import 'package:flutter/material.dart';

import '../models/ai_risk_model.dart';
import '../models/career_search_model.dart';
import '../presenters/ai_risk_presenter.dart';

class AiRiskScreen extends StatefulWidget {
  const AiRiskScreen({
    required this.positionTitle,
    required this.presenter,
    super.key,
  });

  final String positionTitle;
  final AiRiskPresenter presenter;

  @override
  State<AiRiskScreen> createState() => _AiRiskScreenState();
}

class _AiRiskScreenState extends State<AiRiskScreen> {
  List<AiRiskModel> _comparisons = const [];
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRisk());
  }

  Future<void> _loadRisk() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final comparisons = await widget.presenter.loadPositionRisk(
        widget.positionTitle,
      );
      if (!mounted) return;
      setState(() {
        _comparisons = comparisons;
        _isLoading = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load AI risk data.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Risk')),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_loadError!),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => unawaited(_loadRisk()),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (_comparisons.isEmpty) {
      return Center(
        child: Text('No AI risk data found for ${widget.positionTitle}.'),
      );
    }

    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          widget.positionTitle,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Average AI risk by country. Higher scores indicate greater risk.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        ..._comparisons.map((comparison) => _CountryRiskCard(comparison)),
      ],
    );
  }
}

class _CountryRiskCard extends StatelessWidget {
  const _CountryRiskCard(this.comparison);

  final AiRiskModel comparison;

  @override
  Widget build(BuildContext context) {
    final score = comparison.averageRiskScore;
    final color = switch (comparison.riskCategory) {
      'Low Risk' => Colors.green.shade700,
      'Medium Risk' => Colors.orange.shade800,
      _ => Theme.of(context).colorScheme.error,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(
          comparison.country,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${(score * 100).toStringAsFixed(1)}% average AI risk • '
          '${comparison.riskCategory} • ${comparison.records.length} records',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        children: [
          SizedBox(
            height: 320,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: comparison.records.length,
              itemBuilder: (context, index) =>
                  _RiskRecordDetails(comparison.records[index]),
              separatorBuilder: (context, index) => const Divider(height: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskRecordDetails extends StatelessWidget {
  const _RiskRecordDetails(this.record);

  final CareerListing record;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${record.year} • ${record.experienceLevel} • ${record.educationLevel}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          _DetailLine(
            label: 'AI risk score',
            value: '${(record.aiRiskScore! * 100).toStringAsFixed(1)}%',
          ),
          _DetailLine(label: 'Risk category', value: record.aiRiskCategory!),
          _DetailLine(
            label: 'Job survival class',
            value: record.jobSurvivalClass.toString(),
          ),
          _DetailLine(label: 'Salary bucket', value: record.salaryBucket!),
          _DetailLine(
            label: 'Job openings',
            value: record.jobOpenings.toString(),
          ),
          _DetailLine(
            label: 'Salary as listed',
            value: record.salary.toStringAsFixed(0),
          ),
          _DetailLine(label: 'Primary skill', value: record.primarySkill),
          _DetailLine(
            label: 'Skill demand score',
            value: record.skillDemandScore.toString(),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
