import 'package:flutter/material.dart';

import '../../models/career_search_model.dart';

class CareerListingCard extends StatelessWidget {
  const CareerListingCard({
    required this.listing,
    required this.isSaved,
    required this.isSelectedForComparison,
    required this.onSavedPressed,
    required this.onComparePressed,
    required this.onAiRiskPressed,
    super.key,
  });

  final CareerListing listing;
  final bool isSaved;
  final bool isSelectedForComparison;
  final VoidCallback? onSavedPressed;
  final VoidCallback? onComparePressed;
  final VoidCallback? onAiRiskPressed;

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    listing.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: isSaved ? 'Remove saved AI job' : 'Save AI job',
                  onPressed: onSavedPressed,
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_added
                        : Icons.bookmark_add_outlined,
                  ),
                ),
                IconButton(
                  tooltip: isSelectedForComparison
                      ? 'Remove from comparison'
                      : 'Add to comparison',
                  onPressed: onComparePressed,
                  icon: Icon(
                    isSelectedForComparison
                        ? Icons.check_circle
                        : Icons.compare_arrows,
                    color: isSelectedForComparison ? colors.primary : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('${listing.country} • ${listing.year}'),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: onAiRiskPressed,
                icon: const Icon(Icons.insights),
                label: const Text('Show AI Risk'),
              ),
            ),
            const Divider(height: 20),
            _InfoLine(label: 'Experience', value: listing.experienceLevel),
            _InfoLine(label: 'Education', value: listing.educationLevel),
            _InfoLine(
              label: 'Primary skill',
              value: listing.primarySkill,
              valueColor: Colors.red,
            ),
            _InfoLine(
              label: 'Skill demand score',
              value: listing.skillDemandScore.toString(),
            ),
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
