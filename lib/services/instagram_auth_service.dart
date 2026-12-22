import 'dart:async';
import 'dart:math';
import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

typedef InstagramAccountMap = Map<String, dynamic>;

class InstagramAuthService with WidgetsBindingObserver {
  InstagramAuthService._();
  static final InstagramAuthService instance = InstagramAuthService._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static const String metaAppId = String.fromEnvironment('META_APP_ID');
  static const String metaConfigId = String.fromEnvironment('META_CONFIG_ID');
  static const String redirectUri =
      '$supabaseUrl/functions/v1/instagram-callback';

  static void assertConfigured() {
    if (supabaseUrl.isEmpty ||
        supabasePublishableKey.isEmpty ||
        metaAppId.isEmpty ||
        metaConfigId.isEmpty) {
      throw StateError(
        'Missing --dart-define-from-file=dart_defines.json configuration.',
      );
    }
  }

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;
  Timer? _pollTimer;
  bool _pollInProgress = false;
  String? _lastHandledCode;

  final ValueNotifier<InstagramAccountMap?> connectedAccount =
      ValueNotifier<InstagramAccountMap?>(null);
  final ValueNotifier<InstagramAccountMap?> liveInsights =
      ValueNotifier<InstagramAccountMap?>(null);
  final ValueNotifier<bool> isLoadingInsights = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isConnecting = ValueNotifier<bool>(false);
  final ValueNotifier<String?> lastError = ValueNotifier<String?>(null);

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> init() async {
    assertConfigured();
    WidgetsBinding.instance.addObserver(this);
    await _ensureSignedIn();
    await loadSavedAccount();

    final initialUri = await _appLinks.getInitialLink();
    if (initialUri != null) {
      await _handleIncomingUri(initialUri);
    }

    _linkSub ??= _appLinks.uriLinkStream.listen(
      _handleIncomingUri,
      onError: (err) {
        _stopPolling();
        isConnecting.value = false;
        lastError.value = 'Link error: $err';
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_loadAccountAfterResume());
    }
  }

  Future<void> _loadAccountAfterResume() async {
    try {
      await loadSavedAccount();
    } catch (e) {
      lastError.value = e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> _ensureSignedIn() async {
    if (_client.auth.currentSession == null) {
      await _client.auth.signInAnonymously();
    }
  }

  Future<bool> loadSavedAccount() async {
    final user = _client.auth.currentUser;
    if (user == null) return false;

    final row = await _client
        .from('instagram_accounts')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    if (row != null) {
      connectedAccount.value = InstagramAccountMap.from(row);
      _stopPolling();
      isConnecting.value = false;
      lastError.value = null;
      if (liveInsights.value == null && !isLoadingInsights.value) {
        unawaited(refreshInsights());
      }
      return true;
    }

    final errState = await _client
        .from('oauth_states')
        .select('state')
        .eq('user_id', user.id)
        .like('state', 'ERR:%')
        .maybeSingle();

    if (errState != null && errState['state'] != null) {
      final serverErr = errState['state'].toString().replaceFirst('ERR:', '');
      await _client.from('oauth_states').delete().eq('user_id', user.id);
      _stopPolling();
      isConnecting.value = false;
      lastError.value = serverErr;
    }

    return false;
  }

  Future<void> refreshInsights() async {
    if (connectedAccount.value == null || isLoadingInsights.value) return;
    lastError.value = null;
    isLoadingInsights.value = true;

    try {
      await _ensureSignedIn();
      final response = await _client.functions.invoke('instagram-insights');
      final data = response.data;
      if (response.status == 200 && data is Map) {
        final map = InstagramAccountMap.from(data);
        liveInsights.value = map;
        if (map['account'] is Map) {
          connectedAccount.value = InstagramAccountMap.from(
            map['account'] as Map,
          );
        }
      } else {
        final message = data is Map && data['error'] != null
            ? data['error'].toString()
            : 'Instagram insights request failed (${response.status}).';
        lastError.value = message;
      }
    } catch (e) {
      lastError.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoadingInsights.value = false;
    }
  }

  String _generateStateToken() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();
    return List.generate(32, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  void _startPollingForAccount() {
    _stopPolling();
    int attempts = 0;
    _pollInProgress = false;
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (_pollInProgress || !isConnecting.value) return;
      _pollInProgress = true;
      attempts++;
      try {
        final found = await loadSavedAccount();
        if (found) {
          _stopPolling();
        } else if (attempts >= 60) {
          _stopPolling();
          isConnecting.value = false;
          lastError.value =
              'Instagram connection timed out. Please try connecting again.';
        }
      } catch (e) {
        lastError.value = e.toString().replaceFirst('Exception: ', '');
        if (attempts >= 60) {
          _stopPolling();
          isConnecting.value = false;
        }
      } finally {
        _pollInProgress = false;
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> startInstagramLogin() async {
    lastError.value = null;
    isConnecting.value = true;

    try {
      await _ensureSignedIn();
      final user = _client.auth.currentUser!;
      final state = '${user.id}.${_generateStateToken()}';

      try {
        await _client.from('oauth_states').delete().eq('user_id', user.id);
        await _client.from('oauth_states').insert({
          'state': state,
          'user_id': user.id,
        });
      } catch (_) {
        // Fallback still works via user.id embedded in state
      }

      final loginUri = Uri.https('www.facebook.com', '/v27.0/dialog/oauth', {
        'client_id': metaAppId,
        'redirect_uri': redirectUri,
        'config_id': metaConfigId,
        'response_type': 'code',
        'override_default_response_type': 'true',
        'state': state,
      });

      final opened = await launchUrl(
        loginUri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        isConnecting.value = false;
        lastError.value = 'Could not open browser for Instagram login.';
        return;
      }

      _startPollingForAccount();
    } catch (e) {
      _stopPolling();
      isConnecting.value = false;
      lastError.value = e.toString();
    }
  }

  Future<void> _handleIncomingUri(Uri uri) async {
    if (uri.scheme != 'instaiq' || uri.host != 'oauth-callback') return;

    final error = uri.queryParameters['error'];
    if (error != null) {
      _stopPolling();
      isConnecting.value = false;
      lastError.value = uri.queryParameters['error_description'] ?? error;
      return;
    }

    if (uri.queryParameters['status'] == 'connected') {
      try {
        final found = await loadSavedAccount();
        if (!found) {
          lastError.value =
              'Instagram connected, but the saved account could not be loaded.';
        }
      } catch (e) {
        lastError.value = e.toString().replaceFirst('Exception: ', '');
      } finally {
        _stopPolling();
        isConnecting.value = false;
      }
      return;
    }

    final code = uri.queryParameters['code'];
    if (code == null || code.isEmpty || code == _lastHandledCode) return;
    _lastHandledCode = code;
    isConnecting.value = true;
    lastError.value = null;

    try {
      await _ensureSignedIn();

      final response = await _client.functions.invoke(
        'instagram-exchange',
        body: {'code': code},
      );

      final data = response.data;
      if (response.status != 200 || data is! Map || data['account'] == null) {
        final msg = (data is Map && data['error'] != null)
            ? data['error'].toString()
            : 'Failed to connect Instagram account.';
        throw Exception(msg);
      }

      connectedAccount.value = InstagramAccountMap.from(data['account'] as Map);
      unawaited(refreshInsights());
    } catch (e) {
      lastError.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _stopPolling();
      isConnecting.value = false;
    }
  }

  Future<bool> openInstagramUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void dispose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    _linkSub?.cancel();
  }
}
