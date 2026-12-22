import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../data/demo_data.dart';
import '../../data/live_insights_data.dart';
import '../../services/instagram_auth_service.dart';
import '../../widgets/insights_status.dart';

class DoctorScreen extends StatelessWidget {
  const DoctorScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
        final findings = connected
            ? LiveInsightsData.diagnostics(insights, account)
            : DemoData.diagnostics;
        final mediaCount = LiveInsightsData.media(insights).length;

        return Container(
          color: AppColors.background,
          child: RefreshIndicator(
            onRefresh: auth.refreshInsights,
            color: AppColors.amber,
            backgroundColor: AppColors.surface,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: InsightsStatus(
                    isLoading: auth.isLoadingInsights.value,
                    error: auth.lastError.value,
                  ),
                ),
                // Full-bleed Diagnostic Hero
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.border, width: 1),
                    ),
                  ),
                  child: connected
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'LIVE ACCOUNT DIAGNOSTICS',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  color: AppColors.emerald,
                                  child: const Text(
                                    'ACTIVE TELEMETRY',
                                    style: TextStyle(
                                      color: AppColors.background,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              insights == null
                                  ? 'SYNCING...'
                                  : '$mediaCount ITEMS ANALYZED',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Rule-based telemetry audit across recent Reels, Posts, and account totals.',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ACCOUNT HEALTH INDEX (DEMO)',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${DemoData.demoHealthScore}',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 44,
                                    fontWeight: FontWeight.w900,
                                    height: 1,
                                    letterSpacing: -1.4,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 5, left: 6),
                                  child: Text(
                                    '/ 100',
                                    style: TextStyle(
                                      color: AppColors.amber,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Container(
                              height: 5,
                              width: double.infinity,
                              color: AppColors.surfaceElevated,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: DemoData.demoHealthScore / 100,
                                child: Container(
                                  height: 5,
                                  color: AppColors.amber,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Rule-based metrics run locally at ₹0 cost.',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                ),
                // Findings Hairline List
                if (connected && insights == null)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Live findings will appear after the first insights sync.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  )
                else
                  ...findings.asMap().entries.map(
                    (entry) => _findingRow(entry.key + 1, entry.value),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _findingRow(int index, DiagnosticItem item) {
    final rank = index.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                rank,
                style: const TextStyle(
                  color: AppColors.amber,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                item.severity,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.evidence,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                left: BorderSide(color: AppColors.amber, width: 2),
                top: BorderSide(color: AppColors.border, width: 1),
                right: BorderSide(color: AppColors.border, width: 1),
                bottom: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: Text(
              'FIX: ${item.recommendation}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
