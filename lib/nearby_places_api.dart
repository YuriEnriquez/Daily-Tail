import 'dart:convert';

import 'package:http/http.dart' as http;

const _nearbyApiBaseUrl = String.fromEnvironment(
  'CLOUDFLARE_PROFILE_API',
  defaultValue:
      'https://daily-tail-profile-api.daily-tail-profile-api.workers.dev',
);

class CachedNearbyPlace {
  final String id;
  final String source;
  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final String address;
  final String? phone;
  final String? website;
  final String? openingHours;
  final String osmUrl;
  final String updatedAt;
  final double distanceKm;
  final bool emergencyVet;

  const CachedNearbyPlace({
    required this.id,
    required this.source,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.phone,
    required this.website,
    required this.openingHours,
    required this.osmUrl,
    required this.updatedAt,
    required this.distanceKm,
    this.emergencyVet = false,
  });

  factory CachedNearbyPlace.fromJson(Map<String, dynamic> json) =>
      CachedNearbyPlace(
        id: json['id'] as String? ?? '',
        source: json['source'] as String? ?? 'openstreetmap',
        name: json['name'] as String? ?? 'Nearby place',
        category: json['category'] as String? ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        address: json['address'] as String? ?? '',
        phone: json['phone'] as String?,
        website: json['website'] as String?,
        openingHours: json['openingHours'] as String?,
        osmUrl: json['osmUrl'] as String? ?? '',
        updatedAt: json['updatedAt'] as String? ?? '',
        distanceKm: ((json['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000,
        emergencyVet: json['emergencyVet'] == true || json['emergencyVet'] == 1,
      );
}

class NearbyPlacesApi {
  final http.Client _client;
  NearbyPlacesApi({http.Client? client}) : _client = client ?? http.Client();

  Future<List<CachedNearbyPlace>> load({
    required double latitude,
    required double longitude,
    List<String> categories = const [],
  }) async {
    final uri =
        Uri.parse(
          '${_nearbyApiBaseUrl.replaceFirst(RegExp(r'/$'), '')}/api/places',
        ).replace(
          queryParameters: {
            'lat': latitude.toString(),
            'lon': longitude.toString(),
            'radius': '15000',
            if (categories.isNotEmpty) 'categories': categories.join(','),
          },
        );
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Saved nearby places are unavailable.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['places'] is! List) {
      throw const FormatException('Invalid saved places response.');
    }
    return (decoded['places'] as List)
        .whereType<Map<String, dynamic>>()
        .map(CachedNearbyPlace.fromJson)
        .toList();
  }

  Future<List<CachedNearbyPlace>> loadCustomVets({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse(
      '${_nearbyApiBaseUrl.replaceFirst(RegExp(r'/$'), '')}/api/vets',
    ).replace(queryParameters: {
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'radius': '15000',
    });
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Custom vet listings are unavailable.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['places'] is! List) {
      throw const FormatException('Invalid custom vet response.');
    }
    return (decoded['places'] as List)
        .whereType<Map<String, dynamic>>()
        .map(CachedNearbyPlace.fromJson)
        .toList();
  }

  Future<List<CachedNearbyPlace>> loadCustomActivityPlaces({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse(
      '${_nearbyApiBaseUrl.replaceFirst(RegExp(r'/$'), '')}/api/activity-places',
    ).replace(queryParameters: {
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'radius': '15000',
    });
    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Custom activity places are unavailable.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['places'] is! List) {
      throw const FormatException('Invalid custom activity places response.');
    }
    return (decoded['places'] as List)
        .whereType<Map<String, dynamic>>()
        .map(CachedNearbyPlace.fromJson)
        .toList();
  }

  void close() => _client.close();
}
