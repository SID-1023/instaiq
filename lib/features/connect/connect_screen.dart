import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../services/instagram_auth_service.dart';

class ConnectScreen extends StatelessWidget {
  final VoidCallback onEnterDemoMode;

  const ConnectScreen({super.key, required this.onEnterDemoMode});

  @override
  Widget build(BuildContext context) {
    final auth = InstagramAuthService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('INSTA IQ'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'LIVE OAUTH',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: AppColors.textPrimary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Diagnose reach drops with official Instagram Insights.',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Connect an eligible Instagram Creator or Business account via Meta’s official OAuth API—no password sharing, no scraping.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RequirementRow(
                      icon: Icons.verified_user_outlined,
                      text: 'Official Meta Instagram Login (OAuth 2.0)',
                    ),
                    SizedBox(height: 10),
                    _RequirementRow(
                      icon: Icons.bar_chart_rounded,
                      text: 'Requires Creator or Business account for Insights',
                    ),
                    SizedBox(height: 10),
                    _RequirementRow(
                      icon: Icons.lock_outline_rounded,
                      text: 'Tokens stored securely server-side in Supabase',
                    ),
                  ],
                ),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: Listenable.merge([
                  auth.isConnecting,
                  auth.lastError,
                  auth.connectedAccount,
                ]),
                builder: (context, _) {
                  final connecting = auth.isConnecting.value;
                  final error = auth.lastError.value;
                  final savedUsername = auth.connectedAccount.value?['username']
                      ?.toString();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.textSecondary),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  error,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      ElevatedButton.icon(
                        onPressed: connecting
                            ? null
                            : () => auth.startInstagramLogin(),
                        icon: connecting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.textPrimary,
                                ),
                              )
                            : const Icon(Icons.login_rounded, size: 18),
                        label: Text(
                          connecting
                              ? 'Waiting for Instagram Login...'
                              : 'Connect with Instagram',
                        ),
                      ),
                      if (connecting) ...[
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () => auth.isConnecting.value = false,
                          child: const Text(
                            'Cancel Login',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      if (savedUsername != null &&
                          savedUsername.isNotEmpty &&
                          !connecting) ...[
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: onEnterDemoMode,
                          child: Text('Continue as @$savedUsername'),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onEnterDemoMode,
                  child: const Text('Preview Dashboard with Demo Data'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _RequirementRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.textPrimary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
