import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';
import 'navigation_launcher.dart';
import 'nearby_places_api.dart';
import 'carto_config.dart';
import 'reminder_notifications.dart';
import 'walk_tracker_service.dart';

/// ---------------------------------------------------------------
/// Activity page with live OpenStreetMap places and GPS tracking.
class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage>
    with SingleTickerProviderStateMixin {
  int _viewTab = 0; // 0: Nearby places, 1: Walk tracker, 2: Upcoming

  // Live walk tracking state (calibrated GPS + EMA smoothing)
  bool _isWalking = false;
  int _secondsWalked = 0;
  int _accumulatedSeconds = 0;
  DateTime? _walkSegmentStart;
  DateTime? _walkStartedAt;
  Timer? _walkTimer;
  double _distanceWalkedKm = 0.0;
  double? _lastGpsAccuracyMeters;
  double _currentSpeedKmh = 0.0;
  Position? _lastAcceptedPosition;
  LatLng? _smoothedAnchor;
  final List<LatLng> _routePoints = [];
  StreamSubscription<Position>? _positionSubscription;
  final WalkTrackerService _walkTracker = WalkTrackerService.instance;

  @override
  void initState() {
    super.initState();
    _walkTracker.addListener(_onNativeWalkStateChanged);
    if (_walkTracker.isSupported) {
      _walkTracker.init();
    }
  }

  void _onNativeWalkStateChanged() {
    if (!mounted || !_walkTracker.isSupported) return;
    setState(() {
      _isWalking = _walkTracker.isWalking;
      _secondsWalked = _walkTracker.secondsWalked;
      _accumulatedSeconds = _walkTracker.secondsWalked;
      _distanceWalkedKm = _walkTracker.distanceKm;
      _currentSpeedKmh = _walkTracker.currentSpeedKmh;
      _lastGpsAccuracyMeters = _walkTracker.accuracyMeters;
      _routePoints
        ..clear()
        ..addAll(_walkTracker.routePoints);
    });
  }

  @override
  void dispose() {
    _walkTracker.removeListener(_onNativeWalkStateChanged);
    _walkTimer?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }

  LocationSettings _walkLocationSettings() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 4,
        intervalDuration: const Duration(seconds: 2),
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 4,
    );
  }

  void _handleWalkPosition(Position position) {
    if (!mounted) return;
    setState(() {
      _lastGpsAccuracyMeters = position.accuracy;
    });

    // Reject noisy GPS readings (> 25m radius) to prevent indoor/urban drift.
    if (position.accuracy > 25.0) return;

    final rawPoint = LatLng(position.latitude, position.longitude);

    if (_lastAcceptedPosition == null || _smoothedAnchor == null) {
      _lastAcceptedPosition = position;
      _smoothedAnchor = rawPoint;
      _routePoints.add(rawPoint);
      setState(() {});
      return;
    }

    final prevPos = _lastAcceptedPosition!;
    final prevAnchor = _smoothedAnchor!;
    final dtSec =
        position.timestamp.difference(prevPos.timestamp).inMilliseconds / 1000.0;
    if (dtSec <= 0.3) return;

    final rawMeters = Geolocator.distanceBetween(
      prevAnchor.latitude,
      prevAnchor.longitude,
      rawPoint.latitude,
      rawPoint.longitude,
    );

    // Require displacement larger than expected GPS jitter (~55% of accuracy, min 5m).
    final minStepMeters = math.max(5.0, position.accuracy * 0.55);
    if (rawMeters < minStepMeters) {
      if (mounted) {
        setState(() {
          _currentSpeedKmh = 0.0;
        });
      }
      return;
    }

    // Reject impossible GPS teleport jumps (> 6.5 m/s ≈ 23.4 km/h for walking/jogging).
    final impliedMps = rawMeters / dtSec;
    if (impliedMps > 6.5 || rawMeters > 120) return;

    // If Doppler speed clearly indicates standing still, ignore small GPS wobble.
    if (position.speed >= 0 && position.speed < 0.28 && rawMeters < 12.0) {
      return;
    }

    // Accuracy-weighted exponential smoothing prevents zig-zag distance inflation.
    final alpha = (1.0 - (position.accuracy / 40.0)).clamp(0.45, 0.85);
    final smoothedLat =
        prevAnchor.latitude + alpha * (rawPoint.latitude - prevAnchor.latitude);
    final smoothedLon = prevAnchor.longitude +
        alpha * (rawPoint.longitude - prevAnchor.longitude);
    final smoothedPoint = LatLng(smoothedLat, smoothedLon);

    final segmentMeters = Geolocator.distanceBetween(
      prevAnchor.latitude,
      prevAnchor.longitude,
      smoothedPoint.latitude,
      smoothedPoint.longitude,
    );
    if (segmentMeters < 3.5) return;

    final segmentMps = segmentMeters / dtSec;
    final liveMps = (position.speed > 0.3 && position.speed < 6.5)
        ? (position.speed * 0.6 + segmentMps * 0.4)
        : segmentMps;

    _lastAcceptedPosition = position;
    _smoothedAnchor = smoothedPoint;
    _distanceWalkedKm += segmentMeters / 1000.0;
    _routePoints.add(smoothedPoint);
    setState(() {
      _currentSpeedKmh = (liveMps * 3.6).clamp(0.0, 22.0);
    });
  }

  Future<void> _startWalk() async {
    if (_secondsWalked == 0) {
      _walkStartedAt = DateTime.now();
      _routePoints.clear();
      _distanceWalkedKm = 0.0;
      _accumulatedSeconds = 0;
      _lastAcceptedPosition = null;
      _smoothedAnchor = null;
      _currentSpeedKmh = 0.0;
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) showToast(context, 'Turn on Location to record your walk.');
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        showToast(context, 'Allow location access to track the walk route.');
      }
      return;
    }
    if (_walkTracker.isSupported) {
      await ReminderNotifications.instance.requestPermission();
      await _walkTracker.startOrResume(appState.active.name);
      return;
    }
    try {
      final initial = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
        ),
      ).timeout(const Duration(seconds: 25));
      _lastGpsAccuracyMeters = initial.accuracy;
      if (initial.accuracy <= 30) {
        final p = LatLng(initial.latitude, initial.longitude);
        _lastAcceptedPosition = initial;
        _smoothedAnchor = p;
        if (_routePoints.isEmpty) _routePoints.add(p);
      }
    } catch (_) {
      if (mounted) {
        showToast(context, 'Could not get a GPS fix. Try again outdoors.');
      }
      return;
    }
    _walkSegmentStart = DateTime.now();
    setState(() {
      _isWalking = true;
    });
    await _positionSubscription?.cancel();
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: _walkLocationSettings(),
    ).listen(_handleWalkPosition);
    _walkTimer?.cancel();
    _walkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _walkSegmentStart == null) return;
      setState(() {
        _secondsWalked = _accumulatedSeconds +
            DateTime.now().difference(_walkSegmentStart!).inSeconds;
      });
    });
  }

  void _pauseWalk() {
    if (_walkTracker.isSupported) {
      _walkTracker.pause();
      return;
    }
    _walkTimer?.cancel();
    _positionSubscription?.cancel();
    _positionSubscription = null;
    if (_walkSegmentStart != null) {
      _accumulatedSeconds +=
          DateTime.now().difference(_walkSegmentStart!).inSeconds;
      _secondsWalked = _accumulatedSeconds;
    }
    _walkSegmentStart = null;
    // Reset anchor so resuming later does not connect a straight line across a pause gap.
    _lastAcceptedPosition = null;
    _smoothedAnchor = null;
    setState(() {
      _isWalking = false;
      _currentSpeedKmh = 0.0;
    });
  }

  void _finishWalk() {
    if (_walkTracker.isSupported) {
      _secondsWalked = _walkTracker.secondsWalked;
      _distanceWalkedKm = _walkTracker.distanceKm;
    }
    _walkTimer?.cancel();
    _positionSubscription?.cancel();
    _positionSubscription = null;
    if (_walkSegmentStart != null) {
      _accumulatedSeconds +=
          DateTime.now().difference(_walkSegmentStart!).inSeconds;
      _secondsWalked = _accumulatedSeconds;
    }
    _walkSegmentStart = null;
    _lastAcceptedPosition = null;
    _smoothedAnchor = null;
    final mins = (_secondsWalked / 60).ceil();
    final dist = _distanceWalkedKm.toStringAsFixed(2);
    final pet = appState.active;
    final finishedAt = DateTime.now();
    final route = List<LatLng>.of(_routePoints);
    final startedAt = _walkStartedAt ?? finishedAt.subtract(Duration(seconds: _secondsWalked));
    final calories = pet.weightKg == null
        ? null
        : (pet.weightKg! * _distanceWalkedKm * 0.75).round();

    // Add activity event
    final now = finishedAt;
    final newEvent = CalEvent(
      now,
      'GPS walk · ${mins > 0 ? mins : 1} min · $dist km · ${calories == null ? 'weight needed' : '$calories kcal'}',
      EventKind.activity,
      fmtTime(context, now),
      pet: pet.name,
      custom: true,
    );
    appState.addEvent(newEvent);
    final savedRoute = route.length <= 120
        ? route
        : List<LatLng>.generate(
            120,
            (i) => route[(i * (route.length - 1) / 119).round()],
          );
    appState.walkHistory.insert(0, {
      'id': 'walk-${finishedAt.microsecondsSinceEpoch}',
      'pet': pet.name,
      'startedAt': startedAt.toIso8601String(),
      'finishedAt': finishedAt.toIso8601String(),
      'durationSeconds': _secondsWalked,
      'distanceKm': _distanceWalkedKm,
      'calories': calories,
      'route': savedRoute
          .map((point) => {'lat': point.latitude, 'lng': point.longitude})
          .toList(),
    });
    if (appState.walkHistory.length > 20) {
      appState.walkHistory.removeRange(20, appState.walkHistory.length);
    }
    unawaited(appState.persistAccountData());

    if (_walkTracker.isSupported) {
      _walkTracker.finish();
    }

    setState(() {
      _isWalking = false;
      _secondsWalked = 0;
      _accumulatedSeconds = 0;
      _distanceWalkedKm = 0.0;
      _walkStartedAt = null;
      _currentSpeedKmh = 0.0;
      _lastGpsAccuracyMeters = null;
    });

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Text('🎉 Walk Completed!')]),
        content: Text(
          'Great job! You logged $mins mins ($dist km) for ${pet.name}. ${calories == null ? 'Add their weight in Nutrition to estimate calories.' : 'Estimated calories: about $calories kcal.'}\n\n'
          '✅ Synced to your Activity events\n'
          '✅ Weekly exercise updated in Nutrition',
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.blue,
              foregroundColor: AppColors.ink,
            ),
            child: const Text('Awesome!'),
          ),
        ],
      ),
    );
  }

  Future<void> _addActivitySheet() async {
    final pet = appState.active;
    final r = await showModalBottomSheet<CalEvent>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _NewActivityDialog(petName: pet.name),
    );

    if (r != null && mounted) {
      appState.addEvent(r);

      showToast(context, 'Activity added to your calendar.');
    }
  }

  String _formatTimer(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _showWalkRoute() {
    if (_routePoints.isEmpty) return;
    final points = List<LatLng>.of(_routePoints);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Walk route',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _WalkRouteMap(points: points)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: tailAppBar('Activity'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addActivitySheet,
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.ink,
        elevation: 0,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Plan Activity',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // Segmented Tab Selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2632) : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? const Color(0xFF28313E) : AppColors.line,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.map_rounded, size: 16),
                        label: Text(
                          'Places & Map',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.directions_walk_rounded, size: 16),
                        label: Text(
                          'Walk Tracker',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      ButtonSegment(
                        value: 2,
                        icon: Icon(Icons.calendar_month_rounded, size: 16),
                        label: Text('Upcoming', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                    selected: {_viewTab},
                    onSelectionChanged: (val) =>
                        setState(() => _viewTab = val.first),
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      shape: WidgetStateProperty.all(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tab views
          Expanded(
            child: ListenableBuilder(
              listenable: appState,
              builder: (context, _) => switch (_viewTab) {
                0 => _buildMapAndPlaces(),
                1 => _buildWalkTracker(appState.active, isDark),
                2 => _buildUpcomingActivities(appState.active, isDark),
                _ => _buildMapAndPlaces(),
              },
            ),
          ),
        ],
      ),
    );
  }

  /// -------------------------------------------------------------
  /// TAB 0: In-App Map & Nearby Places
  /// -------------------------------------------------------------
  Widget _buildMapAndPlaces() => const NearbyPetPlacesPage(embedded: true);

  Widget _buildWalkTracker(Pet pet, bool isDark) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
      children: [
        // Quick Shortcut to Explore Dog Parks
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1F2937) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF374151) : AppColors.blue,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 50 : 8),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF283344) : AppColors.blueSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF3B485A)
                      : AppColors.blue.withAlpha(120),
                ),
              ),
              child: const Center(
                child: Text('🐕', style: TextStyle(fontSize: 22)),
              ),
            ),
            title: Text(
              'Looking for Dog Parks?',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: isDark ? Colors.white : AppColors.ink,
              ),
            ),
            subtitle: Text(
              'View nearby dog parks & trails on In-App Map',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF9CA3AF) : AppColors.muted,
              ),
            ),
            trailing: FilledButton(
              onPressed: () => setState(() => _viewTab = 0),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blue,
                foregroundColor: AppColors.ink,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'View Map',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),

        // Main active walk card
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1F2937) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _isWalking
                  ? const Color(0xFF10B981)
                  : (isDark ? const Color(0xFF374151) : AppColors.line),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: _isWalking
                    ? const Color(0xFF10B981).withAlpha(45)
                    : Colors.black.withAlpha(isDark ? 60 : 12),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      PetAvatar(pet, size: 38),
                      const SizedBox(width: 10),
                      Text(
                        'Walking with ${pet.name}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _isWalking
                          ? const Color(0xFF10B981).withAlpha(40)
                          : (isDark ? const Color(0xFF283344) : AppColors.sand),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isWalking
                            ? const Color(0xFF10B981)
                            : (isDark
                                  ? const Color(0xFF3B485A)
                                  : Colors.transparent),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isWalking
                              ? Icons.fiber_manual_record_rounded
                              : Icons.pause_rounded,
                          size: 12,
                          color: _isWalking
                              ? const Color(0xFF10B981)
                              : (isDark ? Colors.white70 : AppColors.ink),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _isWalking ? 'RECORDING' : 'IDLE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: _isWalking
                                ? const Color(0xFF10B981)
                                : (isDark ? Colors.white70 : AppColors.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Digital stopwatch display
              Text(
                _formatTimer(_secondsWalked),
                style: TextStyle(
                  fontSize: 54,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: isDark ? Colors.white : AppColors.ink,
                ),
              ),
              Text(
                'DURATION (MM:SS)',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? const Color(0xFF9CA3AF) : AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 24),

              const SizedBox(height: 10),
              if (_isWalking || _lastGpsAccuracyMeters != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF242E3D)
                          : AppColors.sandSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.gps_fixed_rounded,
                          size: 13,
                          color: (_lastGpsAccuracyMeters ?? 99) <= 20
                              ? const Color(0xFF10B981)
                              : Colors.amber,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _lastGpsAccuracyMeters == null
                              ? 'Acquiring accurate GPS…'
                              : _lastGpsAccuracyMeters! <= 25
                                  ? 'GPS locked (±${_lastGpsAccuracyMeters!.round()}m) · Pace ${_currentSpeedKmh.toStringAsFixed(1)} km/h'
                                  : 'Weak GPS (±${_lastGpsAccuracyMeters!.round()}m) — move outdoors',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFFCBD5E1)
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Metrics row: Distance, Average speed, Calorie burn
              Row(
                children: [
                  _metricTile(
                    '${_distanceWalkedKm.toStringAsFixed(2)} km',
                    'Distance',
                    Icons.route_rounded,
                    AppColors.blue,
                    isDark,
                  ),
                  const SizedBox(width: 10),
                  _metricTile(
                    (_secondsWalked < 5 || _distanceWalkedKm < 0.01)
                        ? '0.0 km/h'
                        : '${(_distanceWalkedKm * 3600 / _secondsWalked).clamp(0.0, 22.0).toStringAsFixed(1)} km/h',
                    'Average speed',
                    Icons.speed_rounded,
                    AppColors.peach,
                    isDark,
                  ),
                  const SizedBox(width: 10),
                  _metricTile(
                    pet.weightKg == null
                        ? 'Set weight'
                        : '${(pet.weightKg! * _distanceWalkedKm * 0.75).round()} kcal',
                    'Burned',
                    Icons.local_fire_department_rounded,
                    AppColors.sand,
                    isDark,
                  ),
                ],
              ),

              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _routePoints.length < 2 ? null : _showWalkRoute,
                icon: const Icon(Icons.map_outlined),
                label: Text(
                  _routePoints.length < 2
                      ? 'Route map appears as GPS points are recorded'
                      : 'Show walk route on map',
                ),
              ),

              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  if (!_isWalking)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _startWalk,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          _secondsWalked > 0 ? 'Resume Walk' : 'Start Walk',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    )
                  else ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pauseWalk,
                        icon: const Icon(Icons.pause_rounded),
                        label: const Text('Pause'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? Colors.white
                              : AppColors.ink,
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF4B5563)
                                : AppColors.line,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _finishWalk,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Finish & Sync'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.goalDot,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        _buildPastWalks(isDark),

        const SizedBox(height: 20),

        // Quick log chips
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1F2937) : AppColors.sandSoft,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark ? const Color(0xFF374151) : AppColors.line,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 40 : 8),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    color: AppColors.bdayDot,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Quick Activity Logger',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: isDark ? Colors.white : AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _quickLogChip('+15m Walk', 15, pet, isDark),
                  _quickLogChip('+30m Dog Park', 30, pet, isDark),
                  _quickLogChip('+45m Nature Hike', 45, pet, isDark),
                  _quickLogChip('+20m Ball Fetch', 20, pet, isDark),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPastWalks(bool isDark) {
    final walks = appState.walkHistory;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: isDark ? const Color(0xFF374151) : AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Past walks', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isDark ? Colors.white : AppColors.ink)),
          const SizedBox(height: 8),
          if (walks.isEmpty)
            const Text('Completed GPS walks will appear here.', style: TextStyle(color: AppColors.muted))
          else
            for (final walk in walks.take(10))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.directions_walk_rounded)),
                title: Text('${walk['pet'] ?? 'Pet'} · ${(walk['distanceKm'] as num? ?? 0).toStringAsFixed(2)} km', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${_pastWalkDate(walk['finishedAt'])} · ${_formatTimer((walk['durationSeconds'] as num? ?? 0).toInt())}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _PastWalkDetailsPage(walk: walk))),
              ),
        ],
      ),
    );
  }

  String _pastWalkDate(Object? value) {
    final date = value is String ? DateTime.tryParse(value) : null;
    if (date == null) return 'Past walk';
    return '${date.month}/${date.day}/${date.year}';
  }

  Widget _metricTile(
    String val,
    String label,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF283344) : color.withAlpha(60),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF3B485A) : color.withAlpha(120),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(isDark ? 30 : 6),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: isDark ? Colors.white : AppColors.ink),
            const SizedBox(height: 6),
            Text(
              val,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: isDark ? Colors.white : AppColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF9CA3AF) : AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickLogChip(String label, int mins, Pet pet, bool isDark) {
    return ActionChip(
      avatar: const Icon(Icons.add, size: 14, color: AppColors.goalDot),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : AppColors.ink,
        ),
      ),
      backgroundColor: isDark ? const Color(0xFF283344) : Colors.white,
      side: BorderSide(
        color: isDark ? const Color(0xFF3B485A) : AppColors.line,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onPressed: () {
        final now = DateTime.now();
        final event = CalEvent(
          now,
          '$label with ${pet.name} · $mins min',
          EventKind.activity,
          fmtTime(context, now),
          pet: pet.name,
          custom: true,
        );
        appState.addEvent(event);

        showToast(context, 'Logged $mins minutes of activity.');
      },
    );
  }

  /// -------------------------------------------------------------
  /// TAB 2: Upcoming Outings
  /// -------------------------------------------------------------
  Widget _buildUpcomingActivities(Pet pet, bool isDark) {
    final events = appState
        .upcoming(limit: 50, days: 180)
        .where((e) => e.kind == EventKind.activity)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
      children: [
        // Sync Banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF1F2937)
                : AppColors.blue.withAlpha(80),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? const Color(0xFF374151) : AppColors.blue,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 40 : 8),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                Icons.event_available_rounded,
                color: AppColors.goalDot,
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Planned activities',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: isDark ? Colors.white : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Activity plans and completed walks stay in your activity calendar. Set reminders separately in Barkify if you want an alert.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: isDark ? const Color(0xFF9CA3AF) : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text(
          'Planned Outings & Walks',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),

        if (events.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                const Icon(
                  Icons.directions_walk_outlined,
                  size: 48,
                  color: AppColors.muted,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No upcoming walks planned yet',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap "Plan Activity" to schedule a walk or playdate!',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          )
        else
          for (final e in events)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1F2937) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF374151) : AppColors.line,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(isDark ? 30 : 6),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: EventTile(
                e,
                onDelete: e.custom ? () => appState.removeEvent(e) : null,
              ),
            ),
      ],
    );
  }
}

class _LiveActivityPlace {
  final String id;
  final String name;
  final String kind;
  final String category;
  final LatLng point;
  final String address;
  final double distanceKm;
  final String? phone;
  final String? website;
  final String? openingHours;
  final bool isCustom;
  const _LiveActivityPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.category,
    required this.point,
    required this.address,
    required this.distanceKm,
    this.phone,
    this.website,
    this.openingHours,
    this.isCustom = false,
  });
}

class _PlaceCategoryMeta {
  final String key;
  final String label;
  final IconData icon;
  final Color color;
  const _PlaceCategoryMeta(this.key, this.label, this.icon, this.color);
}

class NearbyPetPlacesPage extends StatefulWidget {
  final bool embedded;
  const NearbyPetPlacesPage({super.key, this.embedded = false});
  @override
  State<NearbyPetPlacesPage> createState() => _NearbyPetPlacesPageState();
}

class _NearbyPetPlacesPageState extends State<NearbyPetPlacesPage> {
  final _search = TextEditingController();
  final _mapController = MapController();
  final _placesApi = NearbyPlacesApi();
  LatLng? _center;
  List<_LiveActivityPlace> _places = [];
  String? _selectedId;
  String? _error;
  bool _loading = false;
  int _mode = 0;
  String _categoryFilter = 'all';

  static const _categoryMetas = <_PlaceCategoryMeta>[
    _PlaceCategoryMeta('all', 'All', Icons.explore_rounded, Color(0xFF1F2937)),
    _PlaceCategoryMeta(
        'pet_park', 'Pet Parks', Icons.park_rounded, Color(0xFF2E7D32)),
    _PlaceCategoryMeta('pet_grooming', 'Grooming', Icons.content_cut_rounded,
        Color(0xFF7B1FA2)),
    _PlaceCategoryMeta('pet_friendly_cafe', 'Pet Cafés',
        Icons.local_cafe_rounded, Color(0xFFD97706)),
    _PlaceCategoryMeta('pet_supply_shop', 'Pet Shops',
        Icons.storefront_rounded, Color(0xFF0284C7)),
    _PlaceCategoryMeta(
        'trail', 'Trails', Icons.terrain_rounded, Color(0xFF0F766E)),
  ];

  static _PlaceCategoryMeta _metaFor(String category) {
    return _categoryMetas.firstWhere(
      (m) => m.key == category,
      orElse: () => const _PlaceCategoryMeta(
        'other',
        'Pet Place',
        Icons.place_rounded,
        Color(0xFF0284C7),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    _mapController.dispose();
    _placesApi.close();
    super.dispose();
  }

  List<_LiveActivityPlace> get _visiblePlaces {
    final value = _search.text.trim().toLowerCase();
    return _places
        .where(
          (place) =>
              (_categoryFilter == 'all' || place.category == _categoryFilter) &&
              (value.isEmpty ||
                  place.name.toLowerCase().contains(value) ||
                  place.kind.toLowerCase().contains(value) ||
                  place.address.toLowerCase().contains(value)),
        )
        .toList();
  }

  int _countForCategory(String key) {
    if (key == 'all') return _places.length;
    return _places.where((p) => p.category == key).length;
  }

  Future<LatLng> _getLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Turn on Location services, then try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError(
        'Allow location access to find nearby pet places.',
      );
    }
    final position =
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ).timeout(
          const Duration(seconds: 25),
          onTimeout: () => throw StateError(
            'Your location is taking too long to respond. Try again outdoors with precise location enabled.',
          ),
        );
    return LatLng(position.latitude, position.longitude);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _places = [];
      _selectedId = null;
    });
    try {
      final center = await _getLocation();
      if (mounted) setState(() => _center = center);
      final saved = await _placesApi.loadCustomActivityPlaces(
        latitude: center.latitude,
        longitude: center.longitude,
      );
      final places = saved
          .map(
            (place) => _LiveActivityPlace(
              id: place.id,
              name: place.name,
              kind: switch (place.category) {
                'pet_grooming' => 'Pet Grooming',
                'pet_park' => 'Pet Park',
                'pet_friendly_cafe' => 'Pet-Friendly Café',
                'pet_supply_shop' => 'Pet Shop',
                'trail' => 'Trail',
                _ => 'Pet Place',
              },
              category: place.category,
              point: LatLng(place.latitude, place.longitude),
              address: place.address.isEmpty
                  ? 'Address not listed'
                  : place.address,
              distanceKm: place.distanceKm,
              phone: place.phone,
              website: place.website,
              openingHours: place.openingHours,
              isCustom: true,
            ),
          )
          .toList()
        ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      if (!mounted) return;
      setState(() {
        _center = center;
        _places = places;
        _selectedId = places.isEmpty ? null : places.first.id;
        if (places.isEmpty) {
          _error = 'No pet places were found within 15 km.';
        }
      });
    } catch (error) {
      if (mounted) {
        final message = error is TimeoutException
            ? 'Places took too long to load. Check your connection and try again.'
            : error.toString().replaceFirst('Bad state: ', '');
        setState(() => _error = message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _select(_LiveActivityPlace place) {
    setState(() => _selectedId = place.id);
    _mapController.move(place.point, 15);
  }

  Future<void> _directions(_LiveActivityPlace place) async {
    final center = _center;
    if (center == null) return;
    await showNavigationChoices(
      context: context,
      latitude: place.point.latitude,
      longitude: place.point.longitude,
      originLatitude: center.latitude,
      originLongitude: center.longitude,
    );
  }

  Future<void> _call(_LiveActivityPlace place) async {
    final phone = place.phone;
    if (phone == null || phone.trim().isEmpty) return;
    final uri = Uri(
      scheme: 'tel',
      path: phone.replaceAll(RegExp(r'[^\d+]'), ''),
    );
    if (!await launchUrl(uri) && mounted) {
      showToast(context, 'Could not open the phone app.');
    }
  }

  Future<void> _openWebsite(_LiveActivityPlace place) async {
    final site = place.website;
    if (site == null || site.trim().isEmpty) return;
    final raw = site.startsWith('http') ? site : 'https://$site';
    final uri = Uri.tryParse(raw);
    if (uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (mounted) showToast(context, 'Could not open this website.');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final places = _visiblePlaces;
    final cardSurface = isDark ? const Color(0xFF1A222D) : Colors.white;
    final headerBorder = isDark ? const Color(0xFF2A3444) : AppColors.line;
    final visibleCategories = _categoryMetas.where(
      (m) => m.key != 'trail' || _countForCategory('trail') > 0,
    );

    final content = Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: cardSurface,
            border: Border(bottom: BorderSide(color: headerBorder)),
          ),
          child: Column(
            children: [
              // Search + Refresh + Map/List Toggle
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search parks, cafés, grooming…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF242E3B)
                            : AppColors.sandSoft,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Refresh within 15 km',
                    child: FilledButton.tonal(
                      onPressed: _loading ? null : _load,
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? const Color(0xFF242E3B)
                            : AppColors.blueSoft,
                        foregroundColor:
                            isDark ? Colors.white : AppColors.ink,
                        minimumSize: const Size(46, 46),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF242E3B)
                          : AppColors.sandSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _modePill(
                          icon: Icons.map_rounded,
                          selected: _mode == 0,
                          isDark: isDark,
                          onTap: () => setState(() => _mode = 0),
                        ),
                        _modePill(
                          icon: Icons.format_list_bulleted_rounded,
                          selected: _mode == 1,
                          isDark: isDark,
                          onTap: () => setState(() => _mode = 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Redesigned Horizontal Category Pill Bar
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final meta in visibleCategories)
                      _buildCategoryPill(meta, isDark),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Container(
            width: double.infinity,
            color: isDark ? const Color(0xFF1A222D) : AppColors.sandSoft,
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: _error!.startsWith('No internet')
                    ? AppColors.alertDot
                    : AppColors.muted,
              ),
            ),
          ),
        Expanded(
          child: _mode == 0 ? _buildMap(places, isDark) : _buildList(places),
        ),
      ],
    );
    if (widget.embedded) return content;
    return Scaffold(appBar: tailAppBar('Nearby Places'), body: content);
  }

  Widget _modePill({
    required IconData icon,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? AppColors.blue : AppColors.ink)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          icon,
          size: 18,
          color: selected
              ? (isDark ? AppColors.ink : Colors.white)
              : (isDark ? const Color(0xFF94A3B8) : AppColors.muted),
        ),
      ),
    );
  }

  Widget _buildCategoryPill(_PlaceCategoryMeta meta, bool isDark) {
    final selected = _categoryFilter == meta.key;
    final count = _countForCategory(meta.key);
    final accent =
        (meta.key == 'all' && isDark) ? AppColors.blue : meta.color;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () => setState(() => _categoryFilter = meta.key),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? accent
                : (isDark ? const Color(0xFF242E3B) : AppColors.sandSoft),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? accent
                  : (isDark ? const Color(0xFF334152) : AppColors.line),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                meta.icon,
                size: 15,
                color: selected
                    ? (isDark && meta.key == 'all'
                        ? AppColors.ink
                        : Colors.white)
                    : accent,
              ),
              const SizedBox(width: 6),
              Text(
                meta.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? (isDark && meta.key == 'all'
                          ? AppColors.ink
                          : Colors.white)
                      : (isDark ? Colors.white : AppColors.ink),
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.black.withAlpha(35)
                        : accent.withAlpha(30),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? (isDark && meta.key == 'all'
                              ? AppColors.ink
                              : Colors.white)
                          : accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMap(List<_LiveActivityPlace> places, bool isDark) {
    final center = _center;
    if (center == null) {
      return _emptyState(
        'Tap the location button above to find pet places within 15 km.',
      );
    }
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(initialCenter: center, initialZoom: 13),
      children: [
        TileLayer(
          urlTemplate: cartoTileUrlTemplate,
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.example.daily_tail',
          maxZoom: 19,
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: center,
              width: 40,
              height: 40,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.blue.withAlpha(45),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.my_location_rounded,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
              ),
            ),
            for (final place in places)
              Marker(
                point: place.point,
                width: _selectedId == place.id ? 48 : 38,
                height: _selectedId == place.id ? 48 : 38,
                child: GestureDetector(
                  onTap: () => _select(place),
                  child: Builder(
                    builder: (context) {
                      final meta = _metaFor(place.category);
                      final isSel = _selectedId == place.id;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: isSel ? AppColors.alertDot : meta.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: isSel ? 3 : 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(65),
                              blurRadius: isSel ? 8 : 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          meta.icon,
                          color: Colors.white,
                          size: isSel ? 22 : 17,
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
        RichAttributionWidget(
          attributions: [
            TextSourceAttribution(
              '© OpenStreetMap contributors',
              onTap: () => launchUrl(
                Uri.parse('https://www.openstreetmap.org/copyright'),
              ),
            ),
            TextSourceAttribution(
              '© CARTO',
              onTap: () => launchUrl(Uri.parse('https://carto.com/attributions')),
            ),
          ],
        ),
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Material(
              color: isDark ? const Color(0xFF1F222A) : Colors.white,
              elevation: 3,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Re-center map',
                onPressed: () => _mapController.move(center, 13.5),
                icon: Icon(
                  Icons.my_location_rounded,
                  color: isDark ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
        if (places.isNotEmpty)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 168),
                child: SingleChildScrollView(
                  child: _ActivityPlaceCard(
                    place: places.firstWhere(
                      (place) => place.id == _selectedId,
                      orElse: () => places.first,
                    ),
                    meta: _metaFor(
                      places
                          .firstWhere(
                            (place) => place.id == _selectedId,
                            orElse: () => places.first,
                          )
                          .category,
                    ),
                    onDirections: _directions,
                    onCall: _call,
                    onWebsite: _openWebsite,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildList(List<_LiveActivityPlace> places) {
    if (places.isEmpty) {
      return _emptyState(
        _error ?? 'No pet places match your current filter.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      itemCount: places.length,
      itemBuilder: (context, index) {
        final place = places[index];
        return _ActivityPlaceCard(
          place: place,
          meta: _metaFor(place.category),
          onDirections: _directions,
          onCall: _call,
          onWebsite: _openWebsite,
          onTap: () {
            setState(() => _mode = 0);
            _select(place);
          },
        );
      },
    );
  }

  Widget _emptyState(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.park_outlined, size: 44, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _ActivityPlaceCard extends StatelessWidget {
  final _LiveActivityPlace place;
  final _PlaceCategoryMeta meta;
  final ValueChanged<_LiveActivityPlace> onDirections;
  final ValueChanged<_LiveActivityPlace>? onCall;
  final ValueChanged<_LiveActivityPlace>? onWebsite;
  final VoidCallback? onTap;

  const _ActivityPlaceCard({
    required this.place,
    required this.meta,
    required this.onDirections,
    this.onCall,
    this.onWebsite,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B222C) : Colors.white;
    final border = isDark ? const Color(0xFF2B3444) : AppColors.line;
    final textFg = isDark ? Colors.white : AppColors.ink;
    final mutedFg = isDark ? const Color(0xFF94A3B8) : AppColors.muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 45 : 10),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: meta.color.withAlpha(32),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(meta.icon, color: meta.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                place.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: textFg,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF263141)
                                    : AppColors.sandSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${place.distanceKm.toStringAsFixed(1)} km',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: textFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: meta.color.withAlpha(24),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            place.kind,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: meta.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.location_on_outlined, size: 15, color: mutedFg),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      place.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: mutedFg, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              if (place.openingHours != null &&
                  place.openingHours!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: mutedFg),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        place.openingHours!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: mutedFg, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => onDirections(place),
                    icon: const Icon(Icons.directions_rounded, size: 16),
                    label: const Text(
                      'Directions',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: meta.color.withAlpha(28),
                      foregroundColor: meta.color,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  if (place.phone != null && place.phone!.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => onCall?.call(place),
                      icon: const Icon(Icons.call_rounded, size: 15),
                      label: const Text(
                        'Call',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textFg,
                        side: BorderSide(color: border),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  if (place.website != null && place.website!.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => onWebsite?.call(place),
                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                      label: const Text(
                        'Website',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textFg,
                        side: BorderSide(color: border),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PastWalkDetailsPage extends StatelessWidget {
  final Map<String, dynamic> walk;
  const _PastWalkDetailsPage({required this.walk});

  @override
  Widget build(BuildContext context) {
    final route = (walk['route'] as List? ?? []).whereType<Map>().map((point) => LatLng(
      (point['lat'] as num).toDouble(),
      (point['lng'] as num).toDouble(),
    )).toList();
    final duration = (walk['durationSeconds'] as num? ?? 0).toInt();
    final distance = (walk['distanceKm'] as num? ?? 0).toDouble();
    final finishedAt = DateTime.tryParse(walk['finishedAt']?.toString() ?? '');
    return Scaffold(
      appBar: AppBar(title: const Text('Walk summary')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 320,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
            child: route.length >= 2
                ? _WalkRouteMap(points: route)
                : const Center(child: Text('No GPS route was recorded for this walk.')),
          ),
          const SizedBox(height: 16),
          Text('${walk['pet'] ?? 'Pet'}’s walk', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          _WalkSummaryRow(label: 'Date', value: finishedAt == null ? 'Unknown' : '${finishedAt.month}/${finishedAt.day}/${finishedAt.year}'),
          _WalkSummaryRow(label: 'Duration', value: '${duration ~/ 60} min ${duration % 60} sec'),
          _WalkSummaryRow(label: 'Distance', value: '${distance.toStringAsFixed(2)} km'),
          if (walk['calories'] is num) _WalkSummaryRow(label: 'Estimated calories', value: '${(walk['calories'] as num).toInt()} kcal'),
          _WalkSummaryRow(label: 'GPS points', value: '${route.length}'),
        ],
      ),
    );
  }
}

class _WalkSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _WalkSummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(children: [Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted))), Text(value, style: const TextStyle(fontWeight: FontWeight.w700))]),
  );
}

class _WalkRouteMap extends StatefulWidget {
  final List<LatLng> points;
  const _WalkRouteMap({required this.points});

  @override
  State<_WalkRouteMap> createState() => _WalkRouteMapState();
}

class _WalkRouteMapState extends State<_WalkRouteMap> {
  final MapController _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bounds = LatLngBounds.fromPoints(widget.points);
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(36),
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: cartoTileUrlTemplate,
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.example.daily_tail',
          maxZoom: 19,
        ),
        PolylineLayer(
          polylines: [
            Polyline(
              points: widget.points,
              color: AppColors.goalDot,
              strokeWidth: 5,
            ),
          ],
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: widget.points.first,
              width: 34,
              height: 34,
              child: const Icon(
                Icons.play_circle_fill_rounded,
                color: Colors.green,
                size: 30,
              ),
            ),
            Marker(
              point: widget.points.last,
              width: 34,
              height: 34,
              child: const Icon(
                Icons.location_on_rounded,
                color: Colors.red,
                size: 32,
              ),
            ),
          ],
        ),
        RichAttributionWidget(
          attributions: [
            TextSourceAttribution(
              '© OpenStreetMap contributors',
              onTap: () => launchUrl(
                Uri.parse('https://www.openstreetmap.org/copyright'),
              ),
            ),
            TextSourceAttribution(
              '© CARTO',
              onTap: () => launchUrl(Uri.parse('https://carto.com/attributions')),
            ),
          ],
        ),
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Material(
              color: Colors.white,
              elevation: 3,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Re-center route',
                onPressed: () {
                  _mapController.fitCamera(
                    CameraFit.bounds(
                      bounds: bounds,
                      padding: const EdgeInsets.all(36),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.my_location_rounded,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------
/// Dialog to Plan a New Activity
/// ---------------------------------------------------------------
class _NewActivityDialog extends StatefulWidget {
  final String petName;
  const _NewActivityDialog({required this.petName});

  @override
  State<_NewActivityDialog> createState() => _NewActivityDialogState();
}

class _NewActivityDialogState extends State<_NewActivityDialog> {
  final _titleCtrl = TextEditingController(text: 'Morning walk');
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 30);

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Plan New Activity',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Activity Name (e.g. Dog Park, Jog, Agility)',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _date = d);
                  },
                  icon: const Icon(Icons.event),
                  label: Text(fmtDate(_date)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _time,
                    );
                    if (t != null) setState(() => _time = t);
                  },
                  icon: const Icon(Icons.schedule),
                  label: Text(_time.format(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                final text = _titleCtrl.text.trim();
                if (text.isEmpty) return;
                final dt = DateTime(
                  _date.year,
                  _date.month,
                  _date.day,
                  _time.hour,
                  _time.minute,
                );
                final event = CalEvent(
                  dt,
                  text,
                  EventKind.activity,
                  _time.format(context),
                  pet: widget.petName,
                  custom: true,
                );
                Navigator.pop(context, event);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blue,
                foregroundColor: AppColors.ink,
              ),
              child: const Text('Save activity'),
            ),
          ),
        ],
      ),
    );
  }
}
