import 'package:flutter/material.dart';
import '../models/job_search_model.dart';

class JobDetailScreen extends StatelessWidget {
  final JobSearchModel job;

  const JobDetailScreen({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Job Details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text(
            job.jobTitle ?? '',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _detailRow(Icons.business, 'Company', job.company),
                const Divider(height: 1),
                _detailRow(Icons.location_on, 'Location', job.location),
                const Divider(height: 1),
                _detailRow(Icons.attach_money, 'Salary', job.salaryRange),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String? value) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value == null || value.isEmpty ? 'Not listed' : value),
    );
  }
}