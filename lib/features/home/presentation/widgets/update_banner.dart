import 'package:easy_localization/easy_localization.dart';
import 'package:ella_lyaabdoon/features/home/logic/update/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';

/// Inline update card shown at the top of the screen when a Shorebird
/// code-push update is available. Hidden otherwise.
///
/// Flow driven by [UpdateCubit] state:
///   updateAvailable → prompt with "Update Now" button
///   downloading     → progress indicator
///   downloaded      → "Restart required" prompt
///   error           → retry / dismiss
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key});

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UpdateCubit, UpdateState>(
      builder: (context, state) {
        if (_dismissed && state.status == AppUpdateStatus.updateAvailable) {
          return const SizedBox.shrink();
        }

        switch (state.status) {
          case AppUpdateStatus.updateAvailable:
            return _UpdateAvailableCard(
              onUpdate: () =>
                  context.read<UpdateCubit>().downloadAndInstallUpdate(),
              onDismiss: () => setState(() => _dismissed = true),
            );
          case AppUpdateStatus.downloading:
            return const _UpdateDownloadingCard();
          case AppUpdateStatus.downloaded:
            return _UpdateRestartCard(
              onRestart: () => SystemNavigator.pop(),
            );
          case AppUpdateStatus.error:
            return _UpdateErrorCard(
              onRetry: () =>
                  context.read<UpdateCubit>().downloadAndInstallUpdate(),
              onDismiss: () => setState(() => _dismissed = true),
            );
          case AppUpdateStatus.idle:
          case AppUpdateStatus.checking:
          case AppUpdateStatus.noUpdate:
            return const SizedBox.shrink();
        }
      },
    );
  }
}

class _UpdateAvailableCard extends StatelessWidget {
  final VoidCallback onUpdate;
  final VoidCallback onDismiss;

  const _UpdateAvailableCard({required this.onUpdate, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return _bannerShell(
      context,
      color: primary,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: isDark ? 0.20 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.system_update_alt_rounded,
                size: 22, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'update_available'.tr(),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'update_available_desc'.tr(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: onUpdate,
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: theme.colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text('update_now'.tr()),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close),
            visualDensity: VisualDensity.compact,
            tooltip: 'update_later'.tr(),
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _UpdateDownloadingCard extends StatelessWidget {
  const _UpdateDownloadingCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _bannerShell(
      context,
      color: theme.colorScheme.primary,
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'update_downloading'.tr(),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpdateRestartCard extends StatelessWidget {
  final VoidCallback onRestart;

  const _UpdateRestartCard({required this.onRestart});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _bannerShell(
      context,
      color: Colors.green,
      child: Row(
        children: [
          const Icon(Icons.restart_alt_rounded, size: 28, color: Colors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'update_restart_required'.tr(),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'update_restart_desc'.tr(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onRestart,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text('update_restart'.tr()),
          ),
        ],
      ),
    );
  }
}

class _UpdateErrorCard extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  const _UpdateErrorCard({required this.onRetry, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;

    return _bannerShell(
      context,
      color: errorColor,
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 24, color: errorColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'update_error'.tr(),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text('update_now'.tr()),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close),
            visualDensity: VisualDensity.compact,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

Widget _bannerShell(
  BuildContext context, {
  required Color color,
  required Widget child,
}) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  return Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: color.withValues(alpha: isDark ? 0.45 : 0.35),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.10),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}