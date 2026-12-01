import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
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
  final FirebaseFirestore _firestore;
  GoodiesApi({http.Client? client, FirebaseFirestore? firestore})
      : _client = client ?? http.Client(),
        _firestore = firestore ?? FirebaseFirestore.instance;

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
    final snapshot = await _firestore
        .collectionGroup('conversations')
        .where('buyerUid', isEqualTo: user.uid)
        .get();
    final results = <Map<String, dynamic>>[];
    for (final conversation in snapshot.docs) {
      final shopId = conversation.reference.parent.parent?.id;
      if (shopId == null) continue;
      final messages = await conversation.reference
          .collection('messages')
          .orderBy('createdAt')
          .get();
      results.addAll(messages.docs.map((doc) => {
            ...doc.data(),
            'id': doc.id,
            'shopId': shopId,
            'createdAt': _dateString(doc.data()['createdAt']),
          }));
    }
    results.sort((a, b) => (a['createdAt'] as String)
        .compareTo(b['createdAt'] as String));
    return results;
  }

  Stream<List<Map<String, dynamic>>> watchInboxMessages() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(const []);
    return _firestore
        .collectionGroup('conversations')
        .where('buyerUid', isEqualTo: user.uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return <String, dynamic>{
                ...data,
                'shopId': doc.reference.parent.parent?.id ?? '',
                'id': doc.id,
                'createdAt': _dateString(data['lastMessageAt']),
                'buyerUnreadCount': (data['buyerUnreadCount'] as num?)?.toInt() ?? 0,
                'lastMessageSender': data['lastMessageSender'] as String? ?? '',
                'buyerName': data['buyerName'] as String? ?? '',
              };
            }).toList());
  }

  Stream<List<Map<String, dynamic>>> watchMessagesForShop(String shopId) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(const []);
    return _firestore
        .collection('shops')
        .doc(shopId)
        .collection('conversations')
        .doc(user.uid)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => {
                  ...doc.data(),
                  'id': doc.id,
                  'shopId': shopId,
                  'createdAt': _dateString(doc.data()['createdAt']),
                })
            .toList());
  }

  Future<void> markBuyerConversationRead(String shopId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final thread = _firestore
        .collection('shops')
        .doc(shopId)
        .collection('conversations')
        .doc(user.uid);
    final existing = await thread.get();
    if (!existing.exists) return;
    await thread.update({
          'buyerUnreadCount': 0,
          'buyerLastReadAt': FieldValue.serverTimestamp(),
        });
  }

  static String _dateString(dynamic value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is DateTime) return value.toIso8601String();
    return DateTime.now().toIso8601String();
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
    final messageText = text.trim();
    if (messageText.isEmpty || messageText.length > 1000) {
      throw StateError('Messages must contain 1 to 1,000 characters.');
    }
    final thread = _firestore
        .collection('shops')
        .doc(shopId)
        .collection('conversations')
        .doc(user.uid);
    final message = thread.collection('messages').doc();
    final batch = _firestore.batch();
    batch.set(thread, {
      'shopId': shopId,
      'buyerUid': user.uid,
      'buyerName': user.displayName ?? '',
      'buyerEmail': user.email ?? '',
      'lastMessage': messageText,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSender': 'buyer',
      'buyerUnreadCount': 0,
      'sellerUnreadCount': 1,
    }, SetOptions(merge: true));
    batch.set(message, {
      'senderUid': user.uid,
      'senderRole': 'buyer',
      'text': messageText,
      'productId': productId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return {
      'id': message.id,
      'shopId': shopId,
      'senderRole': 'buyer',
      'text': messageText,
      'productId': productId,
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  Future<void> markSellerConversationRead(String shopId, String buyerUid) async {
    await _firestore
        .collection('shops')
        .doc(shopId)
        .collection('conversations')
        .doc(buyerUid)
        .set({
          'sellerUnreadCount': 0,
          'sellerLastReadAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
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
    required double deliveryLatitude,
    required double deliveryLongitude,
    required String buyerName,
    required String buyerPhone,
    required String deliveryInstructions,
    required String trackingNumber,
    required List<Map<String, dynamic>> items,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final uri = Uri.parse('$_root/api/goodies/orders');
    final response = await _client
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
            'deliveryLatitude': deliveryLatitude,
            'deliveryLongitude': deliveryLongitude,
            'buyerName': buyerName,
            'buyerPhone': buyerPhone,
            'deliveryInstructions': deliveryInstructions,
            'trackingNumber': trackingNumber,
            'items': items,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final data = jsonDecode(response.body);
      throw StateError(data is Map ? data['error']?.toString() ?? 'Could not save order.' : 'Could not save order.');
    }
  }

  Future<void> cancelOrder(String orderId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to cancel this order.');
    final response = await _client.post(
      Uri.parse('$_root/api/goodies/orders/cancel'),
      headers: {
        'Authorization': 'Bearer ${await user.getIdToken()}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'orderId': orderId}),
    ).timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final data = jsonDecode(response.body);
      throw StateError(data is Map ? data['error']?.toString() ?? 'Could not cancel order.' : 'Could not cancel order.');
    }
  }

  Future<String> createXenditSession(String orderId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to pay for this order.');
    final response = await _client.post(
      Uri.parse('$_root/api/goodies/payments/session'),
      headers: {
        'Authorization': 'Bearer ${await user.getIdToken()}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'orderId': orderId}),
    ).timeout(const Duration(seconds: 20));
    final data = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300 || data is! Map) {
      throw StateError(data is Map ? data['error']?.toString() ?? 'Could not start payment.' : 'Could not start payment.');
    }
    return data['checkoutUrl'] as String;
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

  Future<Map<String, dynamic>?> sellerApplicationStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final response = await _client.get(
      Uri.parse('$_root/api/goodies/seller-applications/status'),
      headers: {'Authorization': 'Bearer ${await user.getIdToken()}'},
    ).timeout(const Duration(seconds: 10));
    if (response.statusCode == 404) return null;
    final data = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300 || data is! Map) {
      throw StateError(data is Map ? data['error']?.toString() ?? 'Could not load application status.' : 'Could not load application status.');
    }
    final application = data['application'];
    return application is Map ? Map<String, dynamic>.from(application) : null;
  }

  void close() => _client.close();
}
