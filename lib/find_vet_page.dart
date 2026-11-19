import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';
import 'navigation_launcher.dart';
import 'nearby_places_api.dart';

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
  int _mode = 0;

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
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _clinics.addAll(clinics);
        _selected = clinics.isEmpty ? null : clinics.first;
        if (clinics.isEmpty) {
          _error = 'No custom vet listings were found within 15 km.';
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

  List<VetClinic> get _visibleClinics {
    final query = _search.text.trim().toLowerCase();
    return _clinics
        .where(
          (clinic) =>
              query.isEmpty ||
              clinic.name.toLowerCase().contains(query) ||
              clinic.address.toLowerCase().contains(query),
        )
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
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
        await launchUrl(uri, mode: LaunchMode.externalApplication))
      return;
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

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final clinics = _visibleClinics;
    return Scaffold(
      appBar: tailAppBar('Find Vet'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search nearby vets',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: dark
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
                        onPressed: _loading ? null : _findNearby,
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
                          _loading ? 'Finding vets…' : 'Find vets within 15 km',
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
                      onSelectionChanged: (value) =>
                          setState(() => _mode = value.first),
                      showSelectedIcon: false,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
          Expanded(
            child: _mode == 0 ? _buildMap(clinics, dark) : _buildList(clinics),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(List<VetClinic> clinics, bool dark) {
    if (_position == null)
      return _emptyState('Tap “Find vets within 15 km” to use your location.');
    final center = _position!;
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
            for (final clinic in clinics)
              Marker(
                point: LatLng(clinic.latitude, clinic.longitude),
                width: 48,
                height: 52,
                child: GestureDetector(
                  onTap: () => _select(clinic),
                  child: Icon(
                    Icons.location_on_rounded,
                    color: _selected?.id == clinic.id
                        ? AppColors.alertDot
                        : AppColors.goalDot,
                    size: _selected?.id == clinic.id ? 42 : 34,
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
        if (_selected != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 190),
                child: SingleChildScrollView(
                  child: _VetCard(
                    clinic: _selected!,
                    onCall: () => _call(_selected!),
                    onWebsite: () => _openWebsite(_selected!),
                  onDirections: () => _directions(_selected!),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildList(List<VetClinic> clinics) {
    if (clinics.isEmpty)
      return _emptyState(_error ?? 'Find nearby vets to see matching clinics.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 16),
      children: [
        for (final clinic in clinics)
          _VetCard(
            clinic: clinic,
            onCall: () => _call(clinic),
            onWebsite: () => _openWebsite(clinic),
            onDirections: () => _directions(clinic),
          ),
      ],
    );
  }

  Widget _emptyState(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.location_searching_rounded,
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
  const _VetCard({
    required this.clinic,
    required this.onCall,
    required this.onWebsite,
    required this.onDirections,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            clinic.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          if (clinic.emergencyVet) ...[
            const SizedBox(height: 5),
            const Chip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(Icons.emergency_rounded, size: 17),
              label: Text('Emergency veterinary service'),
            ),
          ],
          const SizedBox(height: 5),
          Text(
            '${clinic.distanceKm.toStringAsFixed(1)} km away · ${clinic.address}',
            style: const TextStyle(color: AppColors.muted),
          ),
          if (clinic.phone != null) ...[
            const SizedBox(height: 6),
            Text(
              clinic.phone!,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
          if (clinic.openingHours != null) ...[
            const SizedBox(height: 5),
            Text(
              'Hours: ${clinic.openingHours}',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                onPressed: onDirections,
                icon: const Icon(Icons.directions_rounded),
                label: const Text('Directions'),
              ),
              if (clinic.phone != null)
                OutlinedButton.icon(
                  onPressed: onCall,
                  icon: const Icon(Icons.call_rounded),
                  label: const Text('Call'),
                ),
              if (clinic.website != null)
                OutlinedButton.icon(
                  onPressed: onWebsite,
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Website'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
