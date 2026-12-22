import 'package:flutter_test/flutter_test.dart';
import 'package:instaiq/data/live_insights_data.dart';

void main() {
  test('chart points sort media chronologically and preserve metrics', () {
    final points = LiveInsightsData.chartPoints({
      'media': [
        {'timestamp': '2026-12-20T10:00:00Z', 'views': 200, 'reach': 120},
        {'timestamp': '2026-12-19T10:00:00Z', 'views': 100, 'reach': 60},
      ],
    });

    expect(points.map((point) => point.views), [100, 200]);
    expect(points.map((point) => point.reach), [60, 120]);
  });

  test('chart falls back to daily reach when media is unavailable', () {
    final points = LiveInsightsData.chartPoints({
      'media': [],
      'daily_reach': [
        {'date': '2026-12-20T00:00:00Z', 'reach': 450},
      ],
    });

    expect(points, hasLength(1));
    expect(points.single.reach, 450);
    expect(points.single.views, 0);
  });

  test('live media conversion keeps Instagram engagement values', () {
    final reel = LiveInsightsData.toReelPerformance({
      'id': 'reel-1',
      'caption': 'A real caption',
      'media_product_type': 'REELS',
      'views': 1200,
      'reach': 900,
      'likes': 70,
      'comments': 8,
      'saved': 12,
      'shares': 5,
      'engagement_rate': 10.56,
      'avg_watch_time_ms': 4200,
    });

    expect(reel.title, 'A real caption');
    expect(reel.views, 1200);
    expect(reel.reach, 900);
    expect(reel.likes, 70);
    expect(reel.comments, 8);
    expect(reel.saves, 12);
    expect(reel.shares, 5);
    expect(reel.engagementRate, 10.56);
    expect(reel.avgWatchSec, 4.2);
  });

  test('live diagnostics compare reach, watch time, and Reel performance', () {
    final findings = LiveInsightsData.diagnostics(
      {
        'summary': {'total_reach': 800},
        'media': [
          {
            'caption': 'Top Reel',
            'is_reel': true,
            'views': 500,
            'reach': 400,
            'saved': 20,
            'shares': 5,
            'avg_watch_time_ms': 6000,
          },
          {
            'caption': 'Lowest Reel',
            'is_reel': true,
            'views': 100,
            'reach': 80,
            'saved': 2,
            'shares': 3,
            'avg_watch_time_ms': 2000,
          },
        ],
      },
      {'followers_count': 1000},
    );

    expect(findings.map((item) => item.title), contains('Save-to-share ratio'));
    expect(
      findings.map((item) => item.title),
      contains('Reel watch-time retention'),
    );
    expect(
      findings.map((item) => item.title),
      contains('Reach-to-follower ratio'),
    );
    expect(findings.last.evidence, contains('Top Reel'));
    expect(findings.last.evidence, contains('Lowest Reel'));
  });
}
