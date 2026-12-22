import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/app_theme.dart';
import 'features/connect/connect_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/doctor/doctor_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/reels/reels_screen.dart';
import 'services/instagram_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: InstagramAuthService.supabaseUrl,
    publishableKey: InstagramAuthService.supabasePublishableKey,
  );

  await InstagramAuthService.instance.init();

  runApp(const InstaIqApp());
}

class InstaIqApp extends StatelessWidget {
  const InstaIqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'INSTA IQ',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const _RootFlow(),
    );
  }
}

class _RootFlow extends StatefulWidget {
  const _RootFlow();

  @override
  State<_RootFlow> createState() => _RootFlowState();
}

class _RootFlowState extends State<_RootFlow> {
  bool _inDemoDashboard = false;
  bool _forceConnectScreen = false;

  @override
  void initState() {
    super.initState();
    InstagramAuthService.instance.connectedAccount.addListener(
      _onAccountChange,
    );
  }

  void _onAccountChange() {
    if (!mounted) return;
    final hasAccount =
        InstagramAuthService.instance.connectedAccount.value != null;
    if (hasAccount) {
      setState(() {
        _forceConnectScreen = false;
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    InstagramAuthService.instance.connectedAccount.removeListener(
      _onAccountChange,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasConnectedAccount =
        InstagramAuthService.instance.connectedAccount.value != null;

    if (_forceConnectScreen || (!hasConnectedAccount && !_inDemoDashboard)) {
      return ConnectScreen(
        onEnterDemoMode: () => setState(() {
          _forceConnectScreen = false;
          _inDemoDashboard = true;
        }),
      );
    }

    return MainShell(
      onReturnToConnect: () => setState(() {
        _inDemoDashboard = false;
        _forceConnectScreen = true;
      }),
    );
  }
}

class MainShell extends StatefulWidget {
  final VoidCallback onReturnToConnect;

  const MainShell({super.key, required this.onReturnToConnect});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const List<String> _tabLabels = [
    '01 PULSE',
    '02 REELS',
    '03 DOCTOR',
    '04 SETUP',
  ];

  @override
  Widget build(BuildContext context) {
    final auth = InstagramAuthService.instance;
    final pages = [
      DashboardScreen(
        onOpenConnect: widget.onReturnToConnect,
        onOpenDoctor: () => setState(() => _currentIndex = 2),
        onOpenReels: () => setState(() => _currentIndex = 1),
      ),
      const ReelsScreen(),
      const DoctorScreen(),
      ProfileScreen(onOpenConnect: widget.onReturnToConnect),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Swiss Editorial Masthead
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  auth.connectedAccount,
                  auth.isLoadingInsights,
                ]),
                builder: (context, _) {
                  final account = auth.connectedAccount.value;
                  final username = account?['username']?.toString();
                  final isConnected = username != null && username.isNotEmpty;
                  final isSyncing = auth.isLoadingInsights.value;

                  return Row(
                    children: [
                      const Text(
                        'INSTA IQ',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '/',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          isConnected
                              ? '@${username.toUpperCase()}'
                              : 'DEMO MODE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.amber,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: isConnected
                            ? (isSyncing ? null : auth.refreshInsights)
                            : widget.onReturnToConnect,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          color: Colors.transparent,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                color: isConnected
                                    ? (isSyncing
                                          ? AppColors.amber
                                          : AppColors.emerald)
                                    : AppColors.amber,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isConnected
                                    ? (isSyncing ? 'SYNCING' : 'SYNC')
                                    : 'CONNECT',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            // Top Horizontal Segmented Tabs (Zero Bottom Nav)
            Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Row(
                children: List.generate(_tabLabels.length, (index) {
                  final selected = _currentIndex == index;
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _currentIndex = index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.surface
                              : AppColors.background,
                          border: Border(
                            right: index < _tabLabels.length - 1
                                ? const BorderSide(
                                    color: AppColors.border,
                                    width: 1,
                                  )
                                : BorderSide.none,
                            bottom: BorderSide(
                              color: selected
                                  ? AppColors.amber
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _tabLabels[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected
                                ? AppColors.amber
                                : AppColors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            // Active Screen Content
            Expanded(
              child: IndexedStack(index: _currentIndex, children: pages),
            ),
          ],
        ),
      ),
    );
  }
}
