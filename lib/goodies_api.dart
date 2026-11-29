import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

const _goodiesApiBaseUrl = String.fromEnvironment(
  'CLOUDFLARE_PROFILE_API',
  defaultValue:
      'https://daily-tail-profile-api.daily-tail-profile-api.workers.dev',
);

class GoodiesCatalogResult {
  final List<Map<String, dynamic>> shops;
  final List<Map<String, dynamic>> products;

  const GoodiesCatalogResult({
    required this.shops,
    required this.products,
  });
}

class GoodiesApi {
  final http.Client _client;
  GoodiesApi({http.Client? client}) : _client = client ?? http.Client();

  String get _root => _goodiesApiBaseUrl.replaceFirst(RegExp(r'/$'), '');

  Future<GoodiesCatalogResult> loadCatalog() async {
    final uri = Uri.parse('$_root/api/goodies/products');
    final response = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Goodies catalog is unavailable.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['products'] is! List) {
      throw const FormatException('Invalid Goodies catalog response.');
    }
    final shops = (decoded['shops'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final products = (decoded['products'] as List)
        .whereType<Map<String, dynamic>>()
        .toList();
    return GoodiesCatalogResult(shops: shops, products: products);
  }

  Future<List<Map<String, dynamic>>> loadProducts() async {
    final catalog = await loadCatalog();
    return catalog.products;
  }

  Future<Map<String, dynamic>> submitReview({
    required String productId,
    required String reviewerName,
    required String petInfo,
    required double rating,
    required String comment,
    List<String> tags = const [],
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to post a product review.');
    }
    final uri = Uri.parse('$_root/api/goodies/reviews');
    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer ${await user.getIdToken()}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'productId': productId,
            'reviewerName': reviewerName,
            'petInfo': petInfo,
            'rating': rating,
            'comment': comment,
            'tags': tags,
          }),
        )
        .timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        decoded is Map
            ? '${decoded['error'] ?? 'Could not post review.'}'
            : 'Could not post review.',
      );
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['review'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid review response.');
    }
    return Map<String, dynamic>.from(decoded['review'] as Map);
  }

  Future<List<Map<String, dynamic>>> loadMessages() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const [];
    final uri = Uri.parse('$_root/api/goodies/messages');
    final response = await _client
        .get(
          uri,
          headers: {
            'Authorization': 'Bearer ${await user.getIdToken()}',
          },
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Could not load messages.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['messages'] is! List) {
      throw const FormatException('Invalid messages response.');
    }
    return (decoded['messages'] as List)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  Future<Map<String, dynamic>> sendMessage({
    required String shopId,
    required String text,
    String? productId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to message this shop.');
    }
    final uri = Uri.parse('$_root/api/goodies/messages');
    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer ${await user.getIdToken()}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'shopId': shopId,
            'text': text,
            'productId': productId,
          }),
        )
        .timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        decoded is Map
            ? '${decoded['error'] ?? 'Could not send message.'}'
            : 'Could not send message.',
      );
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['message'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid message response.');
    }
    return Map<String, dynamic>.from(decoded['message'] as Map);
  }

  Future<void> submitOrder({
    required String orderId,
    required String sellerName,
    required String shopId,
    required double subtotal,
    required double shippingFee,
    required double discount,
    required double totalAmount,
    required String paymentMethod,
    required String deliveryAddress,
    required String buyerName,
    required String trackingNumber,
    required List<Map<String, dynamic>> items,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final uri = Uri.parse('$_root/api/goodies/orders');
    await _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer ${await user.getIdToken()}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'orderId': orderId,
            'sellerName': sellerName,
            'shopId': shopId,
            'subtotal': subtotal,
            'shippingFee': shippingFee,
            'discount': discount,
            'totalAmount': totalAmount,
            'paymentMethod': paymentMethod,
            'deliveryAddress': deliveryAddress,
            'buyerName': buyerName,
            'trackingNumber': trackingNumber,
            'items': items,
          }),
        )
        .timeout(const Duration(seconds: 10));
  }

  Future<void> submitSellerApplication({
    required String applicationId,
    required String shopName,
    required String ownerName,
    required String phone,
    required String email,
    required String address,
    required String category,
    required String businessType,
    required String payoutMethod,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (user != null) {
      headers['Authorization'] = 'Bearer ${await user.getIdToken()}';
    }
    final uri = Uri.parse('$_root/api/goodies/seller-applications');
    await _client
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            'applicationId': applicationId,
            'shopName': shopName,
            'ownerName': ownerName,
            'phone': phone,
            'email': email,
            'address': address,
            'category': category,
            'businessType': businessType,
            'payoutMethod': payoutMethod,
          }),
        )
        .timeout(const Duration(seconds: 10));
  }

  void close() => _client.close();
}
