import 'dart:async';

import 'package:flutter/material.dart';

import '../models/career_search_model.dart';
import '../models/saved_ai_jobs_model.dart';
import 'ai_job_comparison_screen.dart';
import 'ai_risk_screen.dart';
import 'widgets/career_listing_card.dart';

class SavedAiJobsScreen extends StatefulWidget {
  const SavedAiJobsScreen({super.key});

  @override
  State<SavedAiJobsScreen> createState() => _SavedAiJobsScreenState();
}

class _SavedAiJobsScreenState extends State<SavedAiJobsScreen> {
  final _model = SavedAiJobsModel();
  List<CareerListing> _savedJobs = const [];
  final List<CareerListing> _comparisonSelection = [];
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSavedJobs());
  }

  Future<void> _loadSavedJobs() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final savedJobs = await _model.load();
      if (!mounted) return;
      setState(() {
        _savedJobs = savedJobs;
        _isLoading = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load saved AI jobs.';
        _isLoading = false;
      });
    }
  }

  Future<void> _removeJob(CareerListing job) async {
    try {
      final savedJobs = await _model.remove(job);
      if (!mounted) return;
      setState(() {
        _savedJobs = savedJobs;
        _comparisonSelection.removeWhere(
          (selected) => !savedJobs.any((saved) => saved.id == selected.id),
        );
      });
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not remove this saved AI job.')),
      );
    }
  }

  void _toggleComparison(CareerListing job) {
    final selectedIndex = _comparisonSelection.indexWhere(
      (selected) => selected.id == job.id,
    );
    if (selectedIndex >= 0) {
      setState(() => _comparisonSelection.removeAt(selectedIndex));
      return;
    }
    if (_comparisonSelection.length == 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compare up to two AI jobs at once.')),
      );
      return;
    }
    setState(() => _comparisonSelection.add(job));
  }

  Future<void> _openComparison() async {
    if (_comparisonSelection.length != 2) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => AiJobComparisonScreen(
          jobs: List.unmodifiable(_comparisonSelection),
        ),
      ),
    );
  }

  Future<void> _openAiRisk() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => AiRiskScreen(jobs: List.unmodifiable(_savedJobs)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved AI Jobs'),
        actions: [
          TextButton.icon(
            onPressed: _savedJobs.isEmpty
                ? null
                : () => unawaited(_openAiRisk()),
            icon: const Icon(Icons.public),
            label: const Text('AI risk'),
          ),
          IconButton(
            tooltip:
                'Compare selected AI jobs (${_comparisonSelection.length}/2)',
            onPressed: _comparisonSelection.length == 2
                ? () => unawaited(_openComparison())
                : null,
            icon: Badge(
              label: Text('${_comparisonSelection.length}/2'),
              child: const Icon(Icons.compare_arrows),
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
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
              onPressed: () => unawaited(_loadSavedJobs()),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (_savedJobs.isEmpty) {
      return const Center(child: Text('No saved AI jobs yet.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _savedJobs.length,
      itemBuilder: (context, index) {
        final job = _savedJobs[index];
        return CareerListingCard(
          listing: job,
          isSaved: true,
          isSelectedForComparison: _comparisonSelection.any(
            (selected) => selected.id == job.id,
          ),
          onSavedPressed: () => unawaited(_removeJob(job)),
          onComparePressed:
              _comparisonSelection.length == 2 &&
                  !_comparisonSelection.any((selected) => selected.id == job.id)
              ? null
              : () => _toggleComparison(job),
        );
      },
    );
  }
}
