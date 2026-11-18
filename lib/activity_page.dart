import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';

/// ---------------------------------------------------------------
/// Pet Activity Location Model
/// ---------------------------------------------------------------
class ActivitySpot {
  final String id;
  final String name;
  final String category; // 'Dog Park', 'Walking Trail', 'Pet Cafe', 'Dog Beach'
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final double rating;
  final List<String> amenities;
  final String hours;
  final String iconEmoji;

  const ActivitySpot({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.rating,
    required this.amenities,
    required this.hours,
    required this.iconEmoji,
  });
}

/// ---------------------------------------------------------------
/// Curated Nearby Activity Spots
/// ---------------------------------------------------------------
final List<ActivitySpot> sampleActivitySpots = [
  const ActivitySpot(
    id: 'spot_1',
    name: 'Sunken Garden Dog Park & Agility Field',
    category: 'Dog Park',
    address: 'Academic Oval, University Parkway',
    latitude: 14.6538,
    longitude: 121.0685,
    distanceKm: 0.9,
    rating: 4.9,
    amenities: [
      'Fenced Off-Leash Area',
      'Agility Hurdles',
      'Fresh Water Station',
      'Shade Trees',
      'Waste Bags',
    ],
    hours: '6:00 AM - 9:00 PM',
    iconEmoji: '🌳',
  ),
  const ActivitySpot(
    id: 'spot_2',
    name: 'Greenfield River Walk & Pet Trail',
    category: 'Walking Trail',
    address: 'Riverbanks Boulevard, Sector 4',
    latitude: 14.6300,
    longitude: 121.0850,
    distanceKm: 1.6,
    rating: 4.8,
    amenities: [
      'Paved Leash Trail (3.2 km)',
      'Benches & Hydration Points',
      'River View',
      'Evening Lighting',
    ],
    hours: 'Open 24/7 (Best at 6-9 AM / 5-8 PM)',
    iconEmoji: '🥾',
  ),
  const ActivitySpot(
    id: 'spot_3',
    name: 'Pawfee & Beans Pet-Friendly Cafe',
    category: 'Pet Cafe',
    address: '45 Katipunan Extension, Blue Ridge',
    latitude: 14.6180,
    longitude: 121.0720,
    distanceKm: 1.1,
    rating: 4.9,
    amenities: [
      'Puppuccino & Pet Treats',
      'Air-Conditioned Indoor Play Pen',
      'Outdoor Patio',
      'Pet Menu',
    ],
    hours: '8:00 AM - 10:00 PM',
    iconEmoji: '☕',
  ),
  const ActivitySpot(
    id: 'spot_4',
    name: 'Central Bark Recreation Grounds',
    category: 'Dog Park',
    address: 'Block 12 Bonifacio Parkway',
    latitude: 14.5540,
    longitude: 121.0500,
    distanceKm: 2.4,
    rating: 4.7,
    amenities: [
      'Separate Small & Large Dog Enclosures',
      'Double-Gated Entry',
      'Obstacle Ramp',
      'Wash Bay',
    ],
    hours: '6:00 AM - 8:00 PM',
    iconEmoji: '🐕',
  ),
  const ActivitySpot(
    id: 'spot_5',
    name: 'Sunset Bay Pet Beach & Lagoon',
    category: 'Dog Beach',
    address: 'Coastal Baywalk, South Boulevard',
    latitude: 14.5300,
    longitude: 120.9800,
    distanceKm: 3.8,
    rating: 4.8,
    amenities: [
      'Shallow Canine Swim Area',
      'Sandy Play Dunes',
      'Outdoor Hose Rinse',
      'Pet Life Vests Available',
    ],
    hours: 'Sunrise to Sunset',
    iconEmoji: '🏖️',
  ),
];

/// ---------------------------------------------------------------
/// Activity Page with In-App Carto Map & Walk Tracker
/// ---------------------------------------------------------------
class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage>
    with SingleTickerProviderStateMixin {
  int _viewTab =
  0; // 0: Explore & In-App Map, 1: Live Walk Tracker, 2: Upcoming Outings
  String _selectedCategory = 'All Spots';
  ActivitySpot? _selectedSpot;

  // Live walk tracking state
  bool _isWalking = false;
  int _secondsWalked = 0;
  Timer? _walkTimer;
  double _distanceWalkedKm = 0.0;
  int _stepsWalked = 0;
  final List<LatLng> _routePoints = [];
  StreamSubscription<Position>? _positionSubscription;

  @override
  void initState() {
    super.initState();
    _selectedSpot = sampleActivitySpots.first;
  }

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

    // Sync into Barkify as an Activity reminder!
    final barkActivity = BarkItem(
      kind: BarkKind.activity,
      title: 'Daily walk (${mins > 0 ? mins : 20}m)',
      pet: pet.name,
      due: now.add(const Duration(days: 1)),
      repeatDays: 1,
      notes:
      'GPS route recorded: $dist km, $_stepsWalked steps, ${calories == null ? 'add pet weight for calorie estimate' : 'about $calories kcal estimated'}.',
      lastDone: now,
    );
    appState.addBark(barkActivity);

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

      // Add to Barkify Activity reminders as requested!
      final barkActivity = BarkItem(
        kind: BarkKind.activity,
        title: r.title,
        pet: r.pet ?? pet.name,
        due: r.date,
        repeatDays: 1,
        notes: 'Scheduled in Activity tab',
      );
      appState.addBark(barkActivity);

      showToast(context, 'Activity scheduled & synced to Barkify!');
    }
  }

  Future<void> _openDirections(ActivitySpot spot) async {
    final url =
        'https://www.google.com/maps/dir/?api=1&destination=${spot.latitude},${spot.longitude}';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      showToast(context, 'Opening directions to ${spot.name}');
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
                0 => _buildMapAndPlaces(isDark),
                1 => _buildWalkTracker(appState.active, isDark),
                2 => _buildUpcomingActivities(appState.active, isDark),
                _ => _buildMapAndPlaces(isDark),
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
  Widget _buildMapAndPlaces(bool isDark) {
    final filtered = _selectedCategory == 'All Spots'
        ? sampleActivitySpots
        : sampleActivitySpots
        .where((s) => s.category == _selectedCategory)
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const NearbyPetPlacesPage(),
                ),
              ),
              icon: const Icon(Icons.travel_explore_rounded),
              label: const Text('Find real parks and trails near me'),
            ),
          ),
        ),
        // Category Pills
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (final cat in [
                'All Spots',
                'Dog Park',
                'Walking Trail',
                'Pet Cafe',
                'Dog Beach',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Text(switch (cat) {
                      'Dog Park' => '🐕',
                      'Walking Trail' => '🌲',
                      'Pet Cafe' => '☕',
                      'Dog Beach' => '🏖️',
                      _ => '📍',
                    }, style: const TextStyle(fontSize: 12)),
                    label: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _selectedCategory == cat
                            ? AppColors.ink
                            : (isDark ? Colors.white70 : AppColors.ink),
                      ),
                    ),
                    selected: _selectedCategory == cat,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = cat;
                        final inCat = cat == 'All Spots'
                            ? sampleActivitySpots
                            : sampleActivitySpots
                            .where((s) => s.category == cat)
                            .toList();
                        if (inCat.isNotEmpty) {
                          _selectedSpot = inCat.first;
                        }
                      });
                    },
                    selectedColor: AppColors.blue,
                    backgroundColor: isDark
                        ? const Color(0xFF1F2937)
                        : Colors.white,
                    side: BorderSide(
                      color: _selectedCategory == cat
                          ? AppColors.blue
                          : (isDark ? const Color(0xFF374151) : AppColors.line),
                      width: 1.2,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // In-App Map
        Expanded(
          flex: 3,
          child: Stack(
            children: [
              Positioned.fill(
                child: _ActivityCartoMapView(
                  centerLat: 14.6300,
                  centerLon: 121.0700,
                  spots: filtered,
                  selectedSpot: _selectedSpot,
                  onSelectSpot: (s) => setState(() => _selectedSpot = s),
                  isDark: isDark,
                ),
              ),

              // Map Legend
              Positioned(
                top: 10,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? const Color(0xFF1F2937) : Colors.white)
                        .withAlpha(235),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? const Color(0xFF374151) : AppColors.line,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 6),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.pets_rounded,
                        size: 14,
                        color: AppColors.goalDot,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${filtered.length} ${_selectedCategory == "All Spots" ? "Spots" : _selectedCategory} Pinned Nearby',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Floating Callout Card for Selected Spot
              if (_selectedSpot != null)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1F2937) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.goalDot, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black45,
                          blurRadius: 16,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF283344)
                                : AppColors.blueSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF3B485A)
                                  : AppColors.blue,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              _selectedSpot!.iconEmoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _selectedSpot!.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.ink,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () =>
                                        setState(() => _selectedSpot = null),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_selectedSpot!.category} · ${_selectedSpot!.distanceKm} km · ★ ${_selectedSpot!.rating}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? const Color(0xFF9CA3AF)
                                      : AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _selectedSpot!.amenities.take(3).join(' • '),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.goalDot,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () => _openDirections(_selectedSpot!),
                          icon: const Icon(Icons.navigation_rounded, size: 14),
                          label: const Text(
                            'Go',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.goalDot,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            visualDensity: VisualDensity.compact,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Spot info / cards below map
        Expanded(
          flex: 2,
          child: Container(
            color: isDark ? const Color(0xFF111827) : AppColors.sandSoft,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final spot = filtered[i];
                final isSelected = _selectedSpot?.id == spot.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1F2937) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.goalDot
                          : (isDark ? const Color(0xFF374151) : AppColors.line),
                      width: isSelected ? 2 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(isDark ? 50 : 10),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => setState(() => _selectedSpot = spot),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF283344)
                                  : AppColors.blueSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF3B485A)
                                    : AppColors.blue.withAlpha(120),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                spot.iconEmoji,
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  spot.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.white
                                        : AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF283344)
                                            : AppColors.sand,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        spot.category,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? Colors.white
                                              : AppColors.ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${spot.distanceKm} km · ★ ${spot.rating}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? const Color(0xFF9CA3AF)
                                            : AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  spot.amenities.take(3).join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.goalDot,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.directions_rounded,
                              color: AppColors.goalDot,
                              size: 24,
                            ),
                            onPressed: () => _openDirections(spot),
                            tooltip: 'Directions',
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  /// -------------------------------------------------------------
  /// TAB 1: Live Walk Tracker & Energy Burn
  /// -------------------------------------------------------------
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
              onPressed: () {
                setState(() {
                  _viewTab = 0;
                  _selectedCategory = 'Dog Park';
                  _selectedSpot = sampleActivitySpots.firstWhere(
                        (s) => s.category == 'Dog Park',
                  );
                });
              },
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
          '$label with ${pet.name}',
          EventKind.activity,
          fmtTime(context, now),
          pet: pet.name,
          custom: true,
        );
        appState.addEvent(event);

        // Sync to Barkify
        final bark = BarkItem(
          kind: BarkKind.activity,
          title: '$label with ${pet.name}',
          pet: pet.name,
          due: now.add(const Duration(days: 1)),
          repeatDays: 1,
          notes: 'Quick logged $mins minutes activity.',
          lastDone: now,
        );
        appState.addBark(bark);

        showToast(context, 'Logged $mins mins and synced to Barkify!');
      },
    );
  }

  /// -------------------------------------------------------------
  /// TAB 2: Upcoming Outings & Synced to Barkify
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
                Icons.sync_rounded,
                color: AppColors.goalDot,
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Auto-Synced to Barkify',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: isDark ? Colors.white : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'All activities and walks planned here are automatically registered in Barkify reminders.',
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
  final String name;
  final String kind;
  final LatLng point;
  final String address;
  final double distanceKm;
  const _LiveActivityPlace(
      this.name,
      this.kind,
      this.point,
      this.address,
      this.distanceKm,
      );
}

class NearbyPetPlacesPage extends StatefulWidget {
  const NearbyPetPlacesPage({super.key});
  @override
  State<NearbyPetPlacesPage> createState() => _NearbyPetPlacesPageState();
}

class _NearbyPetPlacesPageState extends State<NearbyPetPlacesPage> {
  LatLng? _center;
  List<_LiveActivityPlace> _places = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled())
        throw StateError('Turn on Location to find nearby places.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied)
        permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError(
          'Location permission is needed to find nearby places.',
        );
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 25));
      final center = LatLng(pos.latitude, pos.longitude);
      const radius = 15000;
      final query =
          '[out:json][timeout:25];(nwr["leisure"="dog_park"](around:$radius,${center.latitude},${center.longitude});nwr["leisure"="park"](around:$radius,${center.latitude},${center.longitude});nwr["highway"="trailhead"](around:$radius,${center.latitude},${center.longitude}););out center tags;';
      final response = await http
          .post(
        Uri.parse('https://overpass-api.de/api/interpreter'),
        headers: const {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {'data': query},
      )
          .timeout(const Duration(seconds: 35));
      if (response.statusCode != 200)
        throw StateError('Open map search is busy. Try again soon.');
      final parsed = <_LiveActivityPlace>[];
      for (final raw
      in (jsonDecode(response.body)['elements'] as List? ?? [])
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
            : 'Park';
        final address = [
          tags['addr:street'],
          tags['addr:city'] ?? tags['addr:town'],
        ].whereType<String>().join(', ');
        parsed.add(
          _LiveActivityPlace(
            (tags['name'] ?? kind).toString(),
            kind,
            point,
            address.isEmpty ? 'Address not listed' : address,
            distance,
          ),
        );
      }
      parsed.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      if (!mounted) return;
      setState(() {
        _center = center;
        _places = parsed;
      });
    } catch (error) {
      if (mounted)
        setState(
              () => _error = error.toString().replaceFirst('Bad state: ', ''),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nearby parks & trails')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(_error!, textAlign: TextAlign.center),
      ),
    )
        : _center == null
        ? const Center(child: Text('Location is unavailable.'))
        : _places.isEmpty
        ? const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No parks or trailheads are mapped within 15 km. OpenStreetMap coverage varies by area.',
          textAlign: TextAlign.center,
        ),
      ),
    )
        : Column(
      children: [
        Expanded(
          flex: 3,
          child: FlutterMap(
            options: MapOptions(initialCenter: _center!, initialZoom: 13),
            children: [
              TileLayer(
                urlTemplate:
                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.daily_tail',
                maxZoom: 19,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _center!,
                    width: 36,
                    height: 36,
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: Colors.blue,
                      size: 28,
                    ),
                  ),
                  for (final place in _places)
                    Marker(
                      point: place.point,
                      width: 42,
                      height: 46,
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.goalDot,
                        size: 34,
                      ),
                    ),
                ],
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap contributors',
                    onTap: () => launchUrl(
                      Uri.parse(
                        'https://www.openstreetmap.org/copyright',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: ListView.builder(
            itemCount: _places.length,
            itemBuilder: (context, index) {
              final place = _places[index];
              return ListTile(
                leading: const Icon(
                  Icons.park_outlined,
                  color: AppColors.goalDot,
                ),
                title: Text(place.name),
                subtitle: Text(
                  '${place.kind} · ${place.distanceKm.toStringAsFixed(1)} km · ${place.address}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.directions_rounded),
                  onPressed: () {
                    final url = Uri.parse(
                      'https://www.openstreetmap.org/directions?engine=fossgis_osrm_car&route=${_center!.latitude}%2C${_center!.longitude}%3B${place.point.latitude}%2C${place.point.longitude}',
                    );
                    launchUrl(url, mode: LaunchMode.externalApplication);
                  },
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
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
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
          ],
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------
/// In-App Carto Map Viewer for Activity Spots
/// ---------------------------------------------------------------
class _ActivityCartoMapView extends StatefulWidget {
  final double centerLat;
  final double centerLon;
  final List<ActivitySpot> spots;
  final ActivitySpot? selectedSpot;
  final ValueChanged<ActivitySpot> onSelectSpot;
  final bool isDark;

  const _ActivityCartoMapView({
    required this.centerLat,
    required this.centerLon,
    required this.spots,
    required this.selectedSpot,
    required this.onSelectSpot,
    required this.isDark,
  });

  @override
  State<_ActivityCartoMapView> createState() => _ActivityCartoMapViewState();
}

class _ActivityCartoMapViewState extends State<_ActivityCartoMapView> {
  double _zoom = 14.0;
  Offset _panOffset = Offset.zero;

  @override
  void didUpdateWidget(_ActivityCartoMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedSpot != null &&
        widget.selectedSpot != oldWidget.selectedSpot) {
      final zInt = _zoom.round();
      final targetPt = _latLonToPoint(
        widget.selectedSpot!.latitude,
        widget.selectedSpot!.longitude,
        zInt,
      );
      final centerPt = _latLonToPoint(widget.centerLat, widget.centerLon, zInt);
      setState(() {
        _panOffset = -(targetPt - centerPt);
        _zoom = 14.5;
      });
    } else if (widget.spots != oldWidget.spots && widget.spots.isNotEmpty) {
      final avgLat =
          widget.spots.map((s) => s.latitude).reduce((a, b) => a + b) /
              widget.spots.length;
      final avgLon =
          widget.spots.map((s) => s.longitude).reduce((a, b) => a + b) /
              widget.spots.length;
      final zInt = _zoom.round();
      final targetPt = _latLonToPoint(avgLat, avgLon, zInt);
      final centerPt = _latLonToPoint(widget.centerLat, widget.centerLon, zInt);
      setState(() {
        _panOffset = -(targetPt - centerPt);
      });
    }
  }

  void _zoomIn() => setState(() => _zoom = (_zoom + 0.5).clamp(11.0, 17.0));
  void _zoomOut() => setState(() => _zoom = (_zoom - 0.5).clamp(11.0, 17.0));
  void _recenter() => setState(() {
    _panOffset = Offset.zero;
    _zoom = 14.0;
  });

  Offset _latLonToPoint(double lat, double lon, int z) {
    final n = math.pow(2.0, z).toDouble();
    final x = (lon + 180.0) / 360.0 * n * 256.0;
    final latRad = lat * math.pi / 180.0;
    final y =
        (1.0 -
            (math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi)) /
            2.0 *
            n *
            256.0;
    return Offset(x, y);
  }

  @override
  Widget build(BuildContext context) {
    final zInt = _zoom.round();
    const apiKey = 'cb1_4ta4_1_9f7743da3df55c5c06fbab74';

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final screenHeight = constraints.maxHeight;
        final screenCenter = Offset(screenWidth / 2, screenHeight / 2);
        final centerPoint = _latLonToPoint(
          widget.centerLat,
          widget.centerLon,
          zInt,
        );

        final minTileX =
        ((centerPoint.dx - screenCenter.dx - _panOffset.dx) / 256.0)
            .floor();
        final maxTileX =
        ((centerPoint.dx + screenCenter.dx - _panOffset.dx) / 256.0).ceil();
        final minTileY =
        ((centerPoint.dy - screenCenter.dy - _panOffset.dy) / 256.0)
            .floor();
        final maxTileY =
        ((centerPoint.dy + screenCenter.dy - _panOffset.dy) / 256.0).ceil();

        return GestureDetector(
          onPanUpdate: (d) => setState(() => _panOffset += d.delta),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                color: widget.isDark
                    ? const Color(0xFF161B22)
                    : const Color(0xFFE8ECEF),
              ),

              // Carto Map raster tiles with user's authorized API key
              for (int tx = minTileX; tx <= maxTileX; tx++)
                for (int ty = minTileY; ty <= maxTileY; ty++)
                  Positioned(
                    left:
                    screenCenter.dx +
                        _panOffset.dx +
                        (tx * 256.0) -
                        centerPoint.dx,
                    top:
                    screenCenter.dy +
                        _panOffset.dy +
                        (ty * 256.0) -
                        centerPoint.dy,
                    width: 256,
                    height: 256,
                    child: Image.network(
                      widget.isDark
                          ? 'https://basemaps.cartocdn.com/rastertiles/dark_all/$zInt/$tx/$ty.png?key=$apiKey'
                          : 'https://basemaps.cartocdn.com/rastertiles/voyager/$zInt/$tx/$ty.png?key=$apiKey',
                      fit: BoxFit.cover,
                      headers: const {'User-Agent': 'DailyTail-PetApp/1.0'},
                      errorBuilder: (_, __, ___) => Container(
                        decoration: BoxDecoration(
                          color: widget.isDark
                              ? const Color(0xFF1A212B)
                              : const Color(0xFFEFF3F6),
                          border: Border.all(
                            color: widget.isDark
                                ? Colors.white10
                                : Colors.black12,
                            width: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),

              // Pinned spots
              for (final spot in widget.spots) ...[
                    () {
                  final spotPt = _latLonToPoint(
                    spot.latitude,
                    spot.longitude,
                    zInt,
                  );
                  final pinX =
                      screenCenter.dx +
                          _panOffset.dx +
                          spotPt.dx -
                          centerPoint.dx;
                  final pinY =
                      screenCenter.dy +
                          _panOffset.dy +
                          spotPt.dy -
                          centerPoint.dy;
                  final isSelected = widget.selectedSpot?.id == spot.id;

                  return Positioned(
                    left: pinX - 22,
                    top: pinY - 44,
                    child: GestureDetector(
                      onTap: () => widget.onSelectSpot(spot),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.ink : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 4),
                              ],
                            ),
                            child: Text(
                              spot.iconEmoji,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          Icon(
                            Icons.location_on_rounded,
                            size: isSelected ? 38 : 30,
                            color: isSelected
                                ? AppColors.alertDot
                                : AppColors.goalDot,
                          ),
                        ],
                      ),
                    ),
                  );
                }(),
              ],

              // Controls
              Positioned(
                right: 12,
                top: 12,
                child: Column(
                  children: [
                    _ctrlBtn(Icons.add_rounded, _zoomIn, widget.isDark),
                    const SizedBox(height: 6),
                    _ctrlBtn(Icons.remove_rounded, _zoomOut, widget.isDark),
                    const SizedBox(height: 6),
                    _ctrlBtn(
                      Icons.my_location_rounded,
                      _recenter,
                      widget.isDark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _ctrlBtn(IconData icon, VoidCallback onTap, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2632) : Colors.white,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      child: IconButton(
        icon: Icon(icon, size: 18),
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
      ),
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
              child: const Text('Save & Sync to Barkify'),
            ),
          ),
        ],
      ),
    );
  }
}