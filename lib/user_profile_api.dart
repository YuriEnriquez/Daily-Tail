import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

const _workerBaseUrl = String.fromEnvironment(
  'CLOUDFLARE_PROFILE_API',
  defaultValue: 'https://daily-tail-profile-api.daily-tail-profile-api.workers.dev',
);

class UserProfileRecord {
  final String displayName;
  final String email;
  final String? photoUrl;
  final String? photoData;

  const UserProfileRecord({
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.photoData,
  });

  factory UserProfileRecord.fromJson(Map<String, dynamic> json) => UserProfileRecord(
        displayName: json['display_name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        photoUrl: json['photo_url'] as String?,
        photoData: json['photo_data'] as String?,
      );
}

class UserProfileApi {
  final http.Client _client;

  UserProfileApi({http.Client? client}) : _client = client ?? http.Client();

  Uri _uri(String path) {
    if (_workerBaseUrl.isEmpty) {
      throw const UserProfileApiException(
        'Cloudflare profile API is not configured for this build.',
      );
    }
    final base = _workerBaseUrl.endsWith('/')
        ? _workerBaseUrl.substring(0, _workerBaseUrl.length - 1)
        : _workerBaseUrl;
    return Uri.parse('$base$path');
  }

  Future<UserProfileRecord> load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const UserProfileApiException('Sign in to load your profile.');
    final response = await _client.get(
      _uri('/api/profile'),
      headers: {'Authorization': 'Bearer ${await user.getIdToken()}'},
    ).timeout(const Duration(seconds: 15));
    return _parse(response);
  }

  Future<UserProfileRecord> saveName(String displayName, {String? photoData}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const UserProfileApiException('Sign in to save your profile.');
    final response = await _client.put(
      _uri('/api/profile'),
      headers: {
        'Authorization': 'Bearer ${await user.getIdToken()}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'displayName': displayName, if (photoData != null) 'photoData': photoData}),
    ).timeout(const Duration(seconds: 15));
    return _parse(response);
  }

  Future<bool> checkConnection() async {
    final response = await _client
        .get(_uri('/api/health'))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return false;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['ok'] == true && data['database'] == 'connected';
  }

  UserProfileRecord _parse(http.Response response) {
    final body = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map<String, dynamic>
          ? body['error'] as String? ?? 'Profile request failed.'
          : 'Profile request failed.';
      throw UserProfileApiException(message, statusCode: response.statusCode);
    }
    if (body is! Map<String, dynamic>) {
      throw const UserProfileApiException('The profile service returned an invalid response.');
    }
    return UserProfileRecord.fromJson(body);
  }
}

class UserProfileApiException implements Exception {
  final String message;
  final int? statusCode;

  const UserProfileApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
