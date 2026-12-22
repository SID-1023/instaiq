// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:instaiq/main.dart';
import 'package:instaiq/services/instagram_auth_service.dart';

void main() {
  testWidgets('InstaIqApp renders', (WidgetTester tester) async {
    await tester.pumpWidget(const InstaIqApp());
    expect(find.text('INSTA IQ'), findsOneWidget);
  });

  testWidgets('connected account renders before insights are available', (
    WidgetTester tester,
  ) async {
    final auth = InstagramAuthService.instance;
    addTearDown(() {
      auth.connectedAccount.value = null;
      auth.liveInsights.value = null;
      auth.isLoadingInsights.value = false;
      auth.lastError.value = null;
    });

    auth.connectedAccount.value = null;
    auth.liveInsights.value = null;

    await tester.pumpWidget(const InstaIqApp());
    expect(find.text('Connect with Instagram'), findsOneWidget);

    auth.connectedAccount.value = {
      'username': 'live_creator',
      'followers_count': null,
      'follows_count': 'unknown',
      'media_count': null,
    };
    await tester.pump();

    expect(find.byType(MainShell), findsOneWidget);
    expect(tester.takeException(), isNull);

    auth.liveInsights.value = {
      'media': null,
      'summary': null,
      'daily_reach': null,
    };
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
