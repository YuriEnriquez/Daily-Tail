import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

const _baseUrl = String.fromEnvironment('CLOUDFLARE_PROFILE_API',
    defaultValue: 'https://daily-tail-profile-api.daily-tail-profile-api.workers.dev');

class UserDataApi {
  final http.Client _client;
  UserDataApi({http.Client? client}) : _client = client ?? http.Client();

  Uri _uri() => Uri.parse('${_baseUrl.replaceFirst(RegExp(r'/$'), '')}/api/data');

  Future<Map<String, dynamic>> load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to load your saved data.');
    final response = await _client.get(_uri(), headers: {
      'Authorization': 'Bearer ${await user.getIdToken()}',
    }).timeout(const Duration(seconds: 20));
    return _parse(response);
  }

  Future<void> save(Map<String, dynamic> data) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to save your data.');
    final response = await _client.put(_uri(), headers: {
      'Authorization': 'Bearer ${await user.getIdToken()}',
      'Content-Type': 'application/json',
    }, body: jsonEncode(data)).timeout(const Duration(seconds: 30));
    _parse(response);
  }

  Map<String, dynamic> _parse(http.Response response) {
    final body = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 404) {
        throw StateError(
          'The Cloudflare Worker update is not deployed yet. The /api/data route is missing; apply the D1 migration and deploy the Worker.',
        );
      }
      throw StateError(body is Map ? '${body['error'] ?? 'Could not sync account data.'}' : 'Could not sync account data.');
    }
    if (body is! Map<String, dynamic>) throw StateError('Invalid account data response.');
    return body;
  }
}

String? bytesToBase64(Uint8List? bytes) => bytes == null ? null : base64Encode(bytes);
Uint8List? bytesFromBase64(dynamic value) => value is String && value.isNotEmpty ? base64Decode(value) : null;
