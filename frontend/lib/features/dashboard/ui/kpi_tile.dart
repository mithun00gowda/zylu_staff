import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// Stat tile: label, headline number, footnote, and an optional thin meter.
class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.footnote,
    this.meter,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? footnote;

  /// 0..1 share shown as a thin meter under the value.
  final double? meter;

  /// Uses the reserved long-serving green (FR-7).
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = highlight ? AppColors.highlightBorder : AppColors.brand;
    return Card(
      color: highlight ? AppColors.highlightBackground : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: highlight ? const Color(0xFFB9DDBB) : AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: highlight ? AppColors.highlightText : AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: highlight ? Colors.white : AppColors.brandSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            if (meter != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: meter!.clamp(0, 1),
                  minHeight: 6,
                  color: accent,
                  backgroundColor: highlight ? Colors.white : const Color(0xFFEFEEF5),
                ),
              ),
            ] else
              const SizedBox(height: 14), // same space as a meter, so tiles in a row line up
            if (footnote != null) ...[
              const SizedBox(height: 8),
              Text(
                footnote!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: highlight ? AppColors.highlightText : AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
