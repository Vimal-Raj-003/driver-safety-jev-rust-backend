import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';

typedef VisionEventHandler = void Function(Map<String, dynamic> event);

@JS('DriveGuardVision')
extension type _DriveGuardVisionJS._(JSObject _) implements JSObject {
  external void registerCallback(JSFunction cb);
  external void attachPreviewElement(JSObject container);
  external JSPromise<JSBoolean> requestCameraAccess();
  external JSPromise<JSBoolean> startFaceCalibration();
  external void stopFaceCalibration();
  external void setVehicleSpeed(int kmh);
  external void saveLocalValue(String key, String val);
  external String getLocalValue(String key);
  external void removeLocalValue(String key);
  external void setBrowserBackGuard(bool enabled);
  external void requestLocationAccess();
  external JSPromise<JSBoolean> startDrivingMonitor();
  external void setPaused(bool paused);
  external void stopDrivingMonitor();
  external void stopCameraCompletely();
  external void setAudioEnabled(bool enabled);
  external void acknowledgeAwakeFromUi();
  external void triggerLoudAlarmFromUi(String mode);
  external void startEmergencyCall(
    String phone,
    String contactName,
    bool dialNativeSheet,
  );
  external void cutEmergencyCall();
  external void openExternalUrl(String url);
}

@JS('DriveGuardVision')
external _DriveGuardVisionJS? get _dgVision;

@JS('document')
external _DomDocumentJS get _domDocument;

extension type _DomDocumentJS._(JSObject _) implements JSObject {
  external JSObject createElement(String tagName);
}

extension type _HtmlStyleElement._(JSObject _) implements JSObject {
  external _CssStyleJS get style;
}

extension type _CssStyleJS._(JSObject _) implements JSObject {
  external set width(String v);
  external set height(String v);
  external set overflow(String v);
  external set borderRadius(String v);
}

class VisionBridge {
  static bool _factoryRegistered = false;
  static const String _viewType = 'driveguard-live-camera-view';

  static bool get isLiveCameraSupported => _dgVision != null;

  static Future<void> initStorage() async {}

  static void initialize(VisionEventHandler onEvent) {
    if (!_factoryRegistered) {
      _factoryRegistered = true;
      ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
        final div = _domDocument.createElement('div');
        final styled = _HtmlStyleElement._(div);
        styled.style.width = '100%';
        styled.style.height = '100%';
        styled.style.overflow = 'hidden';
        styled.style.borderRadius = '20px';
        _dgVision?.attachPreviewElement(div);
        return div;
      });
    }

    _dgVision?.registerCallback(
      ((JSString jsonPayload) {
        try {
          final map =
              jsonDecode(jsonPayload.toDart) as Map<String, dynamic>;
          onEvent(map);
        } catch (_) {}
      }).toJS,
    );
  }

  static Widget? buildLiveCameraPreview() {
    if (_dgVision == null) return null;
    return const HtmlElementView(viewType: _viewType);
  }

  static Future<bool> requestCameraAccess() async {
    final v = _dgVision;
    if (v == null) return false;
    try {
      final res = await v.requestCameraAccess().toDart;
      return res.toDart;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> startFaceCalibration() async {
    final v = _dgVision;
    if (v == null) return false;
    try {
      final res = await v.startFaceCalibration().toDart;
      return res.toDart;
    } catch (_) {
      return false;
    }
  }

  static void stopFaceCalibration() {
    _dgVision?.stopFaceCalibration();
  }

  static void setVehicleSpeed(int kmh) {
    _dgVision?.setVehicleSpeed(kmh);
  }

  static void saveLocalValue(String key, String value) {
    _dgVision?.saveLocalValue(key, value);
  }

  static String getLocalValue(String key) {
    return _dgVision?.getLocalValue(key) ?? '';
  }

  static void removeLocalValue(String key) {
    _dgVision?.removeLocalValue(key);
  }

  static void setBrowserBackGuard(bool enabled) {
    _dgVision?.setBrowserBackGuard(enabled);
  }

  static void requestLocationAccess() {
    _dgVision?.requestLocationAccess();
  }

  static Future<bool> startDrivingMonitor() async {
    final v = _dgVision;
    if (v == null) return false;
    try {
      final res = await v.startDrivingMonitor().toDart;
      return res.toDart;
    } catch (_) {
      return false;
    }
  }

  static void setPaused(bool paused) {
    _dgVision?.setPaused(paused);
  }

  static void stopDrivingMonitor() {
    _dgVision?.stopDrivingMonitor();
  }

  static void stopCameraCompletely() {
    _dgVision?.stopCameraCompletely();
  }

  static void setAudioEnabled(bool enabled) {
    _dgVision?.setAudioEnabled(enabled);
  }

  static void acknowledgeAwakeFromUi() {
    _dgVision?.acknowledgeAwakeFromUi();
  }

  static void triggerLoudAlarmFromUi(String mode) {
    _dgVision?.triggerLoudAlarmFromUi(mode);
  }

  static void startEmergencyCall({
    required String phone,
    required String contactName,
    bool dialNativeSheet = false,
  }) {
    _dgVision?.startEmergencyCall(phone, contactName, dialNativeSheet);
  }

  static void cutEmergencyCall() {
    _dgVision?.cutEmergencyCall();
  }

  static void openExternalUrl(String url) {
    _dgVision?.openExternalUrl(url);
  }
}
