import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';
import 'navigation_launcher.dart';
import 'nearby_places_api.dart';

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

  // Live walk tracking state
  bool _isWalking = false;
  int _secondsWalked = 0;
  Timer? _walkTimer;
  double _distanceWalkedKm = 0.0;
  int _stepsWalked = 0;
  final List<LatLng> _routePoints = [];
  StreamSubscription<Position>? _positionSubscription;

  @override
  void dispose() {
    _walkTimer?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startWalk() async {
    if (_secondsWalked == 0) {
      _routePoints.clear();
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
    try {
      final initial = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 25));
      if (initial.accuracy <= 75) {
        _routePoints.add(LatLng(initial.latitude, initial.longitude));
      }
    } catch (_) {
      if (mounted) {
        showToast(context, 'Could not get a GPS fix. Try again outdoors.');
      }
      return;
    }
    setState(() {
      _isWalking = true;
    });
    await _positionSubscription?.cancel();
    _positionSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 4,
          ),
        ).listen((position) {
          if (!mounted || position.accuracy > 50) return;
          final point = LatLng(position.latitude, position.longitude);
          if (_routePoints.isNotEmpty) {
            final previous = _routePoints.last;
            final meters = Geolocator.distanceBetween(
              previous.latitude,
              previous.longitude,
              point.latitude,
              point.longitude,
            );
            if (meters < 3 || meters > 150) return;
            _distanceWalkedKm += meters / 1000;
            _stepsWalked += (meters * 1.25).round();
          }
          _routePoints.add(point);
          if (mounted) setState(() {});
        });
    _walkTimer?.cancel();
    _walkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsWalked++;
      });
    });
  }

  void _pauseWalk() {
    _walkTimer?.cancel();
    _positionSubscription?.pause();
    setState(() {
      _isWalking = false;
    });
  }

  void _finishWalk() {
    _walkTimer?.cancel();
    _positionSubscription?.cancel();
    _positionSubscription = null;
    final mins = (_secondsWalked / 60).ceil();
    final dist = _distanceWalkedKm.toStringAsFixed(2);
    final pet = appState.active;
    final calories = pet.weightKg == null
        ? null
        : (pet.weightKg! * _distanceWalkedKm * 0.75).round();

    // Add activity event
    final now = DateTime.now();
    final newEvent = CalEvent(
      now,
      'GPS walk · ${mins > 0 ? mins : 1} min · $dist km · ${calories == null ? 'weight needed' : '$calories kcal'}',
      EventKind.activity,
      fmtTime(context, now),
      pet: pet.name,
      custom: true,
    );
    appState.addEvent(newEvent);

    setState(() {
      _isWalking = false;
      _secondsWalked = 0;
      _distanceWalkedKm = 0.0;
      _stepsWalked = 0;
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

              // Metrics row: Distance, Steps, Calorie burn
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
                    _secondsWalked == 0
                        ? '0.0 km/h'
                        : '${(_distanceWalkedKm * 3600 / _secondsWalked).toStringAsFixed(1)} km/h',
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
  final LatLng point;
  final String address;
  final double distanceKm;
  final bool isCustom;
  const _LiveActivityPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.point,
    required this.address,
    required this.distanceKm,
    this.isCustom = false,
  });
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
    if (value.isEmpty) return _places;
    return _places
        .where(
          (place) =>
              place.name.toLowerCase().contains(value) ||
              place.kind.toLowerCase().contains(value) ||
              place.address.toLowerCase().contains(value),
        )
        .toList();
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
        'Allow location access to find nearby parks and trails.',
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

  Future<http.Response?> _fetchPlaces(LatLng center) async {
    const radius = 15000;
    final query =
        '[out:json][timeout:10];('
        'nwr["leisure"="dog_park"](around:$radius,${center.latitude},${center.longitude});'
        'nwr["amenity"="cafe"]["dog"~"yes|designated|permissive|leashed",i](around:$radius,${center.latitude},${center.longitude});'
        'nwr["amenity"="cafe"]["pets"~"yes|allowed|leashed",i](around:$radius,${center.latitude},${center.longitude});'
        'nwr["amenity"="cafe"]["name"~"pet|paw|dog|cat",i](around:$radius,${center.latitude},${center.longitude});'
        'nwr["highway"="trailhead"](around:$radius,${center.latitude},${center.longitude});'
        'nwr["route"~"hiking|foot|dog_walking",i](around:$radius,${center.latitude},${center.longitude});'
        ');out center tags 100;';
    for (final endpoint in const [
      'https://overpass-api.de/api/interpreter',
      'https://overpass.nchc.org.tw/api/interpreter',
      'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
      'https://overpass.private.coffee/api/interpreter',
    ]) {
      try {
        final response = await http
            .post(
              Uri.parse(endpoint),
              headers: const {
                'Content-Type': 'application/x-www-form-urlencoded',
                'Accept': 'application/json',
              },
              body: {'data': query},
            )
            .timeout(const Duration(seconds: 10));
        if (response.statusCode == 200 &&
            response.body.trimLeft().startsWith('{')) {
          return response;
        }
      } catch (_) {
        // Public Overpass servers can time out independently.
      }
    }
    return null;
  }

  Future<bool> _hasInternetConnection() async {
    if (kIsWeb) return true;
    try {
      final response = await http
          .get(Uri.parse('https://www.cloudflare.com/cdn-cgi/trace'))
          .timeout(const Duration(seconds: 4));
      return response.statusCode >= 200 && response.statusCode < 500;
    } catch (_) {
      return false;
    }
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

      // Prefer the preloaded D1 places so the map opens quickly even while
      // public Overpass servers are busy. Live search remains the fallback.
      try {
        final cached = await _placesApi.load(
          latitude: center.latitude,
          longitude: center.longitude,
          categories: const ['dog_park', 'pet_cafe', 'trail'],
        );
        if (cached.isNotEmpty) {
          final saved = cached
              .map(
                (place) => _LiveActivityPlace(
                  id: place.id,
                  name: place.name,
                  kind: switch (place.category) {
                    'dog_park' => 'Dog park',
                    'pet_cafe' => 'Pet-friendly cafe',
                    _ => 'Walking trail',
                  },
                  point: LatLng(place.latitude, place.longitude),
                  address: place.address.isEmpty
                      ? 'Address not listed'
                      : place.address,
                  distanceKm: place.distanceKm,
                  isCustom: place.source == 'custom',
                ),
              )
              .toList();
          if (!mounted) return;
          setState(() {
            _center = center;
            _places = saved;
            _selectedId = saved.first.id;
            _error = null;
          });
          return;
        }
      } catch (_) {
        // Try live OpenStreetMap search if the saved cache is unavailable.
      }

      final response = await _fetchPlaces(center);
      if (response == null) {
        try {
          final cached = await _placesApi.load(
            latitude: center.latitude,
            longitude: center.longitude,
            categories: const ['dog_park', 'pet_cafe', 'trail'],
          );
          if (cached.isNotEmpty) {
            final saved = cached
                .map(
                  (place) => _LiveActivityPlace(
                    id: place.id,
                    name: place.name,
                    kind: switch (place.category) {
                      'dog_park' => 'Dog park',
                      'pet_cafe' => 'Pet-friendly cafe',
                      _ => 'Walking trail',
                    },
                    point: LatLng(place.latitude, place.longitude),
                    address: place.address.isEmpty
                        ? 'Address not listed'
                        : place.address,
                    distanceKm: place.distanceKm,
                    isCustom: place.source == 'custom',
                  ),
                )
                .toList();
            if (!mounted) return;
            setState(() {
              _center = center;
              _places = saved;
              _selectedId = saved.first.id;
              _error = null;
            });
            return;
          }
        } catch (_) {
          // Continue to the network-status message if the saved cache is unavailable.
        }
        final online = await _hasInternetConnection();
        throw StateError(
          online
              ? 'OpenStreetMap search is temporarily busy. The map is still available; try the search again shortly.'
              : 'No internet connection. Connect to Wi-Fi or mobile data, then try again.',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'OpenStreetMap returned an unreadable response.',
        );
      }
      final parsed = <_LiveActivityPlace>[];
      for (final raw
          in (decoded['elements'] as List? ?? [])
              .whereType<Map<String, dynamic>>()) {
        final tags = Map<String, dynamic>.from(raw['tags'] as Map? ?? {});
        final lat = (raw['lat'] ?? (raw['center'] as Map?)?['lat']) as num?;
        final lon = (raw['lon'] ?? (raw['center'] as Map?)?['lon']) as num?;
        if (lat == null || lon == null) continue;
        final point = LatLng(lat.toDouble(), lon.toDouble());
        final distance =
            Geolocator.distanceBetween(
              center.latitude,
              center.longitude,
              point.latitude,
              point.longitude,
            ) /
            1000;
        final kind = tags['leisure'] == 'dog_park'
            ? 'Dog park'
            : tags['highway'] == 'trailhead'
            ? 'Trailhead'
            : tags['route'] == 'hiking'
            ? 'Hiking trail'
            : 'Park';
        final street = tags['addr:street']?.toString();
        final city =
            (tags['addr:city'] ??
                    tags['addr:town'] ??
                    tags['addr:municipality'])
                ?.toString();
        final address = [street, city]
            .whereType<String>()
            .where((part) => part.trim().isNotEmpty)
            .join(', ');
        parsed.add(
          _LiveActivityPlace(
            id: '${raw['type']}/${raw['id']}',
            name: (tags['name'] ?? kind).toString(),
            kind: kind,
            point: point,
            address: address.isEmpty ? 'Address not listed' : address,
            distanceKm: distance,
          ),
        );
      }
      parsed.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      if (!mounted) return;
      setState(() {
        _center = center;
        _places = parsed;
        _selectedId = parsed.isEmpty ? null : parsed.first.id;
        if (parsed.isEmpty) {
          _error = 'No parks or trails were found within 15 km. OpenStreetMap coverage varies by area.';
        }
      });
    } catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Bad state: ', '');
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final places = _visiblePlaces;
    final content = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search parks and trails',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1E2632)
                        : AppColors.sandSoft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _loading ? null : _load,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location_rounded),
                        label: Text(
                          _loading
                              ? 'Searching nearby…'
                              : 'Find places within 15 km',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, icon: Icon(Icons.map_outlined)),
                        ButtonSegment(value: 1, icon: Icon(Icons.list_rounded)),
                      ],
                      selected: {_mode},
                      showSelectedIcon: false,
                      onSelectionChanged: (value) =>
                          setState(() => _mode = value.first),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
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

  Widget _buildMap(List<_LiveActivityPlace> places, bool isDark) {
    final center = _center;
    if (center == null) {
      return _emptyState(
        'Tap “Find places within 15 km” to use your location.',
      );
    }
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(initialCenter: center, initialZoom: 13),
      children: [
        TileLayer(
          urlTemplate:
              'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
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
              child: const Icon(
                Icons.my_location_rounded,
                color: Colors.blue,
                size: 30,
              ),
            ),
            for (final place in places)
              Marker(
                point: place.point,
                width: 44,
                height: 48,
                child: GestureDetector(
                  onTap: () => _select(place),
                  child: Icon(
                    Icons.location_on_rounded,
                    size: _selectedId == place.id ? 42 : 34,
                    color: _selectedId == place.id
                        ? AppColors.alertDot
                        : AppColors.goalDot,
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
        if (places.isNotEmpty)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 118),
                child: _ActivityPlaceCard(
                  place: places.firstWhere(
                    (place) => place.id == _selectedId,
                    orElse: () => places.first,
                  ),
                  onDirections: _directions,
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
        _error ?? 'Find nearby parks and trails to see results.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: places.length,
      itemBuilder: (context, index) {
        final place = places[index];
        return _ActivityPlaceCard(
          place: place,
          onDirections: _directions,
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
  final ValueChanged<_LiveActivityPlace> onDirections;
  final VoidCallback? onTap;

  const _ActivityPlaceCard({
    required this.place,
    required this.onDirections,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(
                Icons.park_outlined,
                color: AppColors.goalDot,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    if (place.isCustom)
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Text(
                          'Custom listing',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      '${place.kind} · ${place.distanceKm.toStringAsFixed(1)} km · ${place.address}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Directions',
                onPressed: () => onDirections(place),
                icon: const Icon(Icons.directions_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalkRouteMap extends StatelessWidget {
  final List<LatLng> points;
  const _WalkRouteMap({required this.points});

  @override
  Widget build(BuildContext context) {
    final bounds = LatLngBounds.fromPoints(points);
    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(36),
        ),
      ),
      children: [
        TileLayer(
          urlTemplate:
              'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.example.daily_tail',
          maxZoom: 19,
        ),
        PolylineLayer(
          polylines: [
            Polyline(points: points, color: AppColors.goalDot, strokeWidth: 5),
          ],
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: points.first,
              width: 34,
              height: 34,
              child: const Icon(
                Icons.play_circle_fill_rounded,
                color: Colors.green,
                size: 30,
              ),
            ),
            Marker(
              point: points.last,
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
