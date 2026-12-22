import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../data/demo_data.dart';

class ReelListTile extends StatelessWidget {
  final ReelPerformance reel;
  final bool expanded;
  final bool showHookHold;

  const ReelListTile({
    super.key,
    required this.reel,
    this.expanded = false,
    this.showHookHold = true,
  });

  String _formatCount(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isStrong = showHookHold
        ? reel.hookHoldRate >= 0.6
        : reel.engagementRate >= 5.0;
    final isPost = reel.duration.toUpperCase() == 'POST';
    final watchPart = reel.avgWatchSec > 0
        ? ' · ${reel.avgWatchSec.toStringAsFixed(1)}s avg watch'
        : '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                alignment: Alignment.center,
                child: Icon(
                  isPost ? Icons.image_outlined : Icons.play_arrow_rounded,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reel.title,
                      maxLines: expanded ? 3 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${reel.postedAgo} · ${reel.duration}$watchPart',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isStrong
                      ? const Color(0x1FFFFFFF)
                      : AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isStrong ? AppColors.textPrimary : AppColors.border,
                  ),
                ),
                child: Text(
                  reel.statusTag,
                  style: TextStyle(
                    color: isStrong
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniStat(label: 'Views', value: _formatCount(reel.views)),
              _MiniStat(label: 'Reach', value: _formatCount(reel.reach)),
              _MiniStat(label: 'Saves', value: _formatCount(reel.saves)),
              _MiniStat(
                label: 'Eng.',
                value: '${reel.engagementRate.toStringAsFixed(1)}%',
              ),
            ],
          ),
          if (expanded) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            if (showHookHold) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '3s Hook Hold: ${(reel.hookHoldRate * 100).round()}%',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    '${reel.likes} likes · ${reel.comments} comments · ${reel.shares} shares',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: reel.hookHoldRate,
                  minHeight: 5,
                  backgroundColor: AppColors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isStrong ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
            ] else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${reel.likes} likes · ${reel.comments} comments · ${reel.shares} shares',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const Text(
                    'Tap for details ›',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
