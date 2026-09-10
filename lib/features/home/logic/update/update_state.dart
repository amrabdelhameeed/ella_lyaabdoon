part of 'update_cubit.dart';

enum AppUpdateStatus {
  idle,
  checking,
  updateAvailable,
  noUpdate,
  downloading,
  downloaded,
  error,
}

class UpdateState {
  final AppUpdateStatus status;
  final shorebird.Patch? currentPatch;
  final double downloadProgress;
  final String? errorMessage;

  UpdateState({
    this.status = AppUpdateStatus.idle,
    this.currentPatch,
    this.downloadProgress = 0.0,
    this.errorMessage,
  });

  UpdateState copyWith({
    AppUpdateStatus? status,
    shorebird.Patch? currentPatch,
    double? downloadProgress,
    String? errorMessage,
  }) {
    return UpdateState(
      status: status ?? this.status,
      currentPatch: currentPatch ?? this.currentPatch,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}