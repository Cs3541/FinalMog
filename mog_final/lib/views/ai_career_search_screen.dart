import 'package:flutter/material.dart';

import '../presenters/ai_career_search_presenter.dart';

class AICareerSearchScreen extends StatefulWidget {
  const AICareerSearchScreen({super.key, this.presenter});

  final AICareerSearchPresenter? presenter;

  @override
  State<AICareerSearchScreen> createState() => _AICareerSearchScreenState();
}

class _AICareerSearchScreenState extends State<AICareerSearchScreen> {
  late final AICareerSearchPresenter _presenter =
      widget.presenter ?? AICareerSearchPresenter();
  final TextEditingController _searchController = TextEditingController();
  late final Future<void> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = widget.presenter == null
        ? _presenter.loadJobs()
        : Future<void>.value();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Career Insights')),
      body: FutureBuilder<void>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load the AI jobs dataset.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildInsights(context);
        },
      ),
    );
  }

  Widget _buildInsights(BuildContext context) {
    final year = _presenter.analysisYear;
    final jobs = _presenter.matchingJobs;
    final requirements = _presenter.jobRequirements;
    final risks = _presenter.countryRisk;
    final skills = _presenter.skillDemand;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            labelText: 'Search by job title',
            hintText: 'For example, Data Scientist',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      _presenter.searchByTitle('');
                      setState(() {});
                    },
                  ),
            border: const OutlineInputBorder(),
          ),
          onChanged: (value) {
            _presenter.searchByTitle(value);
            setState(() {});
          },
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: const ValueKey('ai-career-country-filter'),
          initialValue: _presenter.selectedCountry,
          decoration: const InputDecoration(
            labelText: 'Country',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(value: '', child: Text('All countries')),
            ..._presenter.availableCountries.map(
              (country) =>
                  DropdownMenuItem(value: country, child: Text(country)),
            ),
          ],
          onChanged: (country) {
            if (country == null) return;
            _presenter.filterByCountry(country);
            setState(() {});
          },
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<RiskSortOrder>(
          key: const ValueKey('ai-career-risk-sort'),
          initialValue: _presenter.riskSortOrder,
          decoration: const InputDecoration(
            labelText: 'AI risk order',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: RiskSortOrder.lowToHigh,
              child: Text('Low to high'),
            ),
            DropdownMenuItem(
              value: RiskSortOrder.highToLow,
              child: Text('High to low'),
            ),
          ],
          onChanged: (order) {
            if (order == null) return;
            _presenter.sortRiskBy(order);
            setState(() {});
          },
        ),
        const SizedBox(height: 8),
        Text(
          year == null
              ? 'No records are available for the current or earlier years.'
              : 'Insights use $year records, the latest dataset year up to '
                    'the current year. Salary currency is not specified in '
                    'the dataset.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        if (_searchController.text.trim().isNotEmpty) ...[
          _sectionTitle(
            context,
            'Job requirements',
            '${jobs.length} records for matching titles',
          ),
          if (requirements.isEmpty)
            const _EmptySection(message: 'No matching job titles found.')
          else
            ...requirements.map(_requirementCard),
          const SizedBox(height: 12),
        ],
        _sectionTitle(
          context,
          'AI risk by country',
          _searchController.text.trim().isEmpty
              ? 'Compare the latest-year market'
              : 'Compare countries for this title search',
        ),
        if (risks.isEmpty)
          const _EmptySection(message: 'No country risk data for this search.')
        else
          ...risks.map(_countryRiskCard),
        const SizedBox(height: 12),
        _sectionTitle(
          context,
          'Skills with the most openings',
          'Ranked by total openings; demand score shown as a second signal',
        ),
        if (skills.isEmpty)
          const _EmptySection(message: 'No skill demand data for this search.')
        else
          ...skills.asMap().entries.map(
            (entry) => _skillCard(
              entry.value,
              entry.key + 1,
              skills.first.totalOpenings,
            ),
          ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _requirementCard(JobRequirementSummary requirement) {
    final salary = requirement.lowestSalary == requirement.highestSalary
        ? _formatSalary(requirement.lowestSalary)
        : '${_formatSalary(requirement.lowestSalary)} – '
              '${_formatSalary(requirement.highestSalary)}';
    return Card(
      child: ListTile(
        leading: const Icon(Icons.work_outline),
        title: Text(requirement.jobTitle),
        subtitle: Text(
          '${requirement.country} · ${requirement.experienceLevel} experience · '
          '${requirement.educationLevel} · Salary $salary',
        ),
        trailing: Text('${requirement.recordCount}'),
      ),
    );
  }

  Widget _countryRiskCard(CountryRiskSummary risk) {
    final percentage = (risk.averageRiskScore * 100).toStringAsFixed(0);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.public),
        title: Text(risk.country),
        subtitle: Text(
          'Most common: ${risk.mostCommonRiskCategory} · '
          '${risk.recordCount} records',
        ),
        trailing: Text(
          '$percentage / 100\naverage risk',
          textAlign: TextAlign.end,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _skillCard(SkillDemandSummary skill, int rank, int maximumOpenings) {
    final progress = maximumOpenings == 0
        ? 0.0
        : skill.totalOpenings / maximumOpenings;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 14, child: Text('$rank')),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    skill.skill,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text('${_formatCount(skill.totalOpenings)} openings'),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 8),
            Text(
              'Average demand score: '
              '${skill.averageDemandScore.toStringAsFixed(0)} / 100',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  String _formatSalary(double value) => _formatCount(value.round());

  String _formatCount(int value) {
    final digits = value.toString();
    final formatted = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        formatted.write(',');
      }
      formatted.write(digits[index]);
    }
    return formatted.toString();
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }
}
