import 'package:flutter/material.dart';
import '../../data/demo_data.dart';
import '../../data/live_insights_data.dart';
import '../../services/instagram_auth_service.dart';
import '../../widgets/insights_status.dart';

const Color kEditorialBg = Color(0xFF050505);
const Color kEditorialSurface = Color(0xFF0C0C0E);
const Color kEditorialHairline = Color(0xFF1F1F24);
const Color kEditorialAmber = Color(0xFFFFB800);
const Color kEditorialEmerald = Color(0xFF10B981);
const Color kEditorialCrimson = Color(0xFFEF4444);
const Color kEditorialText = Color(0xFFFAFAFA);
const Color kEditorialMuted = Color(0xFF71717A);

class DashboardScreen extends StatefulWidget {
  final VoidCallback onOpenConnect;
  final VoidCallback onOpenDoctor;
  final VoidCallback onOpenReels;

  const DashboardScreen({
    super.key,
    required this.onOpenConnect,
    required this.onOpenDoctor,
    required this.onOpenReels,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int? _expandedIndex = 0;
  bool _showAllInPulse = false;

  String _formatHeroNumber(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(str[i]);
    }
    return buf.toString();
  }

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
        final summary = LiveInsightsData.summary(insights);
        final media = LiveInsightsData.media(insights);
        final warning = insights?['insights_warning']?.toString();
        final liveDiagnostics = LiveInsightsData.diagnostics(insights, account);
        final topDiagnostic = connected
            ? (liveDiagnostics.isEmpty ? null : liveDiagnostics.first)
            : DemoData.diagnostics.first;

        final num totalViewsNum = connected
            ? LiveInsightsData.number(summary['total_views'])
            : DemoData.recentReels.fold<num>(0, (s, r) => s + r.views);
        final String reachValue = connected
            ? (summary.containsKey('total_reach')
                  ? LiveInsightsData.formatCount(summary['total_reach'])
                  : '—')
            : LiveInsightsData.formatCount(
                DemoData.recentReels.fold<num>(0, (s, r) => s + r.reach),
              );
        final String engValue = connected
            ? (summary.containsKey('avg_engagement_rate')
                  ? '${LiveInsightsData.number(summary['avg_engagement_rate']).toStringAsFixed(1)}%'
                  : '—')
            : '6.8%';
        final String followersValue = connected
            ? LiveInsightsData.formatCount(account['followers_count'])
            : '12.4K';

        // Sort by highest views so top videos always appear first
        final sortedMedia = [...media]
          ..sort(
            (a, b) => LiveInsightsData.number(
              b['views'],
            ).compareTo(LiveInsightsData.number(a['views'])),
          );
        final visibleMedia = _showAllInPulse
            ? sortedMedia
            : sortedMedia.take(5).toList();

        final List<ReelPerformance> leaderboard = connected
            ? visibleMedia
                  .asMap()
                  .entries
                  .map(
                    (e) => LiveInsightsData.toReelPerformance(
                      e.value,
                      index: e.key,
                    ),
                  )
                  .toList()
            : DemoData.recentReels.take(5).toList();

        final int maxViews = leaderboard.isEmpty
            ? 1
            : leaderboard
                  .map((r) => r.views)
                  .reduce((a, b) => a > b ? a : b)
                  .clamp(1, 1 << 30);

        return Container(
          color: kEditorialBg,
          child: RefreshIndicator(
            onRefresh: auth.refreshInsights,
            color: kEditorialAmber,
            backgroundColor: kEditorialSurface,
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
                if (connected &&
                    warning != null &&
                    warning.isNotEmpty &&
                    totalViewsNum == 0)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kEditorialSurface,
                      border: Border.all(color: kEditorialAmber, width: 1),
                    ),
                    child: Text(
                      'META API NOTE: $warning',
                      style: const TextStyle(
                        color: kEditorialAmber,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                // Full-bleed Hero Block
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            connected
                                ? 'CUMULATIVE MEDIA VIEWS'
                                : '30-DAY CUMULATIVE VIEWS',
                            style: const TextStyle(
                              color: kEditorialMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                          GestureDetector(
                            onTap: widget.onOpenConnect,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              color: kEditorialAmber,
                              child: Text(
                                connected
                                    ? 'LIVE · @${(account['username'] ?? 'ACCOUNT').toString().toUpperCase()}'
                                    : '+18.4% DELTA · CONNECT',
                                style: const TextStyle(
                                  color: Color(0xFF050505),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _formatHeroNumber(totalViewsNum),
                        style: const TextStyle(
                          color: kEditorialText,
                          fontSize: 46,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          letterSpacing: -1.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        connected
                            ? 'SYNCED MEDIA: ${media.length} ITEMS  ·  TAP ANY ROW FOR TELEMETRY'
                            : 'NON-FOLLOWER DISCOVERY: 74.2%  ·  PEAK WINDOW: 19:30 IST',
                        style: const TextStyle(
                          color: kEditorialMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
                // 3-Column Hairline Strip
                Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: kEditorialHairline, width: 1),
                      bottom: BorderSide(color: kEditorialHairline, width: 1),
                    ),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _HairlineStatCell(
                            label: 'REACH',
                            value: reachValue,
                            delta: connected
                                ? '${media.length} ITEMS'
                                : '+16.1%',
                            deltaColor: kEditorialEmerald,
                          ),
                        ),
                        Container(width: 1, color: kEditorialHairline),
                        Expanded(
                          child: _HairlineStatCell(
                            label: 'ENG. RATE',
                            value: engValue,
                            delta: connected ? 'AVG' : '+0.9%',
                            deltaColor: kEditorialAmber,
                          ),
                        ),
                        Container(width: 1, color: kEditorialHairline),
                        Expanded(
                          child: _HairlineStatCell(
                            label: 'FOLLOWERS',
                            value: followersValue,
                            delta: connected ? 'VERIFIED' : '+412',
                            deltaColor: kEditorialEmerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Inline AI Doctor Signal Bar
                InkWell(
                  onTap: widget.onOpenDoctor,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: const BoxDecoration(
                      color: kEditorialSurface,
                      border: Border(
                        bottom: BorderSide(color: kEditorialHairline, width: 1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          color: kEditorialCrimson,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'AI DOCTOR: ${topDiagnostic?.title.toUpperCase() ?? 'SYNCING TELEMETRY'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: kEditorialText,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'DIAGNOSE →',
                          style: TextStyle(
                            color: kEditorialAmber,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Leaderboard Header
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: kEditorialHairline, width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        connected
                            ? 'TOP VIDEOS (${leaderboard.length}/${sortedMedia.length})'
                            : 'REELS LEADERBOARD (TAP ROW)',
                        style: const TextStyle(
                          color: kEditorialText,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Row(
                        children: [
                          if (connected && sortedMedia.length > 5)
                            GestureDetector(
                              onTap: () => setState(() {
                                _showAllInPulse = !_showAllInPulse;
                              }),
                              child: Text(
                                _showAllInPulse ? 'TOP 5' : 'SHOW ALL',
                                style: const TextStyle(
                                  color: kEditorialAmber,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: widget.onOpenReels,
                            child: const Text(
                              '02 REELS →',
                              style: TextStyle(
                                color: kEditorialMuted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (leaderboard.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No recent posts or Reels found. Pull down to sync.',
                      style: TextStyle(color: kEditorialMuted, fontSize: 12),
                    ),
                  )
                else
                  ...leaderboard.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final reel = entry.value;
                    final rawItem = connected && idx < visibleMedia.length
                        ? visibleMedia[idx]
                        : null;
                    final permalink =
                        (rawItem?['permalink'] ?? rawItem?['media_url'] ?? '')
                            .toString();

                    return EditorialLeaderboardRow(
                      rank: idx + 1,
                      reel: reel,
                      maxViews: maxViews,
                      isExpanded: _expandedIndex == idx,
                      permalink: permalink,
                      onTap: () {
                        setState(() {
                          _expandedIndex = _expandedIndex == idx ? null : idx;
                        });
                      },
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HairlineStatCell extends StatelessWidget {
  final String label;
  final String value;
  final String delta;
  final Color deltaColor;

  const _HairlineStatCell({
    required this.label,
    required this.value,
    required this.delta,
    required this.deltaColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: kEditorialMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: kEditorialText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            delta,
            style: TextStyle(
              color: deltaColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class EditorialLeaderboardRow extends StatelessWidget {
  final int rank;
  final ReelPerformance reel;
  final int maxViews;
  final bool isExpanded;
  final String permalink;
  final VoidCallback onTap;

  const EditorialLeaderboardRow({
    super.key,
    required this.rank,
    required this.reel,
    required this.maxViews,
    required this.isExpanded,
    required this.permalink,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rankLabel = rank.toString().padLeft(2, '0');
    final viewsRatio = (reel.views / maxViews).clamp(0.04, 1.0);
    final reachRatio = reel.views > 0
        ? (reel.reach / reel.views).clamp(0.0, 1.0) * viewsRatio
        : 0.0;
    final retentionPct = reel.hookHoldRate > 0
        ? '${(reel.hookHoldRate * 100).round()}%'
        : (reel.avgWatchSec > 0
              ? '${reel.avgWatchSec.toStringAsFixed(1)}s'
              : '—');

    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: kEditorialHairline, width: 1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        rankLabel,
                        style: const TextStyle(
                          color: kEditorialAmber,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          reel.title.replaceAll('\n', ' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kEditorialText,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${LiveInsightsData.formatCount(reel.views)} views',
                        style: const TextStyle(
                          color: kEditorialText,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Dual Horizontal Bar (Amber Views + White Reach)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final totalW = constraints.maxWidth;
                      final amberW = totalW * viewsRatio;
                      final whiteW =
                          (totalW * (1.0 - viewsRatio) * 0.55 +
                                  (reachRatio * 18))
                              .clamp(0.0, totalW - amberW);
                      return Container(
                        height: 5,
                        width: totalW,
                        color: const Color(0xFF141417),
                        child: Row(
                          children: [
                            Container(
                              width: amberW,
                              height: 5,
                              color: kEditorialAmber,
                            ),
                            Container(
                              width: whiteW,
                              height: 5,
                              color: kEditorialText,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 9),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Reach ${LiveInsightsData.formatCount(reel.reach)} · ${LiveInsightsData.formatCount(reel.likes)} likes · ${LiveInsightsData.formatCount(reel.shares)} shares',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kEditorialMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${reel.saves} saves  ${isExpanded ? '▲' : '▼'}',
                        style: const TextStyle(
                          color: kEditorialMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Inline Tap-to-Expand Accordion
            if (isExpanded)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: const BoxDecoration(
                  color: kEditorialSurface,
                  border: Border(
                    top: BorderSide(color: kEditorialHairline, width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _AccordionStat(
                            label: 'ENG',
                            value: '${reel.engagementRate.toStringAsFixed(1)}%',
                            valueColor: kEditorialAmber,
                          ),
                        ),
                        Expanded(
                          child: _AccordionStat(
                            label: reel.hookHoldRate > 0
                                ? 'RETENTION'
                                : 'WATCH',
                            value: retentionPct,
                          ),
                        ),
                        Expanded(
                          child: _AccordionStat(
                            label: 'LIKES',
                            value: LiveInsightsData.formatCount(reel.likes),
                          ),
                        ),
                        Expanded(
                          child: _AccordionStat(
                            label: 'SHARES',
                            value: LiveInsightsData.formatCount(reel.shares),
                          ),
                        ),
                        Expanded(
                          child: _AccordionStat(
                            label: 'COMMENTS',
                            value: LiveInsightsData.formatCount(reel.comments),
                          ),
                        ),
                      ],
                    ),
                    if (permalink.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => InstagramAuthService.instance
                            .openInstagramUrl(permalink),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: kEditorialAmber,
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'OPEN ON INSTAGRAM ↗',
                            style: TextStyle(
                              color: kEditorialAmber,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccordionStat extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _AccordionStat({
    required this.label,
    required this.value,
    this.valueColor = kEditorialText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: kEditorialMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
