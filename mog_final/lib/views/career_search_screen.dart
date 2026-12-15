import 'dart:async';

import 'package:flutter/material.dart';

import '../models/career_search_model.dart';
import '../models/saved_ai_jobs_model.dart';
import '../presenters/career_search_presenter.dart';
import 'ai_job_comparison_screen.dart';
import 'ai_risk_screen.dart';
import 'saved_ai_jobs_screen.dart';
import 'widgets/career_listing_card.dart';

class CareerSearchScreen extends StatefulWidget {
  const CareerSearchScreen({super.key});

  @override
  State<CareerSearchScreen> createState() => _CareerSearchScreenState();
}

class _CareerSearchScreenState extends State<CareerSearchScreen> {
  final _searchController = TextEditingController();
  final _presenter = CareerSearchPresenter();
  final _savedJobsModel = SavedAiJobsModel();
  Set<String> _savedJobIds = {};
  final Set<String> _updatingSavedJobIds = {};
  final List<CareerListing> _comparisonSelection = [];
  String _query = '';
  String? _country;
  String? _experienceLevel;
  String? _educationLevel;
  String? _primarySkill;
  RangeValues? _skillDemandRange;
  bool _isLoading = true;
  String? _loadError;

  bool get _hasActiveFilters =>
      _country != null ||
      _experienceLevel != null ||
      _educationLevel != null ||
      _primarySkill != null ||
      _skillDemandRange != null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSampleData());
    unawaited(_loadSavedJobIds());
  }

  Future<void> _loadSavedJobIds() async {
    try {
      final savedJobs = await _savedJobsModel.load();
      if (!mounted) return;
      setState(() => _savedJobIds = savedJobs.map((job) => job.id).toSet());
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load saved AI jobs.')),
      );
    }
  }

  Future<void> _toggleSavedJob(CareerListing job) async {
    final jobId = job.id;
    if (_updatingSavedJobIds.contains(jobId)) return;
    final wasSaved = _savedJobIds.contains(jobId);
    setState(() => _updatingSavedJobIds.add(jobId));

    try {
      final savedJobs = wasSaved
          ? await _savedJobsModel.remove(job)
          : await _savedJobsModel.add(job);
      if (!mounted) return;
      setState(() => _savedJobIds = savedJobs.map((item) => item.id).toSet());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasSaved ? 'Removed from saved AI jobs.' : 'Saved AI job.',
          ),
        ),
      );
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update saved AI jobs.')),
      );
    } finally {
      if (mounted) {
        setState(() => _updatingSavedJobIds.remove(jobId));
      }
    }
  }

  Future<void> _openSavedJobs() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => const SavedAiJobsScreen()),
    );
    if (mounted) unawaited(_loadSavedJobIds());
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

  Future<void> _openAiRisk(List<CareerListing> jobs) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => AiRiskScreen(jobs: List.unmodifiable(jobs)),
      ),
    );
  }

  Future<void> _loadSampleData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      await _presenter.loadSampleData();
    } catch (_) {
      _loadError = 'Could not load the AI Jobs sample data.';
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final results = _presenter.search(
      _query,
      country: _country,
      experienceLevel: _experienceLevel,
      educationLevel: _educationLevel,
      primarySkill: _primarySkill,
      minSkillDemandScore: _skillDemandRange?.start.round(),
      maxSkillDemandScore: _skillDemandRange?.end.round(),
    );

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('AI Career Search'),
        backgroundColor: colors.surface,
        surfaceTintColor: colors.surface,
        actions: [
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
          IconButton(
            tooltip: 'Show AI risk for shown jobs (${results.length})',
            onPressed: results.isEmpty
                ? null
                : () => unawaited(_openAiRisk(results)),
            icon: const Icon(Icons.public),
          ),
          IconButton(
            tooltip: 'Saved AI jobs (${_savedJobIds.length})',
            onPressed: () => unawaited(_openSavedJobs()),
            icon: Badge(
              isLabelVisible: _savedJobIds.isNotEmpty,
              label: Text(_savedJobIds.length.toString()),
              child: const Icon(Icons.bookmarks_rounded),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explore career paths',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Search job titles from the AI Jobs sample data.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Job title',
                hintText: 'Try “software engineer”',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 4),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Filter jobs'),
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.4,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _filterDropdown(
                          label: 'Country',
                          value: _country,
                          options: _presenter.countries,
                          onChanged: (value) =>
                              setState(() => _country = value),
                        ),
                        _filterDropdown(
                          label: 'Experience level',
                          value: _experienceLevel,
                          options: _presenter.experienceLevels,
                          onChanged: (value) =>
                              setState(() => _experienceLevel = value),
                        ),
                        _filterDropdown(
                          label: 'Education requirement',
                          value: _educationLevel,
                          options: _presenter.educationLevels,
                          onChanged: (value) =>
                              setState(() => _educationLevel = value),
                        ),
                        _filterDropdown(
                          label: 'Primary skill',
                          value: _primarySkill,
                          options: _presenter.primarySkills,
                          onChanged: (value) =>
                              setState(() => _primarySkill = value),
                        ),
                        _skillDemandRangeFilter(),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _hasActiveFilters
                                ? () => setState(() {
                                    _country = null;
                                    _experienceLevel = null;
                                    _educationLevel = null;
                                    _primarySkill = null;
                                    _skillDemandRange = null;
                                  })
                                : null,
                            child: const Text('Clear filters'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildResults(results)),
            const SizedBox(height: 8),
            Text(
              'Salary is shown as listed; the sample does not specify currency.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(List<CareerListing> results) {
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
              onPressed: () => unawaited(_loadSampleData()),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    if (_query.trim().isEmpty && !_hasActiveFilters) {
      return Center(
        child: Text(
          'Search by job title or choose a filter across ${_presenter.listingCount} sample records.',
          textAlign: TextAlign.center,
        ),
      );
    }

    if (results.isEmpty) {
      return const Center(child: Text('No matching careers found.'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${results.length} matching records',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: results.length,
            itemBuilder: (context, index) {
              final listing = results[index];
              final isUpdating = _updatingSavedJobIds.contains(listing.id);
              return CareerListingCard(
                listing: listing,
                isSaved: _savedJobIds.contains(listing.id),
                isSelectedForComparison: _comparisonSelection.any(
                  (selected) => selected.id == listing.id,
                ),
                onSavedPressed: isUpdating
                    ? null
                    : () => unawaited(_toggleSavedJob(listing)),
                onComparePressed:
                    _comparisonSelection.length == 2 &&
                        !_comparisonSelection.any(
                          (selected) => selected.id == listing.id,
                        )
                    ? null
                    : () => _toggleComparison(listing),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _filterDropdown({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: DropdownButtonFormField<String>(
        initialValue: value ?? '',
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          const DropdownMenuItem(value: '', child: Text('Any')),
          ...options.map(
            (option) => DropdownMenuItem(value: option, child: Text(option)),
          ),
        ],
        onChanged: (selected) =>
            onChanged(selected?.isEmpty == true ? null : selected),
      ),
    );
  }

  Widget _skillDemandRangeFilter() {
    final minimum = _presenter.minimumSkillDemandScore?.toDouble() ?? 0;
    final maximum = _presenter.maximumSkillDemandScore?.toDouble() ?? 100;
    final selectedRange = _skillDemandRange ?? RangeValues(minimum, maximum);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Skill demand score: '
            '${selectedRange.start.round()}–${selectedRange.end.round()}',
          ),
          if (minimum < maximum)
            RangeSlider(
              min: minimum,
              max: maximum,
              divisions: (maximum - minimum).round(),
              labels: RangeLabels(
                selectedRange.start.round().toString(),
                selectedRange.end.round().toString(),
              ),
              values: selectedRange,
              onChanged: (range) => setState(() => _skillDemandRange = range),
            ),
        ],
      ),
    );
  }
}
