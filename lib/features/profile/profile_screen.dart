import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../data/demo_data.dart';
import '../../data/live_insights_data.dart';
import '../../services/instagram_auth_service.dart';
import '../../widgets/insights_status.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback onOpenConnect;

  const ProfileScreen({super.key, required this.onOpenConnect});

  @override
  Widget build(BuildContext context) {
    const roadmap = [
      ('Phase 1', 'Flutter Minimal UI Foundation', 'Active'),
      ('Phase 2', 'Real Instagram OAuth Login', 'Next'),
      ('Phase 3', 'Live Instagram Insights Sync', 'Planned'),
      ('Phase 4', 'AI-Powered Diagnosis Engine', 'Planned'),
      ('Phase 5', 'Testing & Release Optimization', 'Planned'),
    ];
    final auth = InstagramAuthService.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([
        auth.connectedAccount,
        auth.liveInsights,
        auth.isLoadingInsights,
        auth.lastError,
      ]),
      builder: (context, _) {
        final account = auth.connectedAccount.value;
        final connected = account != null;
        final insights = auth.liveInsights.value;
        final username = account?['username']?.toString().trim() ?? '';
        final name = account?['name']?.toString().trim() ?? '';
        final profilePicture = account?['profile_picture_url']?.toString();
        final fetchedAt = insights?['fetched_at']?.toString();
        final initials = _initials(name, username);

        return RefreshIndicator(
          onRefresh: auth.refreshInsights,
          color: AppColors.textPrimary,
          backgroundColor: AppColors.surface,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              InsightsStatus(
                isLoading: auth.isLoadingInsights.value,
                error: auth.lastError.value,
              ),
              Container(
                padding: const EdgeInsets.all(16),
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
                        _ProfileAvatar(
                          url: connected ? profilePicture : null,
                          initials: connected ? initials : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                connected
                                    ? '@${username.isEmpty ? 'instagram' : username}'
                                    : DemoData.demoHandle,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                connected
                                    ? (name.isEmpty
                                          ? 'Instagram Creator'
                                          : name)
                                    : DemoData.accountCategory,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (connected) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _AccountStat(
                            label: 'Followers',
                            value: LiveInsightsData.formatCount(
                              account['followers_count'],
                            ),
                          ),
                          _AccountStat(
                            label: 'Following',
                            value: LiveInsightsData.formatCount(
                              account['follows_count'],
                            ),
                          ),
                          _AccountStat(
                            label: 'Media',
                            value: LiveInsightsData.formatCount(
                              account['media_count'],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Insights fetched ${_formatTimestamp(fetchedAt)}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: auth.isLoadingInsights.value
                              ? null
                              : auth.refreshInsights,
                          child: const Text('Sync Insights Now'),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 14),
                      const Divider(),
                      const SizedBox(height: 14),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Instagram OAuth Status',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'Not Connected',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: onOpenConnect,
                        child: const Text('Open Instagram Connection Screen'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DEVELOPMENT ROADMAP',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...roadmap.map(
                      (step) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 62,
                              child: Text(
                                step.$1,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                step.$2,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Text(
                              step.$3,
                              style: TextStyle(
                                color: step.$3 == 'Active'
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _initials(String name, String username) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    if (words.isNotEmpty) {
      return words.take(2).map((word) => word[0].toUpperCase()).join();
    }
    return username.isEmpty ? '?' : username[0].toUpperCase();
  }

  static String _formatTimestamp(String? value) {
    final date = value == null ? null : DateTime.tryParse(value)?.toLocal();
    if (date == null) return 'not available';

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour < 12 ? 'AM' : 'PM';
    return '${date.month}/${date.day}/${date.year} at $hour:$minute $period';
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String? url;
  final String? initials;

  const _ProfileAvatar({required this.url, required this.initials});

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.surfaceElevated,
      child: Text(
        initials ?? '',
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (url == null || url!.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        url!,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }
}

class _AccountStat extends StatelessWidget {
  final String label;
  final String value;

  const _AccountStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
