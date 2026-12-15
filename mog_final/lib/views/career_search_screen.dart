import 'dart:async';

import 'package:flutter/material.dart';

import '../models/career_search_model.dart';
import '../presenters/career_search_presenter.dart';

class CareerSearchScreen extends StatefulWidget {
  const CareerSearchScreen({super.key});

  @override
  State<CareerSearchScreen> createState() => _CareerSearchScreenState();
}

class _CareerSearchScreenState extends State<CareerSearchScreen> {
  final _searchController = TextEditingController();
  final _presenter = CareerSearchPresenter();
  String _query = '';
  String? _country;
  String? _experienceLevel;
  String? _educationLevel;
  bool _isLoading = true;
  String? _loadError;

  bool get _hasActiveFilters =>
      _country != null || _experienceLevel != null || _educationLevel != null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSampleData());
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
    );

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('AI Career Search'),
        backgroundColor: colors.surface,
        surfaceTintColor: colors.surface,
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
              title: const Text('Filter by country, experience, or education'),
              children: [
                _filterDropdown(
                  label: 'Country',
                  value: _country,
                  options: _presenter.countries,
                  onChanged: (value) => setState(() => _country = value),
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
                  onChanged: (value) => setState(() => _educationLevel = value),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _hasActiveFilters
                        ? () => setState(() {
                            _country = null;
                            _experienceLevel = null;
                            _educationLevel = null;
                          })
                        : null,
                    child: const Text('Clear filters'),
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
            itemBuilder: (context, index) =>
                _CareerCard(listing: results[index]),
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
}

class _CareerCard extends StatelessWidget {
  const _CareerCard({required this.listing});

  final CareerListing listing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: colors.surfaceContainerLow,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              listing.title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text('${listing.country} • ${listing.year}'),
            const Divider(height: 20),
            _InfoLine(label: 'Experience', value: listing.experienceLevel),
            _InfoLine(label: 'Education', value: listing.educationLevel),
            _InfoLine(
              label: 'Salary as listed',
              value: listing.salary.toStringAsFixed(0),
              valueColor: colors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: foreground),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: value,
              style: TextStyle(color: valueColor ?? foreground),
            ),
          ],
        ),
      ),
    );
  }
}
