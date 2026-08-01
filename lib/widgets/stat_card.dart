import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'hover_card.dart';

enum StatAccent { primary, secondary }

/// A dashboard stat tile: icon + label + value, with optional trend
/// indicator and suffix text. `accent: secondary` swaps the icon chip to
/// the gold/yellow brand color instead of navy.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.trendText,
    this.trendPositive,
    this.suffix,
    this.accent = StatAccent.primary,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? trendText;
  final bool? trendPositive;
  final String? suffix;
  final StatAccent accent;

  @override
  Widget build(BuildContext context) {
    final accentColor = accent == StatAccent.secondary ? AppColors.accentDark : AppColors.primary;
    final trendUp = trendPositive ?? true;

    return HoverCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent == StatAccent.secondary
                      ? AppColors.accent.withValues(alpha: 0.25)
                      : AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              if (trendText != null)
                Flexible(
                  child: Text(
                    '${trendUp ? '▲' : '▼'} $trendText',
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: trendUp ? AppColors.success : AppColors.danger,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (suffix != null) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(suffix!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
