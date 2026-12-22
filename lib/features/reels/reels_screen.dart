import 'package:flutter/material.dart';
import '../../data/demo_data.dart';
import '../../data/live_insights_data.dart';
import '../../services/instagram_auth_service.dart';
import '../../widgets/insights_status.dart';
import '../dashboard/dashboard_screen.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  String _selectedFilter = 'All';
  int? _expandedIndex = 0;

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
        final connected = auth.connectedAccount.value != null;
        final insights = auth.liveInsights.value;
        final media = LiveInsightsData.media(insights);
        final filters = connected
            ? const ['All', 'Reels', 'Posts']
            : const ['All', 'Strong', 'Needs Fix'];
        final selectedFilter = filters.contains(_selectedFilter)
            ? _selectedFilter
            : 'All';

        final liveMedia = media.where((item) {
          if (selectedFilter == 'Reels') return LiveInsightsData.isReel(item);
          if (selectedFilter == 'Posts') return !LiveInsightsData.isReel(item);
          return true;
        }).toList();

        final reels = connected
            ? liveMedia
                  .asMap()
                  .entries
                  .map(
                    (entry) => LiveInsightsData.toReelPerformance(
                      entry.value,
                      index: entry.key,
                    ),
                  )
                  .toList()
            : DemoData.recentReels.where((reel) {
                if (selectedFilter == 'Strong') {
                  return reel.hookHoldRate >= 0.6;
                }
                if (selectedFilter == 'Needs Fix') {
                  return reel.hookHoldRate < 0.6;
                }
                return true;
              }).toList();

        final averageViews = media.isEmpty
            ? null
            : media.fold<num>(
                    0,
                    (total, item) =>
                        total + LiveInsightsData.number(item['views']),
                  ) /
                  media.length;
        final watchTimes = media
            .map((item) => LiveInsightsData.number(item['avg_watch_time_ms']))
            .where((time) => time > 0)
            .toList();
        final averageWatchSeconds = watchTimes.isEmpty
            ? null
            : watchTimes.reduce((a, b) => a + b) / watchTimes.length / 1000;

        final int maxViews = reels.isEmpty
            ? 1
            : reels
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
                          child: _ReelsSummaryCell(
                            label: 'AVG VIEWS',
                            value: connected
                                ? (averageViews == null
                                      ? '—'
                                      : LiveInsightsData.formatCount(
                                          averageViews,
                                        ))
                                : '11.7K',
                          ),
                        ),
                        Container(width: 1, color: kEditorialHairline),
                        Expanded(
                          child: _ReelsSummaryCell(
                            label: 'AVG WATCH',
                            value: connected
                                ? (averageWatchSeconds == null
                                      ? '—'
                                      : '${averageWatchSeconds.toStringAsFixed(1)}s')
                                : '16.8s',
                          ),
                        ),
                        Container(width: 1, color: kEditorialHairline),
                        Expanded(
                          child: _ReelsSummaryCell(
                            label: connected ? 'MEDIA' : 'NON-FOLLOWER',
                            value: connected ? media.length.toString() : '68%',
                            accent: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Sharp Hairline Filter Bar
                Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: kEditorialHairline, width: 1),
                    ),
                  ),
                  child: Row(
                    children: filters.map((filter) {
                      final selected = selectedFilter == filter;
                      return Expanded(
                        child: InkWell(
                          onTap: () => setState(() {
                            _selectedFilter = filter;
                            _expandedIndex = 0;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? kEditorialSurface
                                  : Colors.transparent,
                              border: Border(
                                bottom: BorderSide(
                                  color: selected
                                      ? kEditorialAmber
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              filter.toUpperCase(),
                              style: TextStyle(
                                color: selected
                                    ? kEditorialAmber
                                    : kEditorialMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                if (reels.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      connected
                          ? 'No ${selectedFilter == 'All' ? 'media' : selectedFilter.toLowerCase()} insights available.'
                          : 'No demo Reels match this filter.',
                      style: const TextStyle(
                        color: kEditorialMuted,
                        fontSize: 12,
                      ),
                    ),
                  )
                else
                  ...reels.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final reel = entry.value;
                    final rawItem = connected && idx < liveMedia.length
                        ? liveMedia[idx]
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

class _ReelsSummaryCell extends StatelessWidget {
  final String label;
  final String value;
  final bool accent;

  const _ReelsSummaryCell({
    required this.label,
    required this.value,
    this.accent = false,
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
            style: TextStyle(
              color: accent ? kEditorialAmber : kEditorialText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}
