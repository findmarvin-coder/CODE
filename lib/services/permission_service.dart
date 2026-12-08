import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionResult {
  const PermissionResult({
    required this.granted,
    required this.permanentlyDenied,
  });

  final bool granted;
  final bool permanentlyDenied;
}

class PermissionService {
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  Future<int> _androidSdkInt() async {
    if (!Platform.isAndroid) return 33;
    final info = await _deviceInfo.androidInfo;
    return info.version.sdkInt;
  }

  Future<PermissionResult> requestAudioLibraryPermissions() async {
    if (!Platform.isAndroid) {
      return const PermissionResult(granted: true, permanentlyDenied: false);
    }

    final sdkInt = await _androidSdkInt();

    if (sdkInt >= 33) {
      // Android 13+ uses granular READ_MEDIA_AUDIO + optional notification permission
      final audioStatus = await Permission.audio.request();
      await Permission.notification.request();

      return PermissionResult(
        granted: audioStatus.isGranted,
        permanentlyDenied: audioStatus.isPermanentlyDenied,
      );
    } else {
      final storageStatus = await Permission.storage.request();
      return PermissionResult(
        granted: storageStatus.isGranted,
        permanentlyDenied: storageStatus.isPermanentlyDenied,
      );
    }
  }

  Future<bool> hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final sdkInt = await _androidSdkInt();
    if (sdkInt >= 33) {
      return await Permission.audio.isGranted;
    }
    return await Permission.storage.isGranted;
  }

  Future<void> openSystemSettings() async {
    await openAppSettings();
  }
}
