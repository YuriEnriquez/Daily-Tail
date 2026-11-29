import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';
import 'navigation_launcher.dart';
import 'nearby_places_api.dart';
import 'carto_config.dart';

class VetClinic {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final String? phone;
  final String? website;
  final String? openingHours;
  final bool emergencyVet;

  const VetClinic({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    this.phone,
    this.website,
    this.openingHours,
    this.emergencyVet = false,
  });
}

class _VetCategoryMeta {
  final String key;
  final String label;
  final IconData icon;
  final Color color;
  const _VetCategoryMeta(this.key, this.label, this.icon, this.color);
}

class FindVetPage extends StatefulWidget {
  const FindVetPage({super.key});

  @override
  State<FindVetPage> createState() => _FindVetPageState();
}

class _FindVetPageState extends State<FindVetPage> {
  final _search = TextEditingController();
  final _mapController = MapController();
  final _placesApi = NearbyPlacesApi();
  final List<VetClinic> _clinics = [];
  LatLng? _position;
  VetClinic? _selected;
  bool _loading = false;
  String? _error;
  int _section = 0; // 0: Vet Clinics, 1: Emergency Vet
  int _mode = 0; // 0: Map, 1: List
  String _categoryFilter = 'all';

  static const _vetCategories = <_VetCategoryMeta>[
    _VetCategoryMeta('all', 'All', Icons.local_hospital_rounded, Color(0xFF0284C7)),
    _VetCategoryMeta('general', 'General Care', Icons.medical_services_rounded, Color(0xFF0F766E)),
    _VetCategoryMeta('nearby_5km', 'Under 5 km', Icons.near_me_rounded, Color(0xFF6366F1)),
    _VetCategoryMeta('with_phone', 'With Phone', Icons.call_rounded, Color(0xFF2E7D32)),
  ];

  static const _emergencyColor = Color(0xFFDC2626);
  static const _clinicColor = Color(0xFF0284C7);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _findNearby();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _mapController.dispose();
    _placesApi.close();
    super.dispose();
  }

  Future<Position> _getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError(
        'Turn on Location in your phone settings, then try again.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied) {
      throw StateError('Location permission is needed to find vets nearby.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    ).timeout(
      const Duration(seconds: 25),
      onTimeout: () => throw StateError(
        'Your location is taking too long to respond. Turn on precise location or try again outdoors.',
      ),
    );
  }

  Future<void> _findNearby() async {
    setState(() {
      _loading = true;
      _error = null;
      _clinics.clear();
      _selected = null;
    });
    try {
      final position = await _getPosition();
      final center = LatLng(position.latitude, position.longitude);
      if (mounted) setState(() => _position = center);
      final saved = await _placesApi.loadCustomVets(
        latitude: center.latitude,
        longitude: center.longitude,
      );
      final clinics = saved
          .map(
            (place) => VetClinic(
              id: place.id,
              name: place.name,
              address: place.address.isEmpty ? 'Address not listed' : place.address,
              latitude: place.latitude,
              longitude: place.longitude,
              distanceKm: place.distanceKm,
              phone: place.phone,
              website: place.website,
              openingHours: place.openingHours,
              emergencyVet: place.emergencyVet,
            ),
          )
          .toList()
        ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      if (!mounted) return;
      setState(() {
        _clinics.addAll(clinics);
        final visible = _visibleClinics;
        _selected = visible.isEmpty ? null : visible.first;
        if (clinics.isEmpty) {
          _error = 'No vet clinics were found within 15 km.';
        }
      });
    } catch (error) {
      if (mounted) {
        final message = error is TimeoutException
            ? 'The vet list took too long to load. Check your connection and try again.'
            : error.toString().replaceFirst('Bad state: ', '');
        setState(() => _error = message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<VetClinic> get _emergencyClinics =>
      _clinics.where((c) => c.emergencyVet).toList()
        ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

  List<VetClinic> get _sectionClinics =>
      _section == 1 ? _emergencyClinics : _clinics;

  List<VetClinic> get _visibleClinics {
    final query = _search.text.trim().toLowerCase();
    return _sectionClinics.where((clinic) {
      final matchesCategory = switch (_categoryFilter) {
        'general' => !clinic.emergencyVet,
        'nearby_5km' => clinic.distanceKm <= 5.0,
        'with_phone' =>
          clinic.phone != null && clinic.phone!.trim().isNotEmpty,
        _ => true,
      };
      final matchesQuery = query.isEmpty ||
          clinic.name.toLowerCase().contains(query) ||
          clinic.address.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  }

  int _countForVetCategory(String key) {
    return switch (key) {
      'general' => _sectionClinics.where((c) => !c.emergencyVet).length,
      'nearby_5km' => _sectionClinics.where((c) => c.distanceKm <= 5.0).length,
      'with_phone' => _sectionClinics
          .where((c) => c.phone != null && c.phone!.trim().isNotEmpty)
          .length,
      _ => _sectionClinics.length,
    };
  }

  Future<void> _call(VetClinic clinic) async {
    final phone = clinic.phone;
    if (phone == null) return;
    final uri = Uri(
      scheme: 'tel',
      path: phone.replaceAll(RegExp(r'[^\d+]'), ''),
    );
    if (!await launchUrl(uri) && mounted) {
      showToast(context, 'Could not open the phone app.');
    }
  }

  Future<void> _openWebsite(VetClinic clinic) async {
    if (clinic.website == null) return;
    final raw = clinic.website!.startsWith('http')
        ? clinic.website!
        : 'https://${clinic.website}';
    final uri = Uri.tryParse(raw);
    if (uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (mounted) showToast(context, 'Could not open this website.');
  }

  Future<void> _directions(VetClinic clinic) async {
    final origin = _position;
    await showNavigationChoices(
      context: context,
      latitude: clinic.latitude,
      longitude: clinic.longitude,
      originLatitude: origin?.latitude,
      originLongitude: origin?.longitude,
    );
  }

  void _select(VetClinic clinic) {
    setState(() => _selected = clinic);
    _mapController.move(LatLng(clinic.latitude, clinic.longitude), 15);
  }

  void _switchSection(int section) {
    setState(() {
      _section = section;
      if (section == 1 && _categoryFilter == 'general') {
        _categoryFilter = 'all';
      }
      final visible = _visibleClinics;
      _selected = visible.isEmpty ? null : visible.first;
    });
    if (_selected != null && _mode == 0 && _position != null) {
      _mapController.move(
        LatLng(_selected!.latitude, _selected!.longitude),
        13.5,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final clinics = _visibleClinics;
    final emergencyCount = _emergencyClinics.length;
    final cardSurface = dark ? const Color(0xFF1A222D) : Colors.white;
    final headerBorder = dark ? const Color(0xFF2A3444) : AppColors.line;
    final categories = _section == 1
        ? _vetCategories.where((c) => c.key != 'general').toList()
        : _vetCategories;

    return Scaffold(
      appBar: tailAppBar('Find Vet'),
      body: Column(
        children: [
          // Top Separate Section Switcher: Vet Clinics vs Emergency Vet
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: cardSurface,
              border: Border(bottom: BorderSide(color: headerBorder)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF242E3B) : AppColors.sandSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _sectionTabButton(
                          label: 'Vet Clinics',
                          icon: Icons.local_hospital_rounded,
                          count: _clinics.length,
                          selected: _section == 0,
                          accent: _clinicColor,
                          dark: dark,
                          onTap: () => _switchSection(0),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _sectionTabButton(
                          label: 'Emergency Vet',
                          icon: Icons.emergency_rounded,
                          count: emergencyCount,
                          selected: _section == 1,
                          accent: _emergencyColor,
                          dark: dark,
                          onTap: () => _switchSection(1),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Search + Refresh + Map/List Switch
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: _section == 1
                              ? 'Search emergency vet clinics…'
                              : 'Search nearby vet clinics…',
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
                          fillColor: dark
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
                        onPressed: _loading ? null : _findNearby,
                        style: FilledButton.styleFrom(
                          backgroundColor: dark
                              ? const Color(0xFF242E3B)
                              : AppColors.blueSoft,
                          foregroundColor: dark ? Colors.white : AppColors.ink,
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
                        color: dark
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
                            dark: dark,
                            onTap: () => setState(() => _mode = 0),
                          ),
                          _modePill(
                            icon: Icons.format_list_bulleted_rounded,
                            selected: _mode == 1,
                            dark: dark,
                            onTap: () => setState(() => _mode = 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Category Pills matching Places & Map
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final meta in categories)
                        _buildCategoryPill(meta, dark),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Dedicated Emergency Care Banner when in Emergency Vet section
          if (_section == 1) _buildEmergencyBanner(dark),

          if (_error != null)
            Container(
              width: double.infinity,
              color: dark ? const Color(0xFF1A222D) : AppColors.sandSoft,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            ),
          Expanded(
            child: _mode == 0 ? _buildMap(clinics, dark) : _buildList(clinics),
          ),
        ],
      ),
    );
  }

  Widget _sectionTabButton({
    required String label,
    required IconData icon,
    required int count,
    required bool selected,
    required Color accent,
    required bool dark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? (dark ? accent.withAlpha(45) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? accent.withAlpha(160) : Colors.transparent,
          ),
          boxShadow: selected && !dark
              ? [
                  BoxShadow(
                    color: Colors.black.withAlpha(12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? accent : (dark ? Colors.white60 : AppColors.muted),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? (dark ? Colors.white : accent)
                      : (dark ? Colors.white70 : AppColors.muted),
                ),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? accent : accent.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : accent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _modePill({
    required IconData icon,
    required bool selected,
    required bool dark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (dark ? AppColors.blue : AppColors.ink)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          icon,
          size: 18,
          color: selected
              ? (dark ? AppColors.ink : Colors.white)
              : (dark ? const Color(0xFF94A3B8) : AppColors.muted),
        ),
      ),
    );
  }

  Widget _buildCategoryPill(_VetCategoryMeta meta, bool dark) {
    final selected = _categoryFilter == meta.key;
    final count = _countForVetCategory(meta.key);
    final accent = _section == 1 && meta.key == 'all' ? _emergencyColor : meta.color;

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
                : (dark ? const Color(0xFF242E3B) : AppColors.sandSoft),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? accent
                  : (dark ? const Color(0xFF334152) : AppColors.line),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                meta.icon,
                size: 15,
                color: selected ? Colors.white : accent,
              ),
              const SizedBox(width: 6),
              Text(
                meta.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? Colors.white
                      : (dark ? Colors.white : AppColors.ink),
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
                      color: selected ? Colors.white : accent,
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

  Widget _buildEmergencyBanner(bool dark) {
    final nearest = _emergencyClinics.isEmpty ? null : _emergencyClinics.first;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2B171B) : const Color(0xFFFEF2F2),
        border: Border(
          bottom: BorderSide(
            color: _emergencyColor.withAlpha(dark ? 90 : 45),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _emergencyColor.withAlpha(32),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.emergency_rounded,
              color: _emergencyColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Emergency & Urgent Veterinary Care',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: dark ? Colors.white : const Color(0xFF991B1B),
                  ),
                ),
                Text(
                  nearest == null
                      ? 'Showing clinics with emergency services within 15 km'
                      : 'Nearest: ${nearest.name} (${nearest.distanceKm.toStringAsFixed(1)} km)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
          ),
          if (nearest?.phone != null) ...[
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _call(nearest!),
              icon: const Icon(Icons.call_rounded, size: 15),
              label: const Text(
                'Call',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _emergencyColor,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMap(List<VetClinic> clinics, bool dark) {
    if (_position == null) {
      return _emptyState('Tap the location button above to find vets nearby.');
    }
    final center = _position!;
    final activeSelected = clinics.any((c) => c.id == _selected?.id)
        ? _selected
        : (clinics.isEmpty ? null : clinics.first);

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
            for (final clinic in clinics)
              Marker(
                point: LatLng(clinic.latitude, clinic.longitude),
                width: activeSelected?.id == clinic.id ? 48 : 38,
                height: activeSelected?.id == clinic.id ? 48 : 38,
                child: GestureDetector(
                  onTap: () => _select(clinic),
                  child: Builder(
                    builder: (context) {
                      final isSel = activeSelected?.id == clinic.id;
                      final baseColor = clinic.emergencyVet
                          ? _emergencyColor
                          : _clinicColor;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: isSel ? AppColors.ink : baseColor,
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
                          clinic.emergencyVet
                              ? Icons.emergency_rounded
                              : Icons.local_hospital_rounded,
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
              color: dark ? const Color(0xFF1F222A) : Colors.white,
              elevation: 3,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Re-center map',
                onPressed: () => _mapController.move(center, 13.5),
                icon: Icon(
                  Icons.my_location_rounded,
                  color: dark ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
        if (activeSelected != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 205),
                child: SingleChildScrollView(
                  child: _VetCard(
                    clinic: activeSelected,
                    onCall: () => _call(activeSelected),
                    onWebsite: () => _openWebsite(activeSelected),
                    onDirections: () => _directions(activeSelected),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildList(List<VetClinic> clinics) {
    if (clinics.isEmpty) {
      return _emptyState(
        _error ??
            (_section == 1
                ? 'No emergency veterinary clinics found within 15 km.'
                : 'No veterinary clinics match your filter.'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      itemCount: clinics.length,
      itemBuilder: (context, index) {
        final clinic = clinics[index];
        return _VetCard(
          clinic: clinic,
          onTap: () {
            setState(() => _mode = 0);
            _select(clinic);
          },
          onCall: () => _call(clinic),
          onWebsite: () => _openWebsite(clinic),
          onDirections: () => _directions(clinic),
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
          Icon(
            _section == 1
                ? Icons.emergency_outlined
                : Icons.location_searching_rounded,
            size: 44,
            color: AppColors.muted,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _VetCard extends StatelessWidget {
  final VetClinic clinic;
  final VoidCallback onCall;
  final VoidCallback onWebsite;
  final VoidCallback onDirections;
  final VoidCallback? onTap;

  const _VetCard({
    required this.clinic,
    required this.onCall,
    required this.onWebsite,
    required this.onDirections,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B222C) : Colors.white;
    final border = clinic.emergencyVet
        ? const Color(0xFFDC2626).withAlpha(isDark ? 110 : 60)
        : (isDark ? const Color(0xFF2B3444) : AppColors.line);
    final textFg = isDark ? Colors.white : AppColors.ink;
    final mutedFg = isDark ? const Color(0xFF94A3B8) : AppColors.muted;
    final accentColor = clinic.emergencyVet
        ? const Color(0xFFDC2626)
        : const Color(0xFF0284C7);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: clinic.emergencyVet ? 1.4 : 1),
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
                      color: accentColor.withAlpha(30),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      clinic.emergencyVet
                          ? Icons.emergency_rounded
                          : Icons.local_hospital_rounded,
                      color: accentColor,
                      size: 22,
                    ),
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
                                clinic.name,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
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
                                '${clinic.distanceKm.toStringAsFixed(1)} km',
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
                            color: accentColor.withAlpha(24),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            clinic.emergencyVet
                                ? 'Emergency Veterinary Service'
                                : 'Veterinary Clinic',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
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
                      clinic.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: mutedFg, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              if (clinic.phone != null && clinic.phone!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.phone_outlined, size: 14, color: mutedFg),
                    const SizedBox(width: 5),
                    Text(
                      clinic.phone!,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        color: textFg,
                      ),
                    ),
                  ],
                ),
              ],
              if (clinic.openingHours != null &&
                  clinic.openingHours!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: mutedFg),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        clinic.openingHours!,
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
                    onPressed: onDirections,
                    icon: const Icon(Icons.directions_rounded, size: 16),
                    label: const Text(
                      'Directions',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: accentColor.withAlpha(28),
                      foregroundColor: accentColor,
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
                  if (clinic.phone != null && clinic.phone!.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: onCall,
                      icon: const Icon(Icons.call_rounded, size: 15),
                      label: const Text(
                        'Call',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textFg,
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF334152)
                              : AppColors.line,
                        ),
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
                  if (clinic.website != null &&
                      clinic.website!.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: onWebsite,
                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                      label: const Text(
                        'Website',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textFg,
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF334152)
                              : AppColors.line,
                        ),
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
