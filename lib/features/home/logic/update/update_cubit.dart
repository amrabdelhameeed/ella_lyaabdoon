import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart'
    as shorebird;

part 'update_state.dart';

class UpdateCubit extends Cubit<UpdateState> {
  final shorebird.ShorebirdUpdater _updater = shorebird.ShorebirdUpdater();

  UpdateCubit() : super(UpdateState());

  Future<void> checkForUpdate() async {
    try {
      emit(state.copyWith(status: AppUpdateStatus.checking));

      final currentPatch = await _updater.readCurrentPatch();
      emit(state.copyWith(currentPatch: currentPatch));

      final status = await _updater.checkForUpdate();
      if (status == shorebird.UpdateStatus.outdated) {
        emit(state.copyWith(status: AppUpdateStatus.updateAvailable));
      } else if (status == shorebird.UpdateStatus.restartRequired) {
        // A patch is already downloaded on disk — app needs a restart.
        emit(state.copyWith(
          status: AppUpdateStatus.downloaded,
          downloadProgress: 1.0,
        ));
      } else {
        emit(state.copyWith(status: AppUpdateStatus.noUpdate));
      }
    } catch (e) {
      debugPrint('⚠️ Update check failed: $e');
      emit(state.copyWith(
        status: AppUpdateStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> downloadAndInstallUpdate() async {
    try {
      emit(state.copyWith(status: AppUpdateStatus.downloading));

      await _updater.update();

      emit(state.copyWith(
        status: AppUpdateStatus.downloaded,
        downloadProgress: 1.0,
      ));
    } catch (e) {
      debugPrint('⚠️ Update download failed: $e');
      emit(state.copyWith(
        status: AppUpdateStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }
}