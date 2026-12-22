import 'demo_data.dart';

class LiveInsightsData {
  static List<Map<String, dynamic>> media(Map<String, dynamic>? insights) {
    final value = insights?['media'];
    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Map<String, dynamic> summary(Map<String, dynamic>? insights) {
    final value = insights?['summary'];
    final map = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    final items = media(insights);

    if (items.isNotEmpty) {
      if (number(map['total_views']) == 0) {
        map['total_views'] = items.fold<num>(
          0,
          (sum, item) => sum + number(item['views']),
        );
      }
      if (number(map['total_reach']) == 0) {
        map['total_reach'] = items.fold<num>(
          0,
          (sum, item) => sum + number(item['reach']),
        );
      }
      if (number(map['avg_engagement_rate']) == 0) {
        final avg =
            items.fold<num>(
              0,
              (sum, item) => sum + number(item['engagement_rate']),
            ) /
            items.length;
        map['avg_engagement_rate'] = avg.toDouble();
      }
    }

    return map;
  }

  static num number(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String formatCount(dynamic value) {
    final count = number(value);
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toInt().toString();
  }

  static bool isReel(Map<String, dynamic> item) {
    final value = item['is_reel'];
    if (value is bool) return value;

    final productType = item['media_product_type']?.toString().toUpperCase();
    final mediaType = item['media_type']?.toString().toUpperCase();
    return productType == 'REELS' || mediaType == 'VIDEO';
  }

  static ReelPerformance toReelPerformance(
    Map<String, dynamic> item, {
    int index = 0,
  }) {
    final reel = isReel(item);
    final caption = item['caption']?.toString().trim() ?? '';
    final timestamp = item['timestamp']?.toString();
    final date = timestamp == null ? null : DateTime.tryParse(timestamp);
    final avgWatchSec = number(item['avg_watch_time_ms']) / 1000;

    return ReelPerformance(
      id: item['id']?.toString() ?? 'media-$index',
      title: caption.isEmpty
          ? (reel ? 'Instagram Reel' : 'Instagram Post')
          : caption,
      postedAgo: date == null ? 'Recent' : _relativeDate(date),
      duration: reel ? 'Reel' : 'Post',
      views: number(item['views']).toInt(),
      reach: number(item['reach']).toInt(),
      likes: number(item['likes']).toInt(),
      comments: number(item['comments']).toInt(),
      shares: number(item['shares']).toInt(),
      saves: number(item['saved']).toInt(),
      avgWatchSec: double.parse(avgWatchSec.toStringAsFixed(1)),
      hookHoldRate: 0,
      statusTag: reel ? 'REEL' : 'POST',
      engagementRateOverride: number(item['engagement_rate']).toDouble(),
    );
  }

  static List<DailyTrendPoint> chartPoints(Map<String, dynamic>? insights) {
    final mediaItems = media(insights);
    if (mediaItems.isNotEmpty) {
      mediaItems.sort((a, b) {
        final aDate = DateTime.tryParse(a['timestamp']?.toString() ?? '');
        final bDate = DateTime.tryParse(b['timestamp']?.toString() ?? '');
        if (aDate == null) return bDate == null ? 0 : -1;
        if (bDate == null) return 1;
        return aDate.compareTo(bDate);
      });

      return mediaItems.map((item) {
        final date = DateTime.tryParse(item['timestamp']?.toString() ?? '');
        return DailyTrendPoint(
          day: date == null ? '—' : '${date.month}/${date.day}',
          views: number(item['views']).toDouble(),
          reach: number(item['reach']).toDouble(),
        );
      }).toList();
    }

    final dailyReach = insights?['daily_reach'];
    if (dailyReach is! List) return [];

    return dailyReach.whereType<Map>().map((item) {
      final date = DateTime.tryParse(item['date']?.toString() ?? '');
      return DailyTrendPoint(
        day: date == null ? '—' : '${date.month}/${date.day}',
        views: 0,
        reach: number(item['reach']).toDouble(),
      );
    }).toList();
  }

  static List<DiagnosticItem> diagnostics(
    Map<String, dynamic>? insights,
    Map<String, dynamic>? account,
  ) {
    final items = media(insights);
    final summaryData = summary(insights);
    final followers = number(account?['followers_count']);
    final saves = items.fold<num>(
      0,
      (total, item) => total + number(item['saved']),
    );
    final shares = items.fold<num>(
      0,
      (total, item) => total + number(item['shares']),
    );
    final reels = items.where(isReel).toList();
    final watchTimes = reels
        .map((item) => number(item['avg_watch_time_ms']))
        .where((time) => time > 0)
        .toList();

    final totalReach = number(summaryData['total_reach']) > 0
        ? number(summaryData['total_reach'])
        : items.fold<num>(0, (total, item) => total + number(item['reach']));
    final reachRatio = followers > 0 ? (totalReach / followers) * 100 : null;

    final rankedReels = List<Map<String, dynamic>>.from(reels)
      ..sort((a, b) => number(b['views']).compareTo(number(a['views'])));
    final findings = <DiagnosticItem>[];

    if (insights != null) {
      final saveShareText = shares == 0
          ? '$saves saves and no shares'
          : '${(saves / shares).toStringAsFixed(2)} saves per share ($saves saves, $shares shares)';
      findings.add(
        DiagnosticItem(
          severity: 'CONTENT SIGNAL',
          title: 'Save-to-share ratio',
          evidence: 'Across ${items.length} recent items, $saveShareText.',
          recommendation: shares > saves
              ? 'Add clear takeaways or step-by-step details viewers will want to save.'
              : 'Keep making useful, reference-worthy content and make it easy to share.',
        ),
      );

      final averageWatchMs = watchTimes.isEmpty
          ? 0.0
          : watchTimes.reduce((a, b) => a + b) / watchTimes.length;
      findings.add(
        DiagnosticItem(
          severity: 'WATCH-TIME SIGNAL',
          title: 'Reel watch-time retention',
          evidence: watchTimes.isEmpty
              ? 'Average Reel watch time is not available for these insights.'
              : 'Average watch time is ${(averageWatchMs / 1000).toStringAsFixed(1)}s across ${watchTimes.length} Reels. Compare this with Reel length to assess retention.',
          recommendation:
              'Review early drop-off and lead with the main payoff in the opening seconds.',
        ),
      );

      findings.add(
        DiagnosticItem(
          severity: reachRatio == null ? 'AUDIENCE SIGNAL' : 'REACH SIGNAL',
          title: 'Reach-to-follower ratio',
          evidence: reachRatio == null
              ? 'Follower count is unavailable, so the reach ratio cannot be calculated.'
              : 'Reported reach is ${reachRatio.toStringAsFixed(1)}% of the $followers followers.',
          recommendation:
              'Track this ratio over time alongside non-follower reach to assess discovery.',
        ),
      );

      if (rankedReels.length >= 2) {
        final top = rankedReels.first;
        final lowest = rankedReels.last;
        final topTitle = _mediaTitle(top);
        final lowestTitle = _mediaTitle(lowest);
        findings.add(
          DiagnosticItem(
            severity: 'REEL COMPARISON',
            title: 'Top vs. lowest-performing Reel',
            evidence:
                '"$topTitle" led with ${formatCount(top['views'])} views; "$lowestTitle" had ${formatCount(lowest['views'])}.',
            recommendation:
                'Compare their topics, openings, and pacing, then test the stronger Reel'
                's approach.',
          ),
        );
      } else {
        findings.add(
          const DiagnosticItem(
            severity: 'REEL COMPARISON',
            title: 'Top vs. lowest-performing Reel',
            evidence:
                'At least two Reels are needed for a performance comparison.',
            recommendation:
                'Sync more Reel insights to compare their view counts.',
          ),
        );
      }
    }

    return findings;
  }

  static String _mediaTitle(Map<String, dynamic> item) {
    final caption = item['caption']?.toString().trim() ?? '';
    if (caption.isEmpty) return 'Untitled Reel';
    return caption.length > 48 ? '${caption.substring(0, 45)}...' : caption;
  }

  static String _relativeDate(DateTime date) {
    final elapsed = DateTime.now().difference(date.toLocal());
    if (elapsed.inDays > 0) return '${elapsed.inDays}d ago';
    if (elapsed.inHours > 0) return '${elapsed.inHours}h ago';
    if (elapsed.inMinutes > 0) return '${elapsed.inMinutes}m ago';
    return 'Recently';
  }
}
