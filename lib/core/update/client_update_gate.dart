import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../config/app_config.dart';
import '../constants/app_strings.dart';
import '../widgets/app_feedback.dart';
import 'client_update_policy.dart';

const String _playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.firinnet.firin_defter';
const String _dismissedOnKey = 'client_update_recommended_dismissed_on';

final clientUpdateRepositoryProvider = Provider<ClientUpdateRepository>((ref) {
  if (!AppConfig.supabaseEnabled) return const NoopClientUpdateRepository();
  return SupabaseClientUpdateRepository(sb.Supabase.instance.client);
});

/// Platform + build numarası; okunamazsa null (kontrol yapılmaz).
final clientBuildInfoProvider =
    FutureProvider<({String platform, int build})?>((ref) async {
  final platform = switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => null,
  };
  if (platform == null) return null;
  try {
    final build = int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
    return build == null ? null : (platform: platform, build: build);
  } catch (_) {
    return null;
  }
});

final clientUpdatePolicyProvider =
    FutureProvider<ClientUpdatePolicy>((ref) async {
  final repo = ref.watch(clientUpdateRepositoryProvider);
  if (repo is NoopClientUpdateRepository) return ClientUpdatePolicy.ok;
  final info = await ref.watch(clientBuildInfoProvider.future);
  if (info == null) return ClientUpdatePolicy.ok;
  return repo.fetch(platform: info.platform, build: info.build);
});

/// Uygulama içeriğinin üstünde güncelleme önerisi gösterir; içeriği hiçbir
/// durumda engellemez. Politika yüklenirken / hata verdiğinde yalnız [child].
class ClientUpdateGate extends ConsumerStatefulWidget {
  const ClientUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ClientUpdateGate> createState() => _ClientUpdateGateState();
}

class _ClientUpdateGateState extends ConsumerState<ClientUpdateGate> {
  bool _sessionDismissed = false;
  bool? _dismissedToday;
  bool _loadingDismissed = false;

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<void> _loadDismissed() async {
    var dismissed = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      dismissed = prefs.getString(_dismissedOnKey) == _today();
    } catch (_) {
      // Tercih okunamazsa öneri gösterilir; içerik yine engellenmez.
    }
    if (mounted) setState(() => _dismissedToday = dismissed);
  }

  Future<void> _dismissRecommended() async {
    setState(() => _sessionDismissed = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dismissedOnKey, _today());
    } catch (_) {}
  }

  Future<void> _openStore(ClientUpdatePolicy policy) async {
    final url = policy.storeUrl ??
        (defaultTargetPlatform == TargetPlatform.android ? _playStoreUrl : null);
    var opened = false;
    if (url != null) {
      try {
        opened = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {}
    }
    if (!opened && mounted) {
      AppFeedback.info(context, AppStrings.updateOpenStoreError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final policy =
        ref.watch(clientUpdatePolicyProvider).valueOrNull ?? ClientUpdatePolicy.ok;
    Widget? overlay;
    if (!_sessionDismissed) {
      switch (policy.status) {
        case ClientUpdateStatus.ok:
          break;
        case ClientUpdateStatus.recommended:
          if (_dismissedToday == null) {
            if (!_loadingDismissed) {
              _loadingDismissed = true;
              _loadDismissed();
            }
          } else if (!_dismissedToday!) {
            overlay = _RecommendedBanner(
              message: policy.message ?? AppStrings.updateRecommendedBody,
              onUpdate: () => _openStore(policy),
              onDismiss: _dismissRecommended,
            );
          }
        case ClientUpdateStatus.required:
          overlay = _RequiredPanel(
            message: policy.message ?? AppStrings.updateRequiredBody,
            onUpdate: () => _openStore(policy),
            onContinue: () => setState(() => _sessionDismissed = true),
          );
      }
    }
    if (overlay == null) return widget.child;
    return Stack(children: [widget.child, overlay]);
  }
}

class _RecommendedBanner extends StatelessWidget {
  const _RecommendedBanner({
    required this.message,
    required this.onUpdate,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onUpdate;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: AppSpacing.m,
      right: AppSpacing.m,
      top: 0,
      child: SafeArea(
        child: Material(
          key: const ValueKey('client_update_recommended'),
          color: AppColors.surface,
          elevation: 3,
          borderRadius: BorderRadius.circular(AppRadius.m),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.l,
              AppSpacing.s,
              AppSpacing.xs,
              AppSpacing.s,
            ),
            child: Row(
              children: [
                const Icon(Icons.system_update_rounded, color: AppColors.info),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        AppStrings.updateRecommendedTitle,
                        style: AppTypography.sectionTitle,
                      ),
                      Text(
                        message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const ValueKey('client_update_recommended_update'),
                  onPressed: onUpdate,
                  child: const Text(AppStrings.updateActionUpdate),
                ),
                // Tooltip YOK: gate MaterialApp.builder'da, router'ın Overlay'inin
                // üstünde durur; Tooltip Overlay ister. Erişilebilirlik Semantics ile.
                Semantics(
                  button: true,
                  label: AppStrings.updateDismiss,
                  child: IconButton(
                    key: const ValueKey('client_update_recommended_dismiss'),
                    onPressed: onDismiss,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RequiredPanel extends StatelessWidget {
  const _RequiredPanel({
    required this.message,
    required this.onUpdate,
    required this.onContinue,
  });

  final String message;
  final VoidCallback onUpdate;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Material(
        key: const ValueKey('client_update_required'),
        color: AppColors.background,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.system_update_rounded,
                    size: 56,
                    color: AppColors.info,
                  ),
                  const SizedBox(height: AppSpacing.l),
                  const Text(
                    AppStrings.updateRequiredTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMedium
                        .copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    key: const ValueKey('client_update_required_update'),
                    onPressed: onUpdate,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: const Text(AppStrings.updateActionUpdate),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  // Kilitlemez: kullanıcı her zaman uygulamaya devam edebilir.
                  TextButton(
                    key: const ValueKey('client_update_required_continue'),
                    onPressed: onContinue,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text(AppStrings.updateActionLater),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
