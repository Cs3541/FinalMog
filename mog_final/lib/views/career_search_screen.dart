import 'dart:async';

import 'package:flutter/material.dart';

import '../models/career_search_model.dart';
import '../presenters/career_search_presenter.dart';

const _blue = Color(0xFF246BFD);
const _navy = Color(0xFF142447);
const _pageBackground = Color(0xFFF4F7FF);

class CareerSearchScreen extends StatefulWidget {
  const CareerSearchScreen({super.key});

  @override
  State<CareerSearchScreen> createState() => _CareerSearchScreenState();
}

class _CareerSearchScreenState extends State<CareerSearchScreen> {
  final _searchController = TextEditingController();
  final _presenter = CareerSearchPresenter();
  String _query = '';
  bool _isLoading = true;
  String? _loadError;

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
    final results = _presenter.search(_query);

    return Scaffold(
      backgroundColor: _pageBackground,
      appBar: AppBar(
        title: const Text('AI Career Search'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explore career paths',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: _navy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Search job titles from the AI Jobs sample data.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _navy.withValues(alpha: 0.72),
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
            const SizedBox(height: 12),
            Expanded(child: _buildResults(results)),
            const SizedBox(height: 8),
            Text(
              'Salary is shown as listed; the sample does not specify currency.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _navy.withValues(alpha: 0.65),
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

    if (_query.trim().isEmpty) {
      return Center(
        child: Text(
          'Enter a job title to search ${_presenter.listingCount} sample records.',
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
                  color: _navy,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: results.length,
            itemBuilder: (context, index) => _CareerCard(
              listing: results[index],
            ),
          ),
        ),
      ],
    );
  }
}

class _CareerCard extends StatelessWidget {
  const _CareerCard({required this.listing});

  final CareerListing listing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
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
                    color: _navy,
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
              valueColor: _blue,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: _navy),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: value,
              style: TextStyle(color: valueColor ?? _navy),
            ),
          ],
        ),
      ),
    );
  }
}

