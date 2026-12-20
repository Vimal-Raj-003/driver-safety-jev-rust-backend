import 'package:material_ui/material_ui.dart';

typedef VisionEventHandler = void Function(Map<String, dynamic> event);

class VisionBridge {
  static bool get isLiveCameraSupported => false;

  static void initialize(VisionEventHandler onEvent) {}

  static Widget? buildLiveCameraPreview() => null;

  static Future<bool> requestCameraAccess() async => true;

  static Future<bool> startFaceCalibration() async => true;

  static void stopFaceCalibration() {}

  static void setVehicleSpeed(int kmh) {}

  static void saveLocalValue(String key, String value) {}

  static String getLocalValue(String key) => '';

  static void removeLocalValue(String key) {}

  static void setBrowserBackGuard(bool enabled) {}

  static void requestLocationAccess() {}

  static Future<bool> startDrivingMonitor() async => true;

  static void setPaused(bool paused) {}

  static void stopDrivingMonitor() {}

  static void stopCameraCompletely() {}

  static void setAudioEnabled(bool enabled) {}

  static void acknowledgeAwakeFromUi() {}

  static void triggerLoudAlarmFromUi(String mode) {}

  static void startEmergencyCall({
    required String phone,
    required String contactName,
    bool dialNativeSheet = false,
  }) {}

  static void cutEmergencyCall() {}

  static void openExternalUrl(String url) {}
}
