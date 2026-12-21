import 'dart:async';
import 'dart:convert';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/vision_bridge.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

enum _MapFlowStage {
  search,
  pinConfirm,
  routeSelect,
  navigating,
  arrived,
}

/// Complete 5-Stage Map & Turn-by-Turn Navigation Screen
class NavigationRouteScreen extends StatefulWidget {
  final DriveSafeState appState;
  final VoidCallback onBack;
  final VoidCallback onOpenSettings;
  final Widget? topSwitcher;

  const NavigationRouteScreen({
    super.key,
    required this.appState,
    required this.onBack,
    required this.onOpenSettings,
    this.topSwitcher,
  });

  @override
  State<NavigationRouteScreen> createState() => _NavigationRouteScreenState();
}

class _NavigationRouteScreenState extends State<NavigationRouteScreen> {
  _MapFlowStage _stage = _MapFlowStage.search;
  int _selectedWayIdx = 0; // 0 = Fastest Route, 1 = Safest Route
  Offset _pinPos = const Offset(0.62, 0.38);
  final TransformationController _mapTransformCtrl = TransformationController();
  final MapController _flutterMapCtrl = MapController();
  bool _isOfflineMapMode = false;
  int _tileErrorCount = 0;
  double _lastFollowedLat = 0.0;
  double _lastFollowedLng = 0.0;

  void _onLiveGpsUpdate() {
    if (!mounted) return;
    final lat = widget.appState.currentLat;
    final lng = widget.appState.currentLng;
    final moved = (lat - _lastFollowedLat).abs() > 0.00015 ||
        (lng - _lastFollowedLng).abs() > 0.00015;
    if (moved && widget.appState.locationPermissionGranted) {
      _lastFollowedLat = lat;
      _lastFollowedLng = lng;
      try {
        _flutterMapCtrl.move(LatLng(lat, lng), 16.0);
      } catch (_) {}
    }
  }

  void _openGoogleMapsOfflineApp() {
    final destEncoded = Uri.encodeComponent(_destName);
    VisionBridge.openExternalUrl(
      'https://www.google.com/maps/dir/?api=1&destination=$destEncoded&travelmode=driving',
    );
  }

  LatLng? _selectedDestCoord;
  List<LatLng> _realRoutePoints = const [];
  bool _isFetchingRoute = false;

  Future<void> _fetchRealRoadRoute(LatLng origin, LatLng dest) async {
    if (!mounted) return;
    setState(() => _isFetchingRoute = true);
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${origin.longitude},${origin.latitude};${dest.longitude},${dest.latitude}'
        '?overview=full&geometries=geojson&steps=true',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>? ?? const [];
        if (routes.isNotEmpty) {
          final r0 = routes.first as Map<String, dynamic>;
          final distKm = ((r0['distance'] as num?)?.toDouble() ?? 5000) / 1000.0;
          final durMin =
              (((r0['duration'] as num?)?.toDouble() ?? 600) / 60.0).round().clamp(1, 999);
          final coords =
              ((r0['geometry'] as Map<String, dynamic>?)?['coordinates'] as List<dynamic>?) ??
                  const [];
          final pts = coords
              .whereType<List<dynamic>>()
              .where((c) => c.length >= 2)
              .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();

          String nextTurn = 'Follow highlighted route';
          String nextDist = 'in 300 m';
          final legs = r0['legs'] as List<dynamic>? ?? const [];
          if (legs.isNotEmpty) {
            final steps = (legs.first as Map<String, dynamic>)['steps'] as List<dynamic>? ?? const [];
            if (steps.length > 1) {
              final st = steps[1] as Map<String, dynamic>;
              final maneuver = st['maneuver'] as Map<String, dynamic>?;
              final mType = (maneuver?['type'] as String? ?? 'continue');
              final mod = (maneuver?['modifier'] as String? ?? '').trim();
              final roadName = (st['name'] as String? ?? '').trim();
              final stepM = ((st['distance'] as num?)?.toDouble() ?? 300).round();
              nextTurn = '${mType[0].toUpperCase()}${mType.substring(1)}'
                  '${mod.isNotEmpty ? ' $mod' : ''}'
                  '${roadName.isNotEmpty ? ' onto $roadName' : ''}';
              nextDist = stepM >= 1000
                  ? 'in ${(stepM / 1000.0).toStringAsFixed(1)} km'
                  : 'in $stepM m';
            }
          }

          setState(() {
            _realRoutePoints = pts;
            _baseKm = distKm.toStringAsFixed(1);
            _baseMin = durMin;
            _turnInstruction = nextTurn;
            _turnDistance = nextDist;
            _isOfflineMapMode = false;
          });
          _syncNavSession();
          try {
            _flutterMapCtrl.move(
              LatLng(
                (origin.latitude + dest.latitude) / 2,
                (origin.longitude + dest.longitude) / 2,
              ),
              distKm > 30 ? 10.5 : (distKm > 10 ? 12.2 : 13.8),
            );
          } catch (_) {}
        }
      }
    } catch (_) {
      // Offline / No signal -> keep offline GPS banner active
      if (mounted) {
        setState(() => _isOfflineMapMode = true);
      }
    } finally {
      if (mounted) setState(() => _isFetchingRoute = false);
    }
  }

  Future<List<({String name, double lat, double lng})>> _searchPlacesOnline(
    String query,
  ) async {
    final q = query.trim();
    if (q.length < 3) return const [];
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&limit=5&countrycodes=in&q=${Uri.encodeComponent(q)}',
      );
      final res = await http.get(
        url,
        headers: const {'User-Agent': 'DriveGuardApp/1.0 (driveguard.vimsenterprise.com)'},
      ).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        return list.whereType<Map<String, dynamic>>().map((item) {
          final disp = (item['display_name'] as String? ?? q).split(',').take(2).join(', ');
          return (
            name: disp.trim(),
            lat: double.tryParse(item['lat']?.toString() ?? '') ?? 13.0827,
            lng: double.tryParse(item['lon']?.toString() ?? '') ?? 80.2707,
          );
        }).toList();
      }
    } catch (_) {}
    return const [];
  }

  LatLng _destinationLatLng(LatLng origin) {
    if (_selectedDestCoord != null) return _selectedDestCoord!;
    final lower = _destName.toLowerCase();
    if (lower.contains('airport') || lower.contains('maa')) {
      return const LatLng(12.9941, 80.1709);
    }
    if (lower.contains('anna nagar')) {
      return const LatLng(13.0850, 80.2101);
    }
    if (lower.contains('omr')) {
      return const LatLng(12.9010, 80.2279);
    }
    if (lower.contains('rest') || lower.contains('coffee')) {
      return LatLng(origin.latitude + 0.018, origin.longitude + 0.014);
    }
    return LatLng(origin.latitude + 0.025, origin.longitude + 0.020);
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onLiveGpsUpdate);
    _mapTransformCtrl.dispose();
    super.dispose();
  }

  void _handleDoubleTapZoom(Size mapSize) {
    final currentScale = _mapTransformCtrl.value.getMaxScaleOnAxis();
    if (currentScale > 1.35) {
      _mapTransformCtrl.value = Matrix4.identity();
    } else {
      const targetScale = 2.1;
      final dx = -(mapSize.width * (targetScale - 1) / 2);
      final dy = -(mapSize.height * (targetScale - 1) / 2);
      _mapTransformCtrl.value = Matrix4.identity()
        ..translateByDouble(dx, dy, 0.0, 1.0)
        ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
    }
  }

  String _destName = 'OMR Tech Corridor';
  String _baseKm = '5.8';
  int _baseMin = 12;
  String _turnInstruction = 'Turn Right';
  String _turnDistance = 'in 500 m';

  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_onLiveGpsUpdate);
    VisionBridge.requestLocationAccess();
    if (widget.appState.isMiniMapVisible) {
      _destName = widget.appState.activeNavDestination;
      _turnInstruction = widget.appState.activeNavTurn;
      _turnDistance = widget.appState.activeNavDistance;
      _stage = _MapFlowStage.navigating;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncNavSession();
    });
  }

  void _syncNavSession() {
    widget.appState.startNavigationSession(
      destination: _destName,
      turn: _turnInstruction,
      distance: _turnDistance,
      eta: '$_baseMin min',
    );
  }

  static const _presets = [
    (name: 'OMR Tech Corridor', km: '5.8', min: 12, turn: 'Turn Right', dist: 'in 500 m'),
    (name: 'Chennai Airport (MAA)', km: '14.2', min: 24, turn: 'Merge onto GST Rd', dist: 'in 1.2 km'),
    (name: 'Anna Nagar West', km: '9.6', min: 19, turn: 'Keep Left at Flyover', dist: 'in 600 m'),
    (name: 'Highway Rest & Coffee Plaza', km: '1.4', min: 4, turn: 'Keep Left onto Highway', dist: 'in 350 m'),
    (name: 'Apollo Hospital', km: '4.1', min: 9, turn: 'Turn Left at Signal', dist: 'in 400 m'),
  ];

  void _selectDestination({
    required String name,
    LatLng? destCoord,
    String km = '8.4',
    int min = 16,
    String turn = 'Continue Straight',
    String dist = 'in 750 m',
  }) {
    final origin = LatLng(widget.appState.currentLat, widget.appState.currentLng);
    setState(() {
      _destName = name;
      _selectedDestCoord = destCoord;
      _realRoutePoints = const [];
      _baseKm = km;
      _baseMin = min;
      _turnInstruction = turn;
      _turnDistance = dist;
      _pinPos = const Offset(0.64, 0.36);
      _selectedWayIdx = 0;
      _stage = _MapFlowStage.routeSelect;
    });
    _syncNavSession();
    final targetCoord = destCoord ?? _destinationLatLng(origin);
    unawaited(_fetchRealRoadRoute(origin, targetCoord));
  }

  void _openDestinationSheet() {
    final destCtrl = TextEditingController(
      text: _stage == _MapFlowStage.search ? '' : _destName,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Where are you going?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyDark,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.skySurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderBlueGrey),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.my_location_rounded, size: 18, color: AppColors.primaryBlue),
                    SizedBox(width: 10),
                    Text(
                      'From: Current GPS Location',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navyMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: destCtrl,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (val) async {
                  final text = val.trim();
                  if (text.isEmpty) return;
                  final hits = await _searchPlacesOnline(text);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (hits.isNotEmpty) {
                    _selectDestination(
                      name: hits.first.name,
                      destCoord: LatLng(hits.first.lat, hits.first.lng),
                    );
                  } else {
                    _selectDestination(name: text);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Search any city, street or landmark...',
                  prefixIcon: const Icon(Icons.place_rounded, color: AppColors.dangerRed),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search_rounded, color: AppColors.primaryBlue),
                    onPressed: () async {
                      final text = destCtrl.text.trim();
                      if (text.isEmpty) return;
                      final hits = await _searchPlacesOnline(text);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (hits.isNotEmpty) {
                        _selectDestination(
                          name: hits.first.name,
                          destCoord: LatLng(hits.first.lat, hits.first.lng),
                        );
                      } else {
                        _selectDestination(name: text);
                      }
                    },
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.borderBlueGrey),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Suggested Places',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((p) {
                  return ActionChip(
                    avatar: const Icon(Icons.near_me_rounded, size: 15, color: AppColors.primaryBlue),
                    label: Text(p.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _selectDestination(
                        name: p.name,
                        km: p.km,
                        min: p.min,
                        turn: p.turn,
                        dist: p.dist,
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              PrimaryGradientButton(
                label: 'Show on Map',
                icon: Icons.pin_drop_rounded,
                onPressed: () {
                  final text = destCtrl.text.trim();
                  Navigator.pop(ctx);
                  _selectDestination(name: text.isEmpty ? 'OMR Tech Corridor' : text);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _updatePinFromTap(Offset localPos, Size mapSize) {
    if (_stage != _MapFlowStage.pinConfirm) return;
    setState(() {
      _pinPos = Offset(
        (localPos.dx / mapSize.width).clamp(0.15, 0.85),
        (localPos.dy / mapSize.height).clamp(0.22, 0.62),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final way1Km = _baseKm;
    final way1Min = '$_baseMin min';
    final way2Km = (double.tryParse(_baseKm) != null
            ? (double.parse(_baseKm) + 0.7).toStringAsFixed(1)
            : '6.5');
    final way2Min = '${_baseMin + 3} min';

    final activeKm = _selectedWayIdx == 0 ? way1Km : way2Km;
    final activeMin = _selectedWayIdx == 0 ? way1Min : way2Min;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) {
              final mapSize = Size(constraints.maxWidth, constraints.maxHeight);
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Real Google Maps Road Tiles + Live GPS + Automatic Offline Fallback
                  Builder(
                    builder: (_) {
                      final userLatLng = LatLng(
                        widget.appState.currentLat,
                        widget.appState.currentLng,
                      );
                      final destLatLng = _destinationLatLng(userLatLng);
                      final showRoute = _stage == _MapFlowStage.routeSelect ||
                          _stage == _MapFlowStage.navigating ||
                          _stage == _MapFlowStage.arrived;
                      return FlutterMap(
                        mapController: _flutterMapCtrl,
                        options: MapOptions(
                          initialCenter: userLatLng,
                          initialZoom: 15.0,
                          minZoom: 4.0,
                          maxZoom: 19.0,
                          onTap: (_, _) {},
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                            subdomains: const ['mt0', 'mt1', 'mt2', 'mt3'],
                            userAgentPackageName: 'com.vimsenterprise.driveguard',
                            errorTileCallback: (tile, error, stackTrace) {
                              _tileErrorCount++;
                              if (_tileErrorCount >= 3 && !_isOfflineMapMode && mounted) {
                                setState(() => _isOfflineMapMode = true);
                              }
                            },
                          ),
                          if (showRoute)
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: _realRoutePoints.length >= 2
                                      ? _realRoutePoints
                                      : [userLatLng, destLatLng],
                                  color: _selectedWayIdx == 0
                                      ? AppColors.primaryBlue
                                      : AppColors.safeGreen,
                                  strokeWidth: 6.0,
                                ),
                              ],
                            ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: userLatLng,
                                width: 34,
                                height: 34,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlue,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryBlue
                                            .withValues(alpha: 0.45),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.navigation_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                              if (_stage != _MapFlowStage.search)
                                Marker(
                                  point: destLatLng,
                                  width: 38,
                                  height: 38,
                                  child: const Icon(
                                    Icons.location_pin,
                                    color: AppColors.dangerRed,
                                    size: 38,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  if (_isOfflineMapMode)
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 112,
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: AppColors.softCardShadow,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                color: AppColors.warningAmber,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'No Signal • Offline GPS Active. Open Google Maps Offline for saved maps.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                style: TextButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                                onPressed: _openGoogleMapsOfflineApp,
                                child: const Text(
                                  'Offline Maps',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                        child: Column(
                          children: [
                            // Top Bar: Back + Title + (Audio / Settings)
                            Row(
                              children: [
                                InkWell(
                                  onTap: () {
                                    _syncNavSession();
                                    widget.appState.minimizeNavigationMap();
                                    widget.onBack();
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.94),
                                      shape: BoxShape.circle,
                                      boxShadow: AppColors.softCardShadow,
                                    ),
                                    child: const Icon(Icons.arrow_back_rounded, size: 20),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _stage == _MapFlowStage.pinConfirm
                                        ? 'Confirm Destination Pin'
                                        : _stage == _MapFlowStage.routeSelect
                                            ? 'Choose Route'
                                            : 'Navigation',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navyDark,
                                    ),
                                  ),
                                ),
                                if (_stage == _MapFlowStage.navigating) ...[
                                  InkWell(
                                    onTap: () => widget.appState
                                        .setVoiceGuidance(!widget.appState.voiceGuidanceEnabled),
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.94),
                                        shape: BoxShape.circle,
                                        boxShadow: AppColors.softCardShadow,
                                      ),
                                      child: Icon(
                                        widget.appState.voiceGuidanceEnabled
                                            ? Icons.volume_up_rounded
                                            : Icons.volume_off_rounded,
                                        color: AppColors.primaryBlue,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                InkWell(
                                  onTap: widget.onOpenSettings,
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.94),
                                      shape: BoxShape.circle,
                                      boxShadow: AppColors.softCardShadow,
                                    ),
                                    child: const Icon(Icons.settings_rounded, size: 20),
                                  ),
                                ),
                              ],
                            ),
                            if (widget.topSwitcher != null) ...[
                              const SizedBox(height: 12),
                              widget.topSwitcher!,
                            ],
                            const SizedBox(height: 12),

                            // Stage 1: "Where to?" Search Bar (hidden once destination selected)
                            if (_stage == _MapFlowStage.search)
                              InkWell(
                                onTap: _openDestinationSheet,
                                borderRadius: BorderRadius.circular(18),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.96),
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: AppColors.softCardShadow,
                                    border: Border.all(color: AppColors.borderBlueGrey),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.search_rounded, size: 21, color: AppColors.primaryBlue),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Where to? • Search destination',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.navyMuted,
                                          ),
                                        ),
                                      ),
                                      Icon(Icons.mic_none_rounded, size: 20, color: AppColors.navyMuted),
                                    ],
                                  ),
                                ),
                              ),

                            // Stage 4: Dark Navy Turn-by-Turn Banner during active navigation
                            if (_stage == _MapFlowStage.navigating)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF172B4D), Color(0xFF2B4368)],
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.navyDark.withValues(alpha: 0.25),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        _selectedWayIdx == 0
                                            ? Icons.turn_right_rounded
                                            : Icons.turn_slight_left_rounded,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _turnInstruction,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 18.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$_turnDistance • Towards $_destName',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFFCBD5E1),
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            const Spacer(),

                            // Blue Navigation Arrow Puck (shown during Navigating)
                            if (_stage == _MapFlowStage.navigating) ...[
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: AppColors.primaryButtonGradient,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 3.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primaryBlue.withValues(alpha: 0.4),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.navigation_rounded,
                                  color: Colors.white,
                                  size: 27,
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Stage-specific Bottom Sheet Card
                            if (_stage == _MapFlowStage.search)
                              GlassCard(
                                padding: const EdgeInsets.all(16),
                                borderRadius: 24,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Quick Destinations',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navyDark,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: _presets.take(4).map((p) {
                                        return ActionChip(
                                          avatar: const Icon(
                                            Icons.place_rounded,
                                            size: 16,
                                            color: AppColors.primaryBlue,
                                          ),
                                          label: Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          onPressed: () => _selectDestination(
                                            name: p.name,
                                            km: p.km,
                                            min: p.min,
                                            turn: p.turn,
                                            dist: p.dist,
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),

                            if (_stage == _MapFlowStage.pinConfirm)
                              GlassCard(
                                padding: const EdgeInsets.all(18),
                                borderRadius: 24,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(9),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFEE2E2),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.place_rounded,
                                            color: AppColors.dangerRed,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _destName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.navyDark,
                                                ),
                                              ),
                                              const Text(
                                                'Tap or drag on the map to adjust pin',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Expanded(
                                          flex: 2,
                                          child: SizedBox(
                                            height: 48,
                                            child: OutlinedButton(
                                              onPressed: _openDestinationSheet,
                                              style: OutlinedButton.styleFrom(
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(24),
                                                ),
                                                side: const BorderSide(color: AppColors.borderBlueGrey),
                                              ),
                                              child: const Text(
                                                'Change',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.navyDark,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          flex: 3,
                                          child: PrimaryGradientButton(
                                            label: 'Confirm Pin (OK)',
                                            height: 48,
                                            onPressed: () => setState(
                                              () => _stage = _MapFlowStage.routeSelect,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                            if (_stage == _MapFlowStage.routeSelect)
                              GlassCard(
                                padding: const EdgeInsets.all(16),
                                borderRadius: 24,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Select Route to $_destName',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navyDark,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _RouteWayOptionCard(
                                            title: 'Way 1 • Fastest',
                                            eta: way1Min,
                                            detail: '$way1Km km • Main Rd',
                                            accentColor: AppColors.primaryBlue,
                                            isSelected: _selectedWayIdx == 0,
                                            onTap: () => setState(() => _selectedWayIdx = 0),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _RouteWayOptionCard(
                                            title: 'Way 2 • Safest',
                                            eta: way2Min,
                                            detail: '$way2Km km • Low Traffic',
                                            accentColor: AppColors.safeGreen,
                                            isSelected: _selectedWayIdx == 1,
                                            onTap: () => setState(() => _selectedWayIdx = 1),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    PrimaryGradientButton(
                                      label: 'Start Navigation',
                                      icon: Icons.navigation_rounded,
                                      height: 48,
                                      onPressed: () => setState(
                                        () => _stage = _MapFlowStage.navigating,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            if (_stage == _MapFlowStage.navigating)
                              GlassCard(
                                padding: const EdgeInsets.all(16),
                                borderRadius: 24,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Row 1: Remaining Time/Distance + ETA Time
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              activeMin,
                                              style: const TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.navyDark,
                                              ),
                                            ),
                                            Text(
                                              '$activeKm km • Live GPS',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '10:42 AM',
                                              style: TextStyle(
                                                fontSize: 19,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.navyDark,
                                              ),
                                            ),
                                            Text(
                                              'ETA',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(height: 1, color: AppColors.borderBlueGrey),
                                    const SizedBox(height: 12),
                                    // Row 2: 3 Balanced Action Buttons (Zero Overflow)
                                    Row(
                                      children: [
                                        Expanded(
                                          child: SizedBox(
                                            height: 42,
                                            child: OutlinedButton.icon(
                                              onPressed: () {
                                                setState(() {
                                                  _destName = 'Highway Rest & Coffee Plaza';
                                                  _turnInstruction = 'Stop Added Ahead';
                                                  _turnDistance = 'in 400 m';
                                                });
                                              },
                                              icon: const Icon(Icons.add_rounded, size: 16),
                                              label: const Text(
                                                'Add Stop',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                                foregroundColor: AppColors.navyDark,
                                                side: const BorderSide(color: AppColors.borderBlueGrey),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(21),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: SizedBox(
                                            height: 42,
                                            child: OutlinedButton.icon(
                                              onPressed: () => setState(
                                                () => _stage = _MapFlowStage.routeSelect,
                                              ),
                                              icon: const Icon(Icons.alt_route_rounded, size: 16),
                                              label: const Text(
                                                'Routes',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                                foregroundColor: AppColors.navyDark,
                                                side: const BorderSide(color: AppColors.borderBlueGrey),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(21),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: SizedBox(
                                            height: 42,
                                            child: ElevatedButton(
                                              onPressed: () => setState(
                                                () => _stage = _MapFlowStage.arrived,
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                                backgroundColor: AppColors.dangerRed,
                                                foregroundColor: Colors.white,
                                                elevation: 0,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(21),
                                                ),
                                              ),
                                              child: const Text(
                                                'End Trip',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                            if (_stage == _MapFlowStage.arrived)
                              GlassCard(
                                padding: const EdgeInsets.all(20),
                                borderRadius: 24,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.safeGreen,
                                      size: 46,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Arrived at $_destName!',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navyDark,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$activeKm km covered in $activeMin • Safety Score 96%',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    PrimaryGradientButton(
                                      label: 'Done',
                                      height: 48,
                                      onPressed: () => setState(() => _stage = _MapFlowStage.search),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    // Always-Visible 3-Color Floating Side Speed Pill + Recenter GPS Button
                    Positioned(
                      right: 14,
                      top: constraints.maxHeight * 0.39,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _MapSideSpeedPill(
                            speedKmh: widget.appState.currentSpeedKmh,
                            speedLimit: widget.appState.speedLimitKmh,
                            onTapCycleDemo: () {
                              final cur = widget.appState.currentSpeedKmh;
                              final next = cur <= 60 ? 74 : (cur <= 80 ? 96 : 52);
                              widget.appState.setSimulatedSpeed(next);
                            },
                          ),
                          const SizedBox(height: 10),
                          Tooltip(
                            message: 'Recenter Live GPS',
                            child: InkWell(
                              onTap: () {
                                _flutterMapCtrl.move(
                                  LatLng(
                                    widget.appState.currentLat,
                                    widget.appState.currentLng,
                                  ),
                                  15.5,
                                );
                                setState(() {
                                  _isOfflineMapMode = false;
                                  _tileErrorCount = 0;
                                });
                              },
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  shape: BoxShape.circle,
                                  boxShadow: AppColors.softCardShadow,
                                ),
                                child: const Icon(
                                  Icons.my_location_rounded,
                                  color: AppColors.primaryBlue,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Tooltip(
                            message: 'Open Google Maps (Offline Ready)',
                            child: InkWell(
                              onTap: _openGoogleMapsOfflineApp,
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  shape: BoxShape.circle,
                                  boxShadow: AppColors.softCardShadow,
                                ),
                                child: const Icon(
                                  Icons.offline_pin_rounded,
                                  color: AppColors.safeGreen,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
            },
          ),
        );
      },
    );
  }
}

class _MapSideSpeedPill extends StatelessWidget {
  final int speedKmh;
  final int speedLimit;
  final VoidCallback onTapCycleDemo;

  const _MapSideSpeedPill({
    required this.speedKmh,
    required this.speedLimit,
    required this.onTapCycleDemo,
  });

  @override
  Widget build(BuildContext context) {
    // 3 Speed Stages -> 3 Colors: Green (<=60), Amber (61..limit), Red (>limit)
    final Color stageColor;
    final String stageLabel;
    if (speedKmh > speedLimit) {
      stageColor = AppColors.dangerRed;
      stageLabel = 'OVER';
    } else if (speedKmh > 60) {
      stageColor = AppColors.warningAmber;
      stageLabel = 'FAST';
    } else {
      stageColor = AppColors.safeGreen;
      stageLabel = 'SAFE';
    }

    return Tooltip(
      message: 'Live Speed (Tap to preview 3 color stages)',
      child: GestureDetector(
        onTap: onTapCycleDemo,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 62,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: stageColor,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: stageColor.withValues(alpha: 0.42),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$speedKmh',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  height: 1.0,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'km/h',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  stageLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteWayOptionCard extends StatelessWidget {
  final String title;
  final String eta;
  final String detail;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _RouteWayOptionCard({
    required this.title,
    required this.eta,
    required this.detail,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? accentColor.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? accentColor : AppColors.borderBlueGrey,
            width: isSelected ? 1.8 : 1.1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              eta,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.navyDark,
              ),
            ),
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationMapPainter extends CustomPainter {
  final bool showTwoWays;
  final int selectedWayIdx;
  final bool showRoute;
  final Offset pinNormalized;
  final bool showPin;

  _NavigationMapPainter({
    this.showTwoWays = false,
    this.selectedWayIdx = 0,
    this.showRoute = true,
    this.pinNormalized = const Offset(0.64, 0.36),
    this.showPin = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft pastel map base
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9EEFF), Color(0xFFECF4FA), Color(0xFFE2E8F0)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Green park zones
    final parkPaint = Paint()..color = const Color(0xFFC5EAC8);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.1, h * 0.43), width: w * 0.55, height: 120),
      parkPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.92, h * 0.46), width: w * 0.5, height: 110),
      parkPaint,
    );

    // 3D City blocks
    final blockPaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    for (final rect in [
      Rect.fromLTWH(w * 0.05, h * 0.56, w * 0.22, 65),
      Rect.fromLTWH(w * 0.04, h * 0.68, w * 0.20, 75),
      Rect.fromLTWH(w * 0.73, h * 0.58, w * 0.22, 68),
      Rect.fromLTWH(w * 0.75, h * 0.70, w * 0.20, 80),
    ]) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), blockPaint);
    }

    // Perspective Highway Road
    final roadPath = Path()
      ..moveTo(w * 0.44, h * 0.30)
      ..lineTo(w * 0.58, h * 0.30)
      ..lineTo(w * 0.78, h)
      ..lineTo(w * 0.22, h)
      ..close();
    canvas.drawPath(roadPath, Paint()..color = const Color(0xFFCBD5E1));

    // Side cross-road
    final turnRoad = Path()
      ..moveTo(w * 0.50, h * 0.45)
      ..quadraticBezierTo(w * 0.68, h * 0.44, w, h * 0.40)
      ..lineTo(w, h * 0.48)
      ..quadraticBezierTo(w * 0.68, h * 0.50, w * 0.52, h * 0.53)
      ..close();
    canvas.drawPath(turnRoad, Paint()..color = const Color(0xFFCBD5E1));

    final pinPt = Offset(w * pinNormalized.dx, h * pinNormalized.dy);

    if (showRoute) {
      // Way 1 (Fastest - Blue)
      final way1Path = Path()
        ..moveTo(w * 0.50, h * 0.78)
        ..lineTo(w * 0.50, h * 0.50)
        ..quadraticBezierTo(w * 0.51, h * 0.43, pinPt.dx, pinPt.dy);

      // Way 2 (Safest - Green Bypass)
      final way2Path = Path()
        ..moveTo(w * 0.50, h * 0.78)
        ..quadraticBezierTo(w * 0.26, h * 0.60, w * 0.34, h * 0.42)
        ..quadraticBezierTo(w * 0.42, h * 0.32, pinPt.dx, pinPt.dy);

      if (showTwoWays || selectedWayIdx == 1) {
        final isActive = selectedWayIdx == 1;
        canvas.drawPath(
          way2Path,
          Paint()
            ..color = (isActive ? AppColors.safeGreen : const Color(0xFF94A3B8))
                .withValues(alpha: isActive ? 0.92 : 0.65)
            ..strokeWidth = isActive ? 8 : 5
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
      }

      if (showTwoWays || selectedWayIdx == 0) {
        final isActive = selectedWayIdx == 0;
        if (isActive) {
          canvas.drawPath(
            way1Path,
            Paint()
              ..color = AppColors.primaryBlue.withValues(alpha: 0.25)
              ..strokeWidth = 16
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.drawPath(
          way1Path,
          Paint()
            ..color = isActive ? const Color(0xFF1D84F5) : const Color(0xFF94A3B8)
            ..strokeWidth = isActive ? 8 : 5
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Destination Red Drop Pin
    if (showPin) {
      canvas.drawCircle(
        pinPt.translate(0, 14),
        10,
        Paint()..color = Colors.black.withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        pinPt,
        14,
        Paint()..color = AppColors.dangerRed,
      );
      canvas.drawCircle(
        pinPt,
        6,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NavigationMapPainter oldDelegate) =>
      oldDelegate.showTwoWays != showTwoWays ||
      oldDelegate.selectedWayIdx != selectedWayIdx ||
      oldDelegate.showRoute != showRoute ||
      oldDelegate.pinNormalized != pinNormalized ||
      oldDelegate.showPin != showPin;
}

/// Safety Center Screen / Tab (Exact match to Image 1 Screen #9!)
class SafetyCenterTabScreen extends StatelessWidget {
  final DriveSafeState appState;
  final VoidCallback onManageContacts;
  final VoidCallback onTriggerSos;
  final VoidCallback onTriggerDrowsinessDemo;
  final VoidCallback onTriggerDistractionDemo;
  final VoidCallback onOpenSettings;

  const SafetyCenterTabScreen({
    super.key,
    required this.appState,
    required this.onManageContacts,
    required this.onTriggerSos,
    required this.onTriggerDrowsinessDemo,
    required this.onTriggerDistractionDemo,
    required this.onOpenSettings,
  });

  static const _nearbyPlaces = [
    NearbyPlace(
      name: 'Apollo Emergency Trauma Care',
      category: '24x7 Hospital • OMR Road',
      distance: '1.8 km away',
      phone: '1066',
      icon: Icons.local_hospital_rounded,
      color: AppColors.dangerRed,
    ),
    NearbyPlace(
      name: 'Thoraipakkam Highway Patrol',
      category: 'Police Station',
      distance: '2.3 km away',
      phone: '100',
      icon: Icons.local_police_rounded,
      color: AppColors.primaryBlue,
    ),
    NearbyPlace(
      name: 'EV Fast-Charge & Driver Rest Lounge',
      category: 'Safe Rest Stop & Cafe',
      distance: '1.4 km away',
      phone: '+91 44 2811 4000',
      icon: Icons.ev_station_rounded,
      color: AppColors.safeGreen,
    ),
  ];

  void _showNearbyAssistanceSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nearby Emergency Assistance (Mock GPS)',
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 14),
              ..._nearbyPlaces.map(
                (place) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: place.color.withValues(alpha: 0.12),
                          child: Icon(place.icon, color: place.color),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                place.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${place.category} • ${place.distance}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Simulated Call dialing ${place.name} (${place.phone})...',
                                ),
                              ),
                            );
                          },
                          child: const Text('Call'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header matching Image 1 Screen #9: Safety Center [Gear]
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Safety Center',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              IconButton(
                onPressed: onOpenSettings,
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppColors.softCardShadow,
                  ),
                  child: const Icon(Icons.settings_rounded, size: 20, color: AppColors.navyDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Card 1: Automatic Accident Detection (Image 1 Screen #9)
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.car_crash_rounded,
                    color: AppColors.dangerRed,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Automatic Accident Detection',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Monitors impact and sends instant alerts',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: appState.autoAccidentDetection,
                  activeTrackColor: AppColors.safeGreen,
                  onChanged: appState.setAutoAccidentDetection,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 2: Emergency Contacts (Image 1 Screen #9)
          GlassCard(
            onTap: onManageContacts,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: AppColors.primaryBlue,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Emergency Contacts',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${appState.contacts.length} contacts added',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.navyMuted, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 3: Nearby Assistance (Image 1 Screen #9)
          GlassCard(
            onTap: () => _showNearbyAssistanceSheet(context),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.dangerRed,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nearby Assistance',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Hospitals, Police Stations & Rest Stops',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.navyMuted, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Card 4: SOS Settings (Image 1 Screen #9)
          GlassCard(
            onTap: onOpenSettings,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    color: AppColors.primaryBlueDark,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SOS Settings',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Configure SOS options (${appState.sosCountdownDuration}s countdown)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.navyMuted, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Safety Alert Simulations Panel
          const Text(
            'Test Safety Alert Screens (Simulated Demo)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.navyDark,
            ),
          ),
          const SizedBox(height: 10),
          PrimaryGradientButton(
            label: 'Trigger Emergency SOS (10s Countdown)',
            icon: Icons.sos_rounded,
            gradient: const LinearGradient(
              colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
            ),
            onPressed: onTriggerSos,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTriggerDrowsinessDemo,
                  icon: const Icon(Icons.bedtime_rounded, size: 17),
                  label: const Text('Drowsiness Alert'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFB45309),
                    side: const BorderSide(color: Color(0xFFFCD34D)),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    textStyle: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTriggerDistractionDemo,
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 17),
                  label: const Text('Distraction Alert'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.distractionOrange,
                    side: const BorderSide(color: Color(0xFFFDBA74)),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    textStyle: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
