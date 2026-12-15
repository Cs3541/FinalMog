import 'package:flutter/material.dart';
import '../models/job_search_model.dart';
import '../presenters/job_search_presenter.dart';
import 'job_detail_screen.dart';

class JobSearchScreen extends StatefulWidget {
  const JobSearchScreen({super.key});

  @override
  State<JobSearchScreen> createState() => _JobSearchScreenState();
}

class _JobSearchScreenState extends State<JobSearchScreen> {
  late final JobSearchModel _criteria = JobSearchModel();
  late final JobSearchPresenter _presenter = _createPresenter();

  JobSearchPresenter _createPresenter() {
    final presenter = JobSearchPresenter(_criteria);
    presenter.loadJobs().then((_) {
      if (mounted) setState(() {});
    });
    return presenter;
  }

  void _search() {
    FocusScope.of(context).unfocus();
    setState(() {
      _presenter.search();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Job Search'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Job Title'),
              onChanged: (value) => _criteria.jobTitle = value,
              onSubmitted: (_) => _search(),
            ),
            Autocomplete<String>(
              optionsBuilder: (value) {
                final query = value.text.trim().toLowerCase();
                if (query.isEmpty) return const Iterable<String>.empty();
                return _presenter.availableCities
                    .where((city) => city.toLowerCase().contains(query))
                    .take(8);
              },
              onSelected: (city) {
                _criteria.location = city;
                _search();
              },
              fieldViewBuilder:
                  (context, controller, focusNode, onFieldSubmitted) =>
                      TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: 'City',
                          hintText: 'Search by city',
                        ),
                        onChanged: (value) => _criteria.location = value,
                        onSubmitted: (_) => _search(),
                      ),
              optionsViewBuilder: (context, onSelected, options) {
                final cities = options.toList();
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: MediaQuery.sizeOf(context).width - 32,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 240),
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemCount: cities.length,
                          itemBuilder: (context, index) => ListTile(
                            leading: const Icon(Icons.location_on_outlined),
                            title: Text(cities[index]),
                            onTap: () => onSelected(cities[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Company'),
              onChanged: (value) => _criteria.company = value,
              onSubmitted: (_) => _search(),
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Minimum Salary (in K, e.g. 100)'),
              keyboardType: TextInputType.number,
              onChanged: (value) => _criteria.salaryRange = value,
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _presenter.isLoading ? null : _search,
              child: const Text('Search Jobs'),
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildResults()),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_presenter.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_presenter.results.isEmpty) {
      return const Center(child: Text('No jobs found'));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${_presenter.results.length} jobs found'),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: _presenter.results.length,
            itemBuilder: (context, index) {
              final job = _presenter.results[index];
              return Card(
                child: ListTile(
                  title: Text(job.jobTitle ?? ''),
                  subtitle: Text('${job.company ?? ''}\n${job.location ?? ''}'),
                  trailing: Text(job.salaryRange ?? ''),
                  isThreeLine: true,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => JobDetailScreen(job: job),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}