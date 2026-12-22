class OverviewMetric {
  final String label;
  final String value;
  final String delta;
  final bool isPositive;

  const OverviewMetric({
    required this.label,
    required this.value,
    required this.delta,
    required this.isPositive,
  });
}

class DailyTrendPoint {
  final String day;
  final double views;
  final double reach;

  const DailyTrendPoint({
    required this.day,
    required this.views,
    required this.reach,
  });
}

class ReelPerformance {
  final String id;
  final String title;
  final String postedAgo;
  final String duration;
  final int views;
  final int reach;
  final int likes;
  final int comments;
  final int shares;
  final int saves;
  final double avgWatchSec;
  final double hookHoldRate; // 0.0 to 1.0 (3-second hold)
  final String statusTag;
  final double? engagementRateOverride;

  const ReelPerformance({
    required this.id,
    required this.title,
    required this.postedAgo,
    required this.duration,
    required this.views,
    required this.reach,
    required this.likes,
    required this.comments,
    required this.shares,
    required this.saves,
    required this.avgWatchSec,
    required this.hookHoldRate,
    required this.statusTag,
    this.engagementRateOverride,
  });

  double get engagementRate =>
      engagementRateOverride ??
      (reach == 0 ? 0 : ((likes + comments + shares + saves) / reach) * 100);
}

class DiagnosticItem {
  final String severity;
  final String title;
  final String evidence;
  final String recommendation;

  const DiagnosticItem({
    required this.severity,
    required this.title,
    required this.evidence,
    required this.recommendation,
  });
}

class DemoData {
  static const String demoHandle = '@creator.studio (Demo)';
  static const String accountCategory = 'Creator · Sample Dataset';
  static const String followersLabel = '14.8K';
  static const String nonFollowerReachShare = '68%';

  static const List<OverviewMetric> overviewMetrics = [
    OverviewMetric(
      label: 'Accounts Reached',
      value: '48.2K',
      delta: '-12.4% vs last 7d',
      isPositive: false,
    ),
    OverviewMetric(
      label: 'Total Views',
      value: '73.9K',
      delta: '-8.1% vs last 7d',
      isPositive: false,
    ),
    OverviewMetric(
      label: 'Engagement Rate',
      value: '5.4%',
      delta: '+0.6% vs last 7d',
      isPositive: true,
    ),
    OverviewMetric(
      label: 'Profile Visits',
      value: '2,140',
      delta: '+4.2% vs last 7d',
      isPositive: true,
    ),
  ];

  static const List<DailyTrendPoint> sevenDayTrends = [
    DailyTrendPoint(day: 'Mon', views: 12400, reach: 8600),
    DailyTrendPoint(day: 'Tue', views: 14100, reach: 9400),
    DailyTrendPoint(day: 'Wed', views: 11200, reach: 7800),
    DailyTrendPoint(day: 'Thu', views: 9800, reach: 6500),
    DailyTrendPoint(day: 'Fri', views: 10500, reach: 7100),
    DailyTrendPoint(day: 'Sat', views: 8300, reach: 5400),
    DailyTrendPoint(day: 'Sun', views: 7600, reach: 4900),
  ];

  static const List<ReelPerformance> recentReels = [
    ReelPerformance(
      id: 'R-104',
      title: '3 Lighting Mistakes Ruining Desk Setups',
      postedAgo: '2d ago',
      duration: '0:24',
      views: 6840,
      reach: 5120,
      likes: 310,
      comments: 24,
      shares: 48,
      saves: 92,
      avgWatchSec: 9.4,
      hookHoldRate: 0.41,
      statusTag: 'Hook Drop',
    ),
    ReelPerformance(
      id: 'R-103',
      title: 'Minimal Android Workflow in 30 Seconds',
      postedAgo: '5d ago',
      duration: '0:31',
      views: 19450,
      reach: 14800,
      likes: 980,
      comments: 61,
      shares: 215,
      saves: 410,
      avgWatchSec: 21.8,
      hookHoldRate: 0.72,
      statusTag: 'Strong',
    ),
    ReelPerformance(
      id: 'R-102',
      title: 'Why I Switched to Monochrome UI Design',
      postedAgo: '8d ago',
      duration: '0:19',
      views: 15200,
      reach: 11300,
      likes: 740,
      comments: 43,
      shares: 132,
      saves: 295,
      avgWatchSec: 14.6,
      hookHoldRate: 0.66,
      statusTag: 'Strong',
    ),
    ReelPerformance(
      id: 'R-101',
      title: 'Quick Desk Tour & Audio Chain Breakdown',
      postedAgo: '12d ago',
      duration: '0:42',
      views: 5390,
      reach: 4100,
      likes: 215,
      comments: 19,
      shares: 22,
      saves: 54,
      avgWatchSec: 11.2,
      hookHoldRate: 0.38,
      statusTag: 'Low Retention',
    ),
  ];

  static const int demoHealthScore = 74;

  static const List<DiagnosticItem> diagnostics = [
    DiagnosticItem(
      severity: 'HIGH PRIORITY',
      title: '3-Second Hook Drop on Recent Reels',
      evidence:
          'Reels R-104 and R-101 held 41% and 38% of viewers past 3 seconds, compared to 69% average on top-performing posts.',
      recommendation:
          'Lead with the final result in frame 1 and cut intro greetings longer than 1.5 seconds.',
    ),
    DiagnosticItem(
      severity: 'MODERATE',
      title: 'Weekend Reach Compression (-34%)',
      evidence:
          'Saturday and Sunday reach averaged 5.15K vs 8.55K on Monday–Wednesday.',
      recommendation:
          'Schedule high-save tutorial Reels between Tuesday and Thursday when non-follower discovery peaks.',
    ),
    DiagnosticItem(
      severity: 'POSITIVE SIGNAL',
      title: 'High Save-to-Reach Ratio on Practical Guides',
      evidence:
          'Tutorial Reels generate 2.7% saves per reached account, indicating strong bookmark intent.',
      recommendation:
          'Turn top-saved Reels into a numbered 3-part series to compound profile visits.',
    ),
  ];
}
