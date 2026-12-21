import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

typedef VisionEventHandler = void Function(Map<String, dynamic> event);

/// Native Android / iOS Vision, GPS, Gravity IMU & Voice Alarm Bridge.
/// Drops in cleanly behind VisionBridge without touching Web or Rust backend.
class VisionBridge {
  static VisionEventHandler? _onEvent;
  static final ValueNotifier<CameraController?> _cameraNotifier =
      ValueNotifier<CameraController?>(null);

  static CameraController? _controller;
  static CameraDescription? _frontCamera;
  static FaceDetector? _faceDetector;
  static final FlutterTts _tts = FlutterTts();
  static bool _ttsReady = false;

  static StreamSubscription<Position>? _gpsSub;
  static StreamSubscription<AccelerometerEvent>? _accelSub;

  static SharedPreferences? _prefs;
  static final Map<String, String> _memCache = <String, String>{};

  static bool _isCalibrating = false;
  static bool _isDriving = false;
  static bool _isPaused = false;
  static bool _audioEnabled = true;
  static bool _processingFrame = false;
  static DateTime _lastFrameAt = DateTime.fromMillisecondsSinceEpoch(0);
  static DateTime _lastTelemetryAt = DateTime.fromMillisecondsSinceEpoch(0);
  static DateTime _lastAlarmSpokenAt = DateTime.fromMillisecondsSinceEpoch(0);

  // Biometric & Physics state
  static int _vehicleSpeedKmh = 0;
  static double _gravityRollDeg = 0.0;
  static double _liveGForce = 1.0;
  static int _deviceOrientationDeg = 0; // 0, 90, 180, 270 auto-tracked from gravity
  static int _rotationSweepIdx = 0;
  // Personalized & Inclusive Per-Eye Baseline (supports single-eye / differently-abled drivers)
  static double _baselineLeftOpen = 0.80;
  static double _baselineRightOpen = 0.80;
  static String _activeEyeMode = 'both'; // 'both' | 'left_only' | 'right_only'
  static final List<double> _calibLeftSamples = <double>[];
  static final List<double> _calibRightSamples = <double>[];
  static DateTime? _eyesClosedSince;
  static DateTime? _lastBlinkAt;
  static DateTime? _headTurnedBackSince;
  static bool _alarmActive = false;
  static bool _distractionActive = false;

  static bool get isLiveCameraSupported => true;

  static Future<void> initStorage() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      for (final k in _prefs!.getKeys()) {
        final v = _prefs!.getString(k);
        if (v != null) {
          _memCache[k] = v;
        }
      }
      _activeEyeMode = _memCache['dg_eye_mode'] ?? 'both';
      _baselineLeftOpen =
          double.tryParse(_memCache['dg_eye_base_l'] ?? '') ?? 0.80;
      _baselineRightOpen =
          double.tryParse(_memCache['dg_eye_base_r'] ?? '') ?? 0.80;
    } catch (_) {}
  }

  static void initialize(VisionEventHandler onEvent) {
    _onEvent = onEvent;
    _initTts();
  }

  static Future<void> _initTts() async {
    if (_ttsReady) return;
    _ttsReady = true;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.52);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.05);
    } catch (_) {}
  }

  static void _emit(Map<String, dynamic> event) {
    _onEvent?.call(event);
  }

  static Widget? buildLiveCameraPreview() {
    return ValueListenableBuilder<CameraController?>(
      valueListenable: _cameraNotifier,
      builder: (context, ctrl, _) {
        if (ctrl == null || !ctrl.value.isInitialized) {
          return Container(
            color: const Color(0xFF0F172A),
            alignment: Alignment.center,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 10),
                Text(
                  'Starting Front Camera...',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          );
        }
        final previewSize = ctrl.value.previewSize;
        final w = previewSize?.height ?? 480;
        final h = previewSize?.width ?? 640;
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: w,
                height: h,
                child: CameraPreview(ctrl),
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<bool> _ensureFrontCameraReady() async {
    if (_controller != null && _controller!.value.isInitialized) {
      return true;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _emit({'type': 'camera_status', 'granted': false});
        return false;
      }
      _frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final ctrl = CameraController(
        _frontCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await ctrl.initialize();
      _controller = ctrl;
      _cameraNotifier.value = ctrl;
      _emit({'type': 'camera_status', 'granted': true});
      return true;
    } catch (_) {
      _emit({'type': 'camera_status', 'granted': false});
      return false;
    }
  }

  static FaceDetector _ensureFaceDetector() {
    _faceDetector ??= FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableLandmarks: true,
        enableTracking: true,
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.08,
      ),
    );
    return _faceDetector!;
  }

  static Future<bool> requestCameraAccess() async {
    return _ensureFrontCameraReady();
  }

  static Future<bool> startFaceCalibration() async {
    _isCalibrating = true;
    _calibLeftSamples.clear();
    _calibRightSamples.clear();
    final ok = await _ensureFrontCameraReady();
    if (!ok) return false;
    await _startImageStreamIfNeeded();
    return true;
  }

  static void stopFaceCalibration() {
    _isCalibrating = false;
    if (!_isDriving) {
      _stopImageStream();
    }
  }

  static void setVehicleSpeed(int kmh) {
    _vehicleSpeedKmh = kmh;
  }

  static void saveLocalValue(String key, String value) {
    final fullKey = 'dg_$key';
    _memCache[fullKey] = value;
    _prefs?.setString(fullKey, value);
  }

  static String getLocalValue(String key) {
    final fullKey = 'dg_$key';
    return _memCache[fullKey] ?? _prefs?.getString(fullKey) ?? '';
  }

  static void removeLocalValue(String key) {
    final fullKey = 'dg_$key';
    _memCache.remove(fullKey);
    _prefs?.remove(fullKey);
  }

  static void setBrowserBackGuard(bool enabled) {
    // Handled natively by Flutter PopScope on Android/iOS
  }

  static Future<void> requestLocationAccess() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _emit({'type': 'gps', 'granted': false});
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final granted = perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse;
      if (!granted) {
        _emit({'type': 'gps', 'granted': false});
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _emit({
        'type': 'gps',
        'granted': true,
        'lat': pos.latitude,
        'lng': pos.longitude,
        'speedKmh': (pos.speed * 3.6).clamp(0.0, 220.0).round(),
      });
      _startGpsStream();
    } catch (_) {
      _emit({'type': 'gps', 'granted': false});
    }
  }

  static void _startGpsStream() {
    _gpsSub?.cancel();
    _gpsSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      final kmh = (pos.speed * 3.6).clamp(0.0, 220.0).round();
      _vehicleSpeedKmh = kmh;
      _emit({
        'type': 'gps',
        'granted': true,
        'lat': pos.latitude,
        'lng': pos.longitude,
        'speedKmh': kmh,
      });
    }, onError: (_) {});
  }

  static void _startAccelerometerStream() {
    _accelSub?.cancel();
    _accelSub = accelerometerEventStream().listen((ev) {
      final gMag =
          math.sqrt(ev.x * ev.x + ev.y * ev.y + ev.z * ev.z) / 9.80665;
      _liveGForce = gMag;
      _gravityRollDeg = math.atan2(ev.x, ev.y) * 180.0 / math.pi;

      // Auto-detect phone mounting orientation (Portrait / Landscape-Left / Landscape-Right / Inverted)
      if (ev.x.abs() > ev.y.abs() * 1.35) {
        _deviceOrientationDeg = ev.x > 0 ? 270 : 90;
      } else {
        _deviceOrientationDeg = ev.y < -3.5 ? 180 : 0;
      }

      // Severe crash impact (> 2.8G) triggers immediate SOS
      if (_isDriving && !_isPaused && gMag >= 2.8) {
        _emit({
          'type': 'impact_sos',
          'gForce': double.parse(gMag.toStringAsFixed(2)),
        });
      }
    }, onError: (_) {});
  }

  static Future<bool> startDrivingMonitor() async {
    _isDriving = true;
    _isPaused = false;
    _eyesClosedSince = null;
    _headTurnedBackSince = null;
    _lastBlinkAt = DateTime.now();
    _alarmActive = false;
    _distractionActive = false;

    final ok = await _ensureFrontCameraReady();
    unawaited(requestLocationAccess());
    _startAccelerometerStream();
    if (!ok) return false;
    await _startImageStreamIfNeeded();
    return true;
  }

  static Future<void> _startImageStreamIfNeeded() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (ctrl.value.isStreamingImages) return;
    _ensureFaceDetector();
    try {
      await ctrl.startImageStream(_onCameraImage);
    } catch (_) {}
  }

  static void _stopImageStream() {
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isStreamingImages) {
      unawaited(ctrl.stopImageStream().catchError((_) {}));
    }
  }

  static Future<void> _onCameraImage(CameraImage image) async {
    if (_isPaused || _processingFrame) return;
    final now = DateTime.now();
    // Sample at ~11 FPS (90 ms) for crisp 1-second eye-closure detection
    if (now.difference(_lastFrameAt).inMilliseconds < 90) return;
    _lastFrameAt = now;
    _processingFrame = true;

    try {
      final cam = _frontCamera;
      final baseRot = cam != null
          ? (cam.sensorOrientation - _deviceOrientationDeg + 360) % 360
          : 270;
      final inputImage = _toInputImage(image, overrideRotationDeg: baseRot);
      if (inputImage == null) return;
      var faces = await _ensureFaceDetector().processImage(inputImage);

      // If phone is placed at an unusual angle and primary rotation misses face,
      // auto-sweep alternate 90-degree rotations to find the driver's face anywhere!
      if (faces.isEmpty) {
        const sweepAngles = [270, 0, 90, 180];
        final altDeg = sweepAngles[_rotationSweepIdx % sweepAngles.length];
        _rotationSweepIdx++;
        if (altDeg != baseRot) {
          final altImg = _toInputImage(image, overrideRotationDeg: altDeg);
          if (altImg != null) {
            final altFaces = await _ensureFaceDetector().processImage(altImg);
            if (altFaces.isNotEmpty) {
              faces = altFaces;
            }
          }
        }
      }
      _processDetectedFaces(faces, now);
    } catch (_) {
      // Ignore transient frame conversion issues
    } finally {
      _processingFrame = false;
    }
  }

  static InputImage? _toInputImage(CameraImage image, {int? overrideRotationDeg}) {
    final cam = _frontCamera;
    if (cam == null) return null;
    final rotDeg = overrideRotationDeg ?? cam.sensorOrientation;
    final rotation = InputImageRotationValue.fromRawValue(rotDeg);
    if (rotation == null) return null;
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;
    if (image.planes.isEmpty) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  static void _processDetectedFaces(List<Face> faces, DateTime now) {
    final hr = now.hour + (now.minute / 60.0);
    final isNight = hr >= 18.5 || hr < 6.0;
    final lux = isNight ? 14.0 : 120.0;

    if (faces.isEmpty) {
      if (now.difference(_lastTelemetryAt).inMilliseconds >= 350) {
        _lastTelemetryAt = now;
        _emit({
          'type': 'telemetry',
          'faceDetected': false,
          'ear': 0.0,
          'eyeClosedSec': 0.0,
          'noBlinkSec': 0.0,
          'rollDeg': 0.0,
          'gravityRollDeg': _gravityRollDeg,
          'gForce': _liveGForce,
          'hasGravitySensor': true,
          'yawDeg': 0.0,
          'pitchDeg': 0.0,
          'headPose': 'Searching Driver Face',
          'eyeLabel': 'No Face',
          'isNight': isNight,
          'lux': lux,
          'headTurnSec': 0.0,
        });
      }
      return;
    }

    // Deep-Focus Lock: pick the largest (closest driver) face, ignoring back-seat passengers
    faces.sort((a, b) =>
        (b.boundingBox.width * b.boundingBox.height)
            .compareTo(a.boundingBox.width * a.boundingBox.height));
    final driver = faces.first;

    final leftOpen = driver.leftEyeOpenProbability ?? 0.85;
    final rightOpen = driver.rightEyeOpenProbability ?? 0.85;

    // Personalized Inclusive Per-Eye Calibration (handles single-eye / asymmetric / differently-abled drivers!)
    if (_isCalibrating && _calibLeftSamples.length < 18) {
      _calibLeftSamples.add(leftOpen);
      _calibRightSamples.add(rightOpen);
      if (_calibLeftSamples.length >= 12) {
        final avgL =
            _calibLeftSamples.reduce((a, b) => a + b) / _calibLeftSamples.length;
        final avgR =
            _calibRightSamples.reduce((a, b) => a + b) / _calibRightSamples.length;
        _baselineLeftOpen = avgL.clamp(0.15, 0.98);
        _baselineRightOpen = avgR.clamp(0.15, 0.98);
        if (avgL < 0.35 && avgR >= 0.48) {
          _activeEyeMode = 'right_only';
        } else if (avgR < 0.35 && avgL >= 0.48) {
          _activeEyeMode = 'left_only';
        } else {
          _activeEyeMode = 'both';
        }
        saveLocalValue('eye_mode', _activeEyeMode);
        saveLocalValue('eye_base_l', _baselineLeftOpen.toStringAsFixed(2));
        saveLocalValue('eye_base_r', _baselineRightOpen.toStringAsFixed(2));
      }
    }

    // Compute effective eye-openness relative to THIS person's calibrated baseline
    final double effectiveOpen;
    final double personalBaseline;
    if (_activeEyeMode == 'left_only') {
      effectiveOpen = leftOpen;
      personalBaseline = _baselineLeftOpen;
    } else if (_activeEyeMode == 'right_only') {
      effectiveOpen = rightOpen;
      personalBaseline = _baselineRightOpen;
    } else {
      effectiveOpen = math.max(leftOpen, rightOpen);
      personalBaseline = math.max(_baselineLeftOpen, _baselineRightOpen);
    }
    final sleepOpenCutoff = (personalBaseline * 0.48).clamp(0.22, 0.40);
    final awakeResetCutoff = (personalBaseline * 0.65).clamp(0.38, 0.60);
    final earApprox = (effectiveOpen * 0.34).clamp(0.04, 0.38);

    final yaw = driver.headEulerAngleY ?? 0.0;
    final pitch = driver.headEulerAngleX ?? 0.0;
    final rawRoll = driver.headEulerAngleZ ?? 0.0;
    final roll = rawRoll - (_gravityRollDeg * 0.35);

    // 1. Head turned backward (>60 deg) guard: suppress false sleep for <=60s, warn after >60s
    final isTurnedBack = yaw.abs() >= 60.0;
    double headTurnSec = 0.0;
    if (isTurnedBack) {
      _headTurnedBackSince ??= now;
      headTurnSec = now.difference(_headTurnedBackSince!).inMilliseconds / 1000.0;
      _eyesClosedSince = null;
      if (_isDriving && headTurnSec >= 60.0 && !_distractionActive) {
        _distractionActive = true;
        _speakAlarm('Please look forward at the road!');
        _emit({
          'type': 'distraction',
          'reason': 'Head turned back > 1 min — Look forward at the road!',
        });
      }
    } else {
      _headTurnedBackSince = null;
      _distractionActive = false;
    }

    // 2. Eye-closure & 1-second sleep rule personalized to THIS driver's baseline
    final eyesClosed = !isTurnedBack && effectiveOpen < sleepOpenCutoff;
    double eyeClosedSec = 0.0;
    if (eyesClosed) {
      _eyesClosedSince ??= now;
      eyeClosedSec = now.difference(_eyesClosedSince!).inMilliseconds / 1000.0;
      _lastBlinkAt = now;
    } else {
      if (_alarmActive && effectiveOpen > awakeResetCutoff) {
        _alarmActive = false;
        unawaited(_tts.stop());
        _emit({'type': 'awake_recovered'});
      }
      _eyesClosedSince = null;
    }

    // 3. 2-minute continuous open unblinking stare check
    _lastBlinkAt ??= now;
    final noBlinkSec = now.difference(_lastBlinkAt!).inMilliseconds / 1000.0;

    final sleepThreshold = isNight ? 0.85 : 0.95;
    if (_isDriving && !isTurnedBack) {
      if (eyeClosedSec >= sleepThreshold) {
        _speakAlarm('Be Alert! Eyes closed! Wake up now!');
        if (!_alarmActive) {
          _alarmActive = true;
          _emit({
            'type': 'drowsy',
            'eyeClosedSec': double.parse(eyeClosedSec.toStringAsFixed(2)),
            'ear': double.parse(earApprox.toStringAsFixed(3)),
          });
        }
      } else if (noBlinkSec >= 120.0 && !_alarmActive) {
        _alarmActive = true;
        _speakAlarm('Be Alert! Please blink and respond immediately!');
        _emit({
          'type': 'drowsy',
          'reason': 'Continuous unblinking stare (2 min) — medical check',
          'noBlinkSec': noBlinkSec,
        });
      }
    }

    final headPose = isTurnedBack
        ? 'Turned Away'
        : (roll.abs() > 22 ? 'Head Tilted • Eye Focus' : 'Facing Road');
    final eyeLabel = eyesClosed ? 'Eyes Closed' : 'Eyes Open';

    if (now.difference(_lastTelemetryAt).inMilliseconds >= 260) {
      _lastTelemetryAt = now;
      _emit({
        'type': 'telemetry',
        'faceDetected': true,
        'ear': double.parse(earApprox.toStringAsFixed(3)),
        'eyeClosedSec': double.parse(eyeClosedSec.toStringAsFixed(2)),
        'noBlinkSec': double.parse(noBlinkSec.toStringAsFixed(1)),
        'rollDeg': double.parse(roll.toStringAsFixed(1)),
        'gravityRollDeg': double.parse(_gravityRollDeg.toStringAsFixed(1)),
        'gForce': double.parse(_liveGForce.toStringAsFixed(2)),
        'hasGravitySensor': true,
        'yawDeg': double.parse(yaw.toStringAsFixed(1)),
        'pitchDeg': double.parse(pitch.toStringAsFixed(1)),
        'headPose': headPose,
        'eyeLabel': eyeLabel,
        'isNight': isNight,
        'lux': lux,
        'headTurnSec': double.parse(headTurnSec.toStringAsFixed(1)),
        'speedKmh': _vehicleSpeedKmh,
      });
    }
  }

  static void _speakAlarm(String text) {
    if (!_audioEnabled) return;
    final now = DateTime.now();
    if (now.difference(_lastAlarmSpokenAt).inMilliseconds < 1400) return;
    _lastAlarmSpokenAt = now;
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
    unawaited(_tts.speak(text));
  }

  static void setPaused(bool paused) {
    _isPaused = paused;
    if (paused) {
      unawaited(_tts.stop());
    }
  }

  static void stopDrivingMonitor() {
    _isDriving = false;
    _alarmActive = false;
    _distractionActive = false;
    _gpsSub?.cancel();
    _gpsSub = null;
    _accelSub?.cancel();
    _accelSub = null;
    unawaited(_tts.stop());
    if (!_isCalibrating) {
      _stopImageStream();
    }
  }

  static void stopCameraCompletely() {
    stopDrivingMonitor();
    _isCalibrating = false;
    final ctrl = _controller;
    _controller = null;
    _cameraNotifier.value = null;
    if (ctrl != null) {
      unawaited(ctrl.dispose().catchError((_) {}));
    }
    final det = _faceDetector;
    _faceDetector = null;
    if (det != null) {
      unawaited(det.close().catchError((_) {}));
    }
  }

  static void setAudioEnabled(bool enabled) {
    _audioEnabled = enabled;
    if (!enabled) {
      unawaited(_tts.stop());
    }
  }

  static void acknowledgeAwakeFromUi() {
    _alarmActive = false;
    _distractionActive = false;
    _eyesClosedSince = null;
    _headTurnedBackSince = null;
    _lastBlinkAt = DateTime.now();
    unawaited(_tts.stop());
  }

  static void triggerLoudAlarmFromUi(String mode) {
    _speakAlarm(
      mode == 'distraction'
          ? 'Be Alert! Keep your eyes on the road!'
          : 'Be Alert! Drowsiness detected! Wake up now!',
    );
  }

  static void startEmergencyCall({
    required String phone,
    required String contactName,
    bool dialNativeSheet = false,
  }) {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: cleaned);
    unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
  }

  static void cutEmergencyCall() {
    unawaited(_tts.stop());
  }

  static void openExternalUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
    }
  }
}
