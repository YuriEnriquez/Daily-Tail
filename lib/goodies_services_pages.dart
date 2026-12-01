part of 'pet_shop_page.dart';

/// ===============================================================
/// GOODIES ORDERS & TRACKING MODELS & GLOBAL STATE
/// ===============================================================

enum GoodiesOrderStatus {
  processing,
  confirmed,
  packed,
  shipped,
  readyForDelivery,
  outForDelivery,
  successfulDelivery,
  unsuccessfulDelivery,
  cancelled,
}

class GoodiesOrderItem {
  final String productId;
  final String shopId;
  final String name;
  final String imageAsset;
  final double price;
  final int quantity;
  final String packageSize;
  final String sellerName;

  GoodiesOrderItem({
    required this.productId,
    this.shopId = 'daily-tail-haven',
    required this.name,
    required this.imageAsset,
    required this.price,
    required this.quantity,
    required this.packageSize,
    required this.sellerName,
  });
}

class GoodiesOrder {
  final String id;
  final DateTime orderDate;
  GoodiesOrderStatus status;
  final List<GoodiesOrderItem> items;
  final double subtotal;
  final double shippingFee;
  final double discount;
  final double totalAmount;
  final String paymentMethod;
  final String paymentStatus;
  final DeliveryAddress address;
  final String courierName;
  final String trackingNumber;
  final String sellerName;
  final List<String> trackingLogs;

  GoodiesOrder({
    required this.id,
    required this.orderDate,
    required this.status,
    required this.items,
    required this.subtotal,
    required this.shippingFee,
    required this.discount,
    required this.totalAmount,
    required this.paymentMethod,
    this.paymentStatus = 'pending',
    required this.address,
    this.courierName = 'Daily Tail Express',
    this.trackingNumber = '',
    required this.sellerName,
    this.trackingLogs = const [],
  });

  factory GoodiesOrder.fromJson(Map<String, dynamic> json) {
    final statusValue = (json['status'] as String? ?? 'processing')
        .replaceAll('_', '');
    final status = GoodiesOrderStatus.values.firstWhere(
      (value) => value.name.toLowerCase() == statusValue.toLowerCase(),
      orElse: () => switch (statusValue.toLowerCase()) {
        'beingdelivered' || 'outfordelivery' => GoodiesOrderStatus.outForDelivery,
        'delivered' || 'success' || 'successfuldelivery' => GoodiesOrderStatus.successfulDelivery,
        _ => GoodiesOrderStatus.processing,
      },
    );
    final rawItems = json['items'] as List? ?? const [];
    return GoodiesOrder(
      id: json['id'] as String? ?? '',
      orderDate: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      status: status,
      sellerName: json['sellerName'] as String? ?? '',
      subtotal: (json['subtotal'] as num? ?? 0).toDouble(),
      shippingFee: (json['shippingFee'] as num? ?? 0).toDouble(),
      discount: (json['discount'] as num? ?? 0).toDouble(),
      totalAmount: (json['totalAmount'] as num? ?? 0).toDouble(),
      paymentMethod: json['paymentMethod'] as String? ?? '',
      paymentStatus: json['paymentStatus'] as String? ?? 'pending',
      address: DeliveryAddress(
        recipientName: json['buyerName'] as String? ?? '',
        phoneNumber: json['buyerPhone'] as String? ?? '',
        streetAddress: json['deliveryAddress'] as String? ?? '',
        city: '',
        deliveryNotes: json['deliveryInstructions'] as String? ?? '',
        latitude: (json['deliveryLatitude'] as num?)?.toDouble(),
        longitude: (json['deliveryLongitude'] as num?)?.toDouble(),
      ),
      courierName: json['deliveryDriverName'] as String? ?? 'Daily Tail Express',
      trackingNumber: json['trackingNumber'] as String? ?? '',
      items: rawItems.whereType<Map>().map((item) => GoodiesOrderItem(
        productId: item['productId'] as String? ?? '',
        shopId: item['shopId'] as String? ?? json['shopId'] as String? ?? 'daily-tail-haven',
        name: item['name'] as String? ?? '',
        imageAsset: '',
        price: (item['price'] as num? ?? 0).toDouble(),
        quantity: (item['quantity'] as num? ?? 1).toInt(),
        packageSize: item['packageSize'] as String? ?? '',
        sellerName: json['sellerName'] as String? ?? '',
      )).toList(),
      trackingLogs: const [],
    );
  }

  String get statusText {
    if (paymentMethod != 'Cash on Delivery' && paymentStatus != 'paid' && status == GoodiesOrderStatus.processing) return 'Awaiting payment';
    switch (status) {
      case GoodiesOrderStatus.processing:
        return 'Processing';
      case GoodiesOrderStatus.confirmed:
        return 'Confirmed';
      case GoodiesOrderStatus.packed:
        return 'Packed';
      case GoodiesOrderStatus.shipped:
        return 'Shipped to Daily Tail warehouse';
      case GoodiesOrderStatus.readyForDelivery:
        return 'Ready for delivery';
      case GoodiesOrderStatus.outForDelivery:
        return 'Out for delivery';
      case GoodiesOrderStatus.successfulDelivery:
        return 'Successful delivery';
      case GoodiesOrderStatus.unsuccessfulDelivery:
        return 'Unsuccessful delivery';
      case GoodiesOrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color get statusColor => AppColors.ink;

  Color get statusBgColor {
    switch (status) {
      case GoodiesOrderStatus.processing:
        return AppColors.sand;
      case GoodiesOrderStatus.confirmed:
      case GoodiesOrderStatus.packed:
      case GoodiesOrderStatus.shipped:
      case GoodiesOrderStatus.readyForDelivery:
      case GoodiesOrderStatus.outForDelivery:
        return AppColors.blue;
      case GoodiesOrderStatus.successfulDelivery:
        return const Color(0xFFCDEED5);
      case GoodiesOrderStatus.unsuccessfulDelivery:
      case GoodiesOrderStatus.cancelled:
        return const Color(0xFFF4D0D0);
    }
  }

  Color get statusDotColor {
    switch (status) {
      case GoodiesOrderStatus.processing:
        return AppColors.bdayDot;
      case GoodiesOrderStatus.confirmed:
      case GoodiesOrderStatus.packed:
      case GoodiesOrderStatus.shipped:
      case GoodiesOrderStatus.readyForDelivery:
      case GoodiesOrderStatus.outForDelivery:
        return AppColors.goalDot;
      case GoodiesOrderStatus.successfulDelivery:
        return const Color(0xFF32A852);
      case GoodiesOrderStatus.unsuccessfulDelivery:
      case GoodiesOrderStatus.cancelled:
        return const Color(0xFFC44848);
    }
  }

  IconData get statusIcon {
    switch (status) {
      case GoodiesOrderStatus.processing:
        return Icons.hourglass_top_rounded;
      case GoodiesOrderStatus.confirmed:
      case GoodiesOrderStatus.packed:
      case GoodiesOrderStatus.shipped:
      case GoodiesOrderStatus.readyForDelivery:
      case GoodiesOrderStatus.outForDelivery:
        return Icons.local_shipping_rounded;
      case GoodiesOrderStatus.successfulDelivery:
        return Icons.check_circle_rounded;
      case GoodiesOrderStatus.unsuccessfulDelivery:
      case GoodiesOrderStatus.cancelled:
        return Icons.cancel_rounded;
    }
  }
}

/// Orders placed by the user during this session (no pre-seeded fake orders).
final List<GoodiesOrder> globalGoodiesOrders = [];

/// ===============================================================
/// GOODIES PAYMENT ACCOUNTS MODEL & GLOBAL STATE
/// ===============================================================

class GoodiesPaymentAccount {
  final String id;
  final String type; // 'gcash', 'maya', 'card'
  final String name;
  final String accountIdentifier; // e.g. '0997 •••• 1917' or '•••• 4821'
  final String? bankName;
  final String? logoAsset;
  bool isDefault;

  GoodiesPaymentAccount({
    required this.id,
    required this.type,
    required this.name,
    required this.accountIdentifier,
    this.bankName,
    this.logoAsset,
    this.isDefault = false,
  });
}

final List<GoodiesPaymentAccount> globalLinkedPaymentAccounts = [
  GoodiesPaymentAccount(
    id: 'pay_gcash',
    type: 'gcash',
    name: 'Yuri Enriquez',
    accountIdentifier: '0997 •••• 1917',
    logoAsset: 'assets/icons/payment/gcash.webp',
    isDefault: true,
  ),
  GoodiesPaymentAccount(
    id: 'pay_bdo',
    type: 'card',
    name: 'Yuri Enriquez',
    bankName: 'BDO Unibank',
    accountIdentifier: '•••• 4821',
    logoAsset: 'assets/icons/payment/bdo.webp',
    isDefault: false,
  ),
  GoodiesPaymentAccount(
    id: 'pay_bpi',
    type: 'card',
    name: 'Yuri Enriquez',
    bankName: 'BPI Express Credit',
    accountIdentifier: '•••• 1092',
    logoAsset: 'assets/icons/payment/bpi.svg',
    isDefault: false,
  ),
];

/// Global state for seller application
Map<String, dynamic>? globalSellerApplicationData;

/// ===============================================================
/// QUICK ACTIONS UNDER BANNER WIDGET (Daily Tail Palette)
/// ===============================================================

Widget _buildGoodiesQuickActions(BuildContext context) {
  const actionColors = [
    Color(0xFFFFADAD), Color(0xFFFFD6A5), Color(0xFFFDFFB6),
    Color(0xFFCAFFBF), Color(0xFF9BF6FF), Color(0xFFBDB2FF),
  ];
  var actionColorIndex = 0;
  final activeOrders = globalGoodiesOrders
      .where((o) => !{
        GoodiesOrderStatus.successfulDelivery,
        GoodiesOrderStatus.unsuccessfulDelivery,
        GoodiesOrderStatus.cancelled,
      }.contains(o.status))
      .length;

  Widget buildItem({
    required String label,
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
    String? badgeText,
    Color? badgeColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: actionColors[actionColorIndex++ % actionColors.length],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withOpacity(0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(icon, color: const Color(0xFF1A1A1A), size: 24),
                  ),
                ),
                if (badgeText != null)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor ?? AppColors.ink,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  return Container(
    margin: const EdgeInsets.fromLTRB(14, 8, 14, 14),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.line, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: AppColors.ink.withOpacity(0.03),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(
              child: buildItem(
                label: 'Orders',
                icon: Icons.receipt_long_rounded,
                bgColor: AppColors.sand,
                iconColor: AppColors.ink,
                badgeText: activeOrders > 0 ? '$activeOrders Active' : null,
                badgeColor: AppColors.ink,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _GoodiesOrdersPage()),
                  );
                },
              ),
            ),
            Expanded(
              child: buildItem(
                label: 'Coupons',
                icon: Icons.confirmation_number_rounded,
                bgColor: AppColors.peach,
                iconColor: AppColors.ink,
                badgeText: '${_shopVouchers.length} Deals',
                badgeColor: AppColors.ink,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _GoodiesCouponsPage()),
                  );
                },
              ),
            ),
            Expanded(
              child: buildItem(
                label: 'Messages',
                icon: Icons.chat_bubble_rounded,
                bgColor: AppColors.blueSoft,
                iconColor: AppColors.ink,
                badgeText: _globalShopUnread.values.fold<int>(0, (a, b) => a + b) > 0
                    ? '${_globalShopUnread.values.fold<int>(0, (a, b) => a + b)}'
                    : null,
                badgeColor: AppColors.ink,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _GoodiesMessagesInboxPage()),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(
              child: buildItem(
                label: 'Payments',
                icon: Icons.account_balance_wallet_rounded,
                bgColor: AppColors.pink,
                iconColor: AppColors.ink,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _GoodiesPaymentsPage()),
                  );
                },
              ),
            ),
            Expanded(
              child: buildItem(
                label: 'Address',
                icon: Icons.location_on_rounded,
                bgColor: AppColors.sandSoft,
                iconColor: AppColors.ink,
                badgeText: '${savedDeliveryAddresses.length} Saved',
                badgeColor: AppColors.ink,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _GoodiesSavedAddressesPage()),
                  );
                },
              ),
            ),
            Expanded(
              child: buildItem(
                label: 'Start Selling',
                icon: Icons.storefront_rounded,
                bgColor: AppColors.blueSoft,
                iconColor: AppColors.ink,
                badgeText: globalSellerApplicationData != null ? 'Review' : 'Apply',
                badgeColor: AppColors.ink,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _GoodiesStartSellingPage()),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// ===============================================================
/// SELLER INFORMATION WIDGET FOR PRODUCT DETAILS (Daily Tail Palette)
/// ===============================================================

Widget _buildSellerInformationSection(
  BuildContext context,
  _ShopProduct product, {
  required VoidCallback onMessageSellerPressed,
  required VoidCallback onViewStorePressed,
}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.sandSoft,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.blue,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withOpacity(0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.storefront_rounded,
                  color: AppColors.ink, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.sellerName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    product.sellerLocation,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Action Buttons Row (Message Shop + Visit Shop)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onMessageSellerPressed,
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                label: const Text('Message',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.ink, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: onViewStorePressed,
                icon: const Icon(Icons.store_rounded, size: 16),
                label: const Text('Visit Shop',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

void _showSellerStoreSheet(BuildContext context, _ShopProduct product) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: AppColors.blue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.storefront_rounded,
                    color: AppColors.ink, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.sellerName,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Official Goodies Partner · ${product.sellerLocation}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'About this Store',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${product.sellerName} is an authorized retailer for premium pet wellness, food, and daily essentials. Ships safely with Daily Tail Express.',
            style: const TextStyle(fontSize: 13, color: AppColors.ink, height: 1.4),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                showToast(context, 'Following ${product.sellerName} ⭐');
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Follow Seller Store',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    ),
  );
}

/// ===============================================================
/// REAL SHOP MESSAGES & SHOP STOREFRONT PAGES (NO FAKE MESSAGES)
/// ===============================================================
class _GoodiesShopMessage {
  final String id;
  final String shopId;
  final String senderRole; // 'buyer' | 'shop'
  final String text;
  final String? productId;
  final DateTime createdAt;

  _GoodiesShopMessage({
    required this.id,
    required this.shopId,
    required this.senderRole,
    required this.text,
    this.productId,
    required this.createdAt,
  });

  factory _GoodiesShopMessage.fromJson(Map<String, dynamic> json) {
    return _GoodiesShopMessage(
      id: json['id'] as String? ?? '',
      shopId: json['shopId'] as String? ?? 'daily-tail-haven',
      senderRole: json['senderRole'] as String? ?? 'buyer',
      text: json['text'] as String? ?? '',
      productId: json['productId'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

final List<_GoodiesShopMessage> _globalShopMessages = [];
final Map<String, int> _globalShopUnread = {};

class GoodiesSellerMessageMonitor {
  static StreamSubscription<List<Map<String, dynamic>>>? _subscription;
  static GoodiesApi? _api;
  static final Map<String, String> _lastSeen = {};
  static bool _receivedInitialSnapshot = false;

  static void start() {
    if (_subscription != null || FirebaseAuth.instance.currentUser == null) return;
    final api = _api = GoodiesApi();
    _subscription = api.watchInboxMessages().listen((threads) {
      for (final row in threads) {
        final shopId = row['shopId'] as String? ?? '';
        final unread = (row['buyerUnreadCount'] as num?)?.toInt() ?? 0;
        final stamp = row['createdAt'] as String? ?? '';
        _globalShopUnread[shopId] = unread;
        if (unread > 0 && row['lastMessageSender'] == 'shop') {
          final previous = _lastSeen[shopId];
          if (_receivedInitialSnapshot && previous != null && previous != stamp && appState.sellerMessageNotifications) {
            final shop = _goodiesShops.firstWhere((item) => item.id == shopId, orElse: () => _GoodiesShop(id: shopId, name: 'Goodies seller', location: ''));
            unawaited(ReminderNotifications.instance.showSellerMessage(shopId: shopId, shopName: shop.name, message: row['lastMessage'] as String? ?? 'New message'));
          }
          _lastSeen[shopId] = stamp;
        } else if (unread == 0) {
          _lastSeen.remove(shopId);
          unawaited(ReminderNotifications.instance.clearSellerMessage(shopId));
        }
      }
      _receivedInitialSnapshot = true;
      appState.notifyListeners();
    }, onError: (_) {});
  }

  static Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _api?.close();
    _api = null;
    _lastSeen.clear();
    _receivedInitialSnapshot = false;
  }
}

class _GoodiesMessagesInboxPage extends StatefulWidget {
  const _GoodiesMessagesInboxPage();

  @override
  State<_GoodiesMessagesInboxPage> createState() =>
      _GoodiesMessagesInboxPageState();
}

class _GoodiesMessagesInboxPageState extends State<_GoodiesMessagesInboxPage> {
  final GoodiesApi _api = GoodiesApi();
  bool _loading = false;
  StreamSubscription<List<Map<String, dynamic>>>? _messagesSubscription;

  @override
  void initState() {
    super.initState();
    _messagesSubscription = _api.watchInboxMessages().listen((threads) {
      if (!mounted) return;
      for (final row in threads) {
        final shopId = row['shopId'] as String? ?? '';
        final unread = (row['buyerUnreadCount'] as num?)?.toInt() ?? 0;
        _globalShopUnread[shopId] = unread;
      }
      setState(() {
        _globalShopMessages
          ..removeWhere((message) => message.senderRole == 'inbox-preview')
          ..addAll(threads.map((row) => _GoodiesShopMessage(
                id: 'preview_${row['shopId']}',
                shopId: row['shopId'] as String? ?? '',
                senderRole: 'inbox-preview',
                text: row['lastMessage'] as String? ?? '',
                createdAt: DateTime.tryParse(row['createdAt'] as String? ?? '') ??
                    DateTime.now(),
              )));
      });
    }, onError: (_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    _api.close();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() => _loading = true);
    try {
      final rows = await _api.loadMessages();
      if (mounted) {
        setState(() {
          _globalShopMessages
            ..clear()
            ..addAll(rows.map(_GoodiesShopMessage.fromJson));
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<_GoodiesShopMessage>>{};
    for (final msg in _globalShopMessages) {
      grouped.putIfAbsent(msg.shopId, () => []).add(msg);
    }
    for (final messages in grouped.values) {
      messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    final shopIds = grouped.keys.toList()
      ..sort((a, b) => grouped[b]!.last.createdAt.compareTo(grouped[a]!.last.createdAt));

    return Scaffold(
      backgroundColor: AppColors.sandSoft,
      appBar: AppBar(
        title: const Text('Shop Messages',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadMessages,
        child: _loading && shopIds.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : shopIds.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(28),
                    children: [
                      const SizedBox(height: 60),
                      const Icon(Icons.chat_bubble_outline_rounded,
                          size: 56, color: AppColors.muted),
                      const SizedBox(height: 12),
                      const Text(
                        'No messages yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap Message on any shop or product to start a conversation.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                      const SizedBox(height: 20),
                      if (_goodiesShops.isNotEmpty) ...[
                        const Text(
                          'Start a conversation with a shop',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink),
                        ),
                        const SizedBox(height: 10),
                        ..._goodiesShops.map((shop) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(color: AppColors.line),
                              ),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: AppColors.blueSoft,
                                  child: Icon(Icons.storefront_rounded,
                                      color: AppColors.ink),
                                ),
                                title: Text(shop.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                subtitle: Text(shop.location,
                                    style: const TextStyle(fontSize: 12)),
                                trailing: const Icon(
                                    Icons.chat_bubble_outline_rounded),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          _GoodiesShopChatPage(shop: shop),
                                    ),
                                  );
                                  if (mounted) setState(() {});
                                },
                              ),
                            )),
                      ],
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: shopIds.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final shopId = shopIds[index];
                      final msgs = grouped[shopId]!;
                      final lastMsg = msgs.last;
                      final unread = _globalShopUnread[shopId] ?? 0;
                      final shop = _goodiesShops.firstWhere(
                        (s) => s.id == shopId,
                        orElse: () => _GoodiesShop(
                          id: shopId,
                          name: shopId,
                          location: 'Goodies Shop',
                        ),
                      );
                      return ListTile(
                        tileColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppColors.line),
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.blueSoft,
                          child: Icon(Icons.storefront_rounded,
                              color: AppColors.ink),
                        ),
                        title: Text(shop.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                          lastMsg.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${lastMsg.createdAt.hour.toString().padLeft(2, '0')}:${lastMsg.createdAt.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                            if (unread > 0) ...[
                              const SizedBox(height: 4),
                              CircleAvatar(radius: 9, backgroundColor: AppColors.actDot,
                                child: Text('$unread', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w800))),
                            ],
                          ],
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => _GoodiesShopChatPage(shop: shop),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                      );
                    },
                  ),
      ),
    );
  }
}

class _GoodiesShopChatPage extends StatefulWidget {
  final _GoodiesShop shop;
  final _ShopProduct? initialProduct;

  const _GoodiesShopChatPage({
    required this.shop,
    this.initialProduct,
  });

  @override
  State<_GoodiesShopChatPage> createState() => _GoodiesShopChatPageState();
}

class _GoodiesShopChatPageState extends State<_GoodiesShopChatPage> {
  final GoodiesApi _api = GoodiesApi();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  bool _sending = false;
  StreamSubscription<List<Map<String, dynamic>>>? _messagesSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_api.markBuyerConversationRead(widget.shop.id));
    _messagesSubscription = _api.watchMessagesForShop(widget.shop.id).listen((rows) {
      if (!mounted) return;
      final fresh = rows.map(_GoodiesShopMessage.fromJson).toList();
      setState(() {
        _globalShopMessages.removeWhere((m) =>
            m.shopId == widget.shop.id);
        _globalShopMessages.addAll(fresh);
        _globalShopMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollChatToLatest());
    }, onError: (_) {
      if (mounted) showToast(context, 'Could not load this conversation.');
    });
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    _controller.dispose();
    _chatScrollController.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final saved = await _api.sendMessage(
        shopId: widget.shop.id,
        text: text,
        productId: widget.initialProduct?.id,
      );
      if (!mounted) return;
      _controller.clear();
      setState(() {
        if (!_globalShopMessages.any((m) => m.id == saved['id'])) {
          _globalShopMessages.add(_GoodiesShopMessage.fromJson(saved));
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollChatToLatest());
    } catch (e) {
      if (!mounted) return;
      showToast(context, 'Message was not sent. Sign in and check your connection.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollChatToLatest() {
    if (!_chatScrollController.hasClients) return;
    _chatScrollController.animateTo(
      _chatScrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = _globalShopMessages
        .where((m) =>
            m.shopId == widget.shop.id && m.senderRole != 'inbox-preview')
        .toList();

    return Scaffold(
      backgroundColor: AppColors.sandSoft,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.shop.name,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w900)),
            Text(widget.shop.location,
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
      ),
      body: Column(
        children: [
          if (widget.initialProduct != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: _productPhoto(
                        widget.initialProduct!,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Asking about: ${widget.initialProduct!.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        'Send a message to ${widget.shop.name}.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _chatScrollController,
                    padding: const EdgeInsets.all(14),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isBuyer = msg.senderRole == 'buyer';
                      return TweenAnimationBuilder<double>(
                        key: ValueKey(msg.id),
                        tween: Tween(begin: 0.94, end: 1),
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        builder: (context, scale, child) => Transform.scale(
                          scale: scale,
                          alignment: isBuyer ? Alignment.centerRight : Alignment.centerLeft,
                          child: child,
                        ),
                        child: Align(
                        alignment: isBuyer
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          constraints: const BoxConstraints(maxWidth: 280),
                          decoration: BoxDecoration(
                            color: isBuyer ? AppColors.ink : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: isBuyer
                                ? null
                                : Border.all(color: AppColors.line),
                          ),
                          child: Text(
                            msg.text,
                            style: TextStyle(
                              color: isBuyer ? Colors.white : AppColors.ink,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Write a message to ${widget.shop.name}...',
                        filled: true,
                        fillColor: AppColors.sandSoft,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoodiesShopPage extends StatelessWidget {
  final _GoodiesShop shop;
  final List<_ShopProduct> allProducts;
  final void Function(_ShopProduct product) onAddProduct;

  const _GoodiesShopPage({
    required this.shop,
    required this.allProducts,
    required this.onAddProduct,
  });

  @override
  Widget build(BuildContext context) {
    final shopProducts = allProducts
        .where((p) => p.shopId == shop.id || p.sellerName == shop.name)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.sandSoft,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        title: Text(shop.name,
            style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'Message shop',
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => _GoodiesShopChatPage(shop: shop),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: AppColors.blueSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.storefront_rounded,
                          color: AppColors.ink, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shop.name,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 2),
                          Text(shop.location,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (shop.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(shop.description,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.ink, height: 1.35)),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => _GoodiesShopChatPage(shop: shop),
                        ),
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 16),
                    label: const Text('Message Shop',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Products (${shopProducts.length})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: shopProducts.length,
            itemBuilder: (context, i) {
              final product = shopProducts[i];
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => _ShopProductDetailsPage(
                        product: product,
                        products: allProducts,
                        onAddProduct: onAddProduct,
                      ),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(15)),
                          child: _productPhoto(product, fit: BoxFit.cover),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _shopPrice(product.price),
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.ink),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// ===============================================================
/// 1. GOODIES ORDERS PAGE (Daily Tail Palette)
/// ===============================================================

class _GoodiesOrdersPage extends StatefulWidget {
  const _GoodiesOrdersPage();

  @override
  State<_GoodiesOrdersPage> createState() => _GoodiesOrdersPageState();
}

class _GoodiesOrdersPageState extends State<_GoodiesOrdersPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GoodiesApi _api = GoodiesApi();
  final Set<String> _cancelling = {};
  bool _refreshingOrders = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _continuePayment(GoodiesOrder order) async {
    try {
      final url = await _api.createXenditSession(order.id);
      final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!opened && mounted) throw StateError('Could not open Xendit checkout.');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
    }
  }

  Future<void> _refreshOrders() async {
    setState(() => _refreshingOrders = true);
    try {
      final data = await UserDataApi().load();
      final fresh = (data['orders'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(GoodiesOrder.fromJson)
          .toList();
      if (mounted) setState(() { globalGoodiesOrders..clear()..addAll(fresh); });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _refreshingOrders = false);
    }
  }

  List<GoodiesOrder> _getFilteredOrders(int tabIndex) {
    switch (tabIndex) {
      case 1:
        return globalGoodiesOrders
            .where((o) => {
              GoodiesOrderStatus.processing,
              GoodiesOrderStatus.confirmed,
              GoodiesOrderStatus.packed,
              GoodiesOrderStatus.shipped,
              GoodiesOrderStatus.readyForDelivery,
            }.contains(o.status))
            .toList();
      case 2:
        return globalGoodiesOrders
            .where((o) => o.status == GoodiesOrderStatus.outForDelivery)
            .toList();
      case 3:
        return globalGoodiesOrders
            .where((o) => o.status == GoodiesOrderStatus.successfulDelivery)
            .toList();
      default:
        return globalGoodiesOrders;
    }
  }

  void _showOrderTrackingSheet(GoodiesOrder order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: order.statusBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(order.statusIcon,
                      color: AppColors.ink, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #${order.id}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        'Courier: ${order.courierName} · ${order.trackingNumber}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Delivery Tracking Timeline',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ...order.trackingLogs.asMap().entries.map((entry) {
              final idx = entry.key;
              final log = entry.value;
              final isLatest = idx == 0;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: isLatest
                              ? order.statusDotColor
                              : AppColors.muted.withOpacity(0.4),
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (idx < order.trackingLogs.length - 1)
                        Container(
                          width: 2,
                          height: 36,
                          color: AppColors.line,
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        log,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isLatest ? FontWeight.w800 : FontWeight.w500,
                          color: isLatest ? AppColors.ink : AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Close Tracking'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancelOrder(GoodiesOrder order) async {
    setState(() => _cancelling.add(order.id));
    try {
      await _api.cancelOrder(order.id);
      if (!mounted) return;
      setState(() => order.status = GoodiesOrderStatus.cancelled);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order cancelled.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
    } finally {
      if (mounted) setState(() => _cancelling.remove(order.id));
    }
  }

  Widget _buildOrderCard(GoodiesOrder order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order Header
          Row(
            children: [
              const Icon(Icons.store_rounded,
                  size: 16, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  order.sellerName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: order.statusBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(order.statusIcon,
                        size: 13, color: AppColors.ink),
                    const SizedBox(width: 4),
                    Text(
                      order.statusText,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Order #${order.id} · ${order.orderDate.month}/${order.orderDate.day}/${order.orderDate.year}',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: AppColors.line),
          ),

          // Order Items
          ...order.items.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 54,
                      height: 54,
                      color: AppColors.sandSoft,
                      child: Image.asset(
                        item.imageAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.pets_rounded,
                            color: AppColors.muted),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.packageSize} · Qty: ${item.quantity}',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _shopPrice(item.price),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                              color: AppColors.ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),

          const Divider(color: AppColors.line),
          const SizedBox(height: 6),

          // Price and Address info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.paymentMethod == 'Cash on Delivery'
                    ? 'Pay cash when the parcel arrives'
                    : order.paymentStatus == 'paid'
                        ? 'Paid via ${order.paymentMethod}'
                        : 'Payment is pending via ${order.paymentMethod}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              Row(
                children: [
                  const Text('Total: ',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.muted)),
                  Text(
                    _shopPrice(order.totalAmount),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Action Buttons
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () => _showOrderTrackingSheet(order),
              icon: const Icon(Icons.local_shipping_outlined, size: 15),
              label: const Text('Track Order',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blueSoft,
                foregroundColor: AppColors.ink,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          if (order.paymentMethod != 'Cash on Delivery' &&
              order.paymentStatus != 'paid' &&
              order.status == GoodiesOrderStatus.processing) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _continuePayment(order),
                icon: const Icon(Icons.payment),
                label: const Text('Continue payment'),
              ),
            ),
          ],
          if ({GoodiesOrderStatus.processing, GoodiesOrderStatus.confirmed, GoodiesOrderStatus.packed}.contains(order.status)) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: _cancelling.contains(order.id) ? null : () => _cancelOrder(order),
                icon: _cancelling.contains(order.id) ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.cancel_outlined),
                label: const Text('Cancel order'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
        actions: [
          IconButton(
            tooltip: 'Refresh order status',
            onPressed: _refreshingOrders ? null : _refreshOrders,
            icon: _refreshingOrders
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.ink,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.ink,
          indicatorWeight: 3,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Processing'),
            Tab(text: 'Delivering'),
            Tab(text: 'Delivered'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: List.generate(4, (index) {
          final orders = _getFilteredOrders(index);
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inventory_2_outlined,
                      size: 52, color: AppColors.muted),
                  const SizedBox(height: 12),
                  const Text('No orders in this category',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Check out items in Goodies to place an order',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Shop Goodies Now'),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (ctx, i) => _buildOrderCard(orders[i]),
          );
        }),
      ),
    );
  }
}

/// ===============================================================
/// 2. GOODIES COUPONS PAGE (Daily Tail Palette)
/// ===============================================================

class _GoodiesCouponsPage extends StatefulWidget {
  const _GoodiesCouponsPage();

  @override
  State<_GoodiesCouponsPage> createState() => _GoodiesCouponsPageState();
}

class _GoodiesCouponsPageState extends State<_GoodiesCouponsPage> {
  final TextEditingController _promoController = TextEditingController();
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  void _applyPromoCode() {
    final code = _promoController.text.trim().toUpperCase();
    if (code.isEmpty) return;
    _promoController.clear();
    showToast(context, '🎉 Voucher code $code claimed and saved!');
  }

  @override
  Widget build(BuildContext context) {
    var vouchers = _shopVouchers;
    if (_selectedCategory == 'Discounts') {
      vouchers = vouchers.where((v) => !v.isShipping).toList();
    } else if (_selectedCategory == 'Free Shipping') {
      vouchers = vouchers.where((v) => v.isShipping).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coupons & Discounts'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Promo Code Input Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.sandSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Have a Promo Code?',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Enter code (e.g. DAILYTAIL20)',
                          hintStyle: const TextStyle(
                              fontSize: 12, color: AppColors.muted),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _applyPromoCode,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Apply',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Categories Filter Row
          Row(
            children: ['All', 'Discounts', 'Free Shipping'].map((cat) {
              final isSel = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: isSel,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  selectedColor: AppColors.blue,
                  backgroundColor: AppColors.sandSoft,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                        color: isSel ? AppColors.ink : Colors.transparent),
                  ),
                  labelStyle: TextStyle(
                    fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                    color: AppColors.ink,
                    fontSize: 12,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Coupons List
          ...vouchers.map((v) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withOpacity(0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    // Left Ticket Badge
                    Container(
                      width: 95,
                      decoration: BoxDecoration(
                        color: v.isShipping ? AppColors.sand : AppColors.blue,
                        borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(15)),
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            v.isShipping
                                ? Icons.local_shipping_rounded
                                : Icons.confirmation_number_rounded,
                            color: AppColors.ink,
                            size: 24,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            v.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            v.badge,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),

                    // Right Content
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              v.title,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.ink),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              v.subtitle,
                              style: const TextStyle(
                                  fontSize: 11.5, color: AppColors.muted),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  v.expires ?? 'Valid this month',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w700),
                                ),
                                FilledButton.tonal(
                                  onPressed: () {
                                    showToast(context,
                                        '${v.title} ready to apply at checkout! ✨');
                                    Navigator.pop(context);
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.blueSoft,
                                    foregroundColor: AppColors.ink,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text('Use Now',
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// ===============================================================
/// 4. GOODIES PAYMENTS PAGE (Daily Tail Palette)
/// ===============================================================

class _GoodiesPaymentsPage extends StatefulWidget {
  const _GoodiesPaymentsPage();

  @override
  State<_GoodiesPaymentsPage> createState() => _GoodiesPaymentsPageState();
}

class _GoodiesPaymentsPageState extends State<_GoodiesPaymentsPage> {
  void _openLinkEwalletModal(String type) {
    final title = type.toUpperCase();
    final phoneCtrl = TextEditingController(text: '09');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20,
            24 + MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Link $title Account',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('Link your $title mobile wallet for instant pet checkouts.',
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 14),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [_PhilippinePhoneFormatter()],
              decoration: InputDecoration(
                labelText: '$title Mobile Number',
                filled: true,
                fillColor: AppColors.sandSoft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final phone = phoneCtrl.text.trim();
                  if (phone.length < 11) {
                    showToast(context, 'Please enter a valid mobile number');
                    return;
                  }
                  setState(() {
                    globalLinkedPaymentAccounts.removeWhere(
                        (a) => a.type == type.toLowerCase());
                    globalLinkedPaymentAccounts.add(
                      GoodiesPaymentAccount(
                        id: 'pay_${type.toLowerCase()}',
                        type: type.toLowerCase(),
                        name: 'Yuri Enriquez',
                        accountIdentifier: phone,
                        logoAsset: type.toLowerCase() == 'gcash'
                            ? 'assets/icons/payment/gcash.webp'
                            : 'assets/icons/payment/maya_icon.png',
                      ),
                    );
                  });
                  Navigator.pop(sheetContext);
                  showToast(context, '$title successfully linked! ✨');
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('Confirm & Link $title',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddBankModal() {
    String selectedBank = 'BDO Unibank';
    final cardCtrl = TextEditingController();
    final nameCtrl = TextEditingController(text: 'Yuri Enriquez');

    final banks = [
      {'name': 'BDO Unibank', 'asset': 'assets/icons/payment/bdo.webp'},
      {'name': 'BPI', 'asset': 'assets/icons/payment/bpi.svg'},
      {'name': 'UnionBank', 'asset': 'assets/icons/payment/Unionbank.png'},
      {'name': 'Metrobank', 'asset': 'assets/icons/payment/metrobank.webp'},
      {'name': 'Security Bank', 'asset': 'assets/icons/payment/Security_Bank.svg'},
      {'name': 'China Bank', 'asset': 'assets/icons/payment/chinabank.png'},
      {'name': 'PNB', 'asset': 'assets/icons/payment/pnb.svg'},
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20,
              24 + MediaQuery.viewInsetsOf(sheetContext).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Bank Account / Debit Card',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedBank,
                decoration: InputDecoration(
                  labelText: 'Select Issuing Bank',
                  filled: true,
                  fillColor: AppColors.sandSoft,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: banks.map((b) {
                  return DropdownMenuItem<String>(
                    value: b['name']!,
                    child: Text(b['name']!),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedBank = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cardCtrl,
                keyboardType: TextInputType.number,
                maxLength: 16,
                decoration: InputDecoration(
                  labelText: '16-Digit Card or Account Number',
                  filled: true,
                  fillColor: AppColors.sandSoft,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Cardholder / Account Name',
                  filled: true,
                  fillColor: AppColors.sandSoft,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final raw = cardCtrl.text.trim();
                    if (raw.length < 4) {
                      showToast(context, 'Please enter a valid card number');
                      return;
                    }
                    final last4 = raw.substring(raw.length - 4);
                    final bankMatch =
                        banks.firstWhere((b) => b['name'] == selectedBank);
                    setState(() {
                      globalLinkedPaymentAccounts.add(
                        GoodiesPaymentAccount(
                          id: 'card_${DateTime.now().millisecondsSinceEpoch}',
                          type: 'card',
                          name: nameCtrl.text.trim(),
                          bankName: selectedBank,
                          accountIdentifier: '•••• $last4',
                          logoAsset: bankMatch['asset'],
                        ),
                      );
                    });
                    Navigator.pop(sheetContext);
                    showToast(context, '$selectedBank Card successfully linked!');
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Link Bank Account',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountLogo(String? asset) {
    if (asset == null) {
      return const Icon(Icons.credit_card_rounded, color: AppColors.ink);
    }
    if (asset.toLowerCase().endsWith('.svg')) {
      return SvgPicture.asset(
        asset,
        width: 32,
        height: 32,
        fit: BoxFit.contain,
        placeholderBuilder: (_) =>
            const Icon(Icons.account_balance, color: AppColors.ink),
      );
    }
    return Image.asset(
      asset,
      width: 32,
      height: 32,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.account_balance, color: AppColors.ink),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gcash = globalLinkedPaymentAccounts
        .where((a) => a.type == 'gcash')
        .firstOrNull;
    final maya = globalLinkedPaymentAccounts
        .where((a) => a.type == 'maya')
        .firstOrNull;
    final cards =
        globalLinkedPaymentAccounts.where((a) => a.type == 'card').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Methods'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Section 1: E-Wallets
          const Text('E-Wallets',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),

          // GCash Card
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                _buildAccountLogo('assets/icons/payment/gcash.webp'),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('GCash',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w900)),
                      Text(
                        gcash != null
                            ? 'Linked: ${gcash.accountIdentifier}'
                            : 'Link GCash for fast 1-tap checkout',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => _openLinkEwalletModal('gcash'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blueSoft,
                    foregroundColor: AppColors.ink,
                  ),
                  child: Text(gcash != null ? 'Manage' : 'Link'),
                ),
              ],
            ),
          ),

          // Maya Card
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                _buildAccountLogo('assets/icons/payment/maya_icon.png'),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Maya',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w900)),
                      Text(
                        maya != null
                            ? 'Linked: ${maya.accountIdentifier}'
                            : 'Link Maya wallet or virtual card',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => _openLinkEwalletModal('maya'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blueSoft,
                    foregroundColor: AppColors.ink,
                  ),
                  child: Text(maya != null ? 'Manage' : 'Link'),
                ),
              ],
            ),
          ),

          // Section 2: Bank Accounts & Debit Cards
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Linked Cards & Banks',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              TextButton.icon(
                onPressed: _openAddBankModal,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Card'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...cards.map((c) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  _buildAccountLogo(c.logoAsset),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.bankName ?? 'Bank Card',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w900)),
                        Text('${c.accountIdentifier} · ${c.name}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.muted, size: 20),
                    onPressed: () {
                      setState(() {
                        globalLinkedPaymentAccounts.remove(c);
                      });
                      showToast(context, 'Card removed');
                    },
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 14),

          // Section 3: Cash on Delivery
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.sandSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: const Row(
              children: [
                Icon(Icons.payments_outlined,
                    color: AppColors.ink, size: 26),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cash on Delivery (COD)',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w900)),
                      Text(
                        'Enabled for all standard deliveries',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.check_circle,
                    color: AppColors.goalDot, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ===============================================================
/// 5. GOODIES SAVED ADDRESSES PAGE (Unified Layout & Picker)
/// ===============================================================

class _GoodiesSavedAddressesPage extends StatefulWidget {
  final bool isPicker;
  final VoidCallback? onSelected;

  const _GoodiesSavedAddressesPage({
    this.isPicker = false,
    this.onSelected,
  });

  @override
  State<_GoodiesSavedAddressesPage> createState() =>
      _GoodiesSavedAddressesPageState();
}

class _GoodiesSavedAddressesPageState
    extends State<_GoodiesSavedAddressesPage> {
  bool _isActiveAddress(DeliveryAddress address) =>
      activeDeliveryAddress.recipientName == address.recipientName &&
      activeDeliveryAddress.phoneNumber == address.phoneNumber &&
      activeDeliveryAddress.streetAddress == address.streetAddress &&
      activeDeliveryAddress.city == address.city;

  Future<void> _deleteAddress(DeliveryAddress address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete saved address?'),
        content: Text('Remove ${address.fullAddress} from your saved addresses?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep address'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final index = savedDeliveryAddresses.indexOf(address);
    if (index < 0) return;
    final wasActive = _isActiveAddress(address);

    setState(() {
      savedDeliveryAddresses.removeAt(index);

      if (defaultDeliveryAddressIndex == index) {
        defaultDeliveryAddressIndex = savedDeliveryAddresses.isEmpty
            ? -1
            : (index < savedDeliveryAddresses.length
                ? index
                : savedDeliveryAddresses.length - 1);
      } else if (defaultDeliveryAddressIndex > index) {
        defaultDeliveryAddressIndex--;
      }

      if (savedDeliveryAddresses.isEmpty) {
        defaultDeliveryAddressIndex = -1;
        selectedDeliveryAddressIndex = -1;
        if (wasActive) {
          activeDeliveryAddress
            ..recipientName = ''
            ..phoneNumber = ''
            ..streetAddress = ''
            ..city = ''
            ..postalCode = ''
            ..deliveryNotes = ''
            ..latitude = null
            ..longitude = null;
        }
      } else {
        if (selectedDeliveryAddressIndex > index) {
          selectedDeliveryAddressIndex--;
        } else if (selectedDeliveryAddressIndex == index || wasActive) {
          selectedDeliveryAddressIndex = defaultDeliveryAddressIndex >= 0
              ? defaultDeliveryAddressIndex
              : 0;
        }

        if (wasActive) {
          final replacementIndex = defaultDeliveryAddressIndex >= 0
              ? defaultDeliveryAddressIndex
              : 0;
          final replacement = savedDeliveryAddresses[replacementIndex];
          selectedDeliveryAddressIndex = replacementIndex;
          activeDeliveryAddress
            ..recipientName = replacement.recipientName
            ..phoneNumber = replacement.phoneNumber
            ..streetAddress = replacement.streetAddress
            ..city = replacement.city
            ..postalCode = replacement.postalCode
            ..deliveryNotes = replacement.deliveryNotes
            ..label = replacement.label
            ..latitude = replacement.latitude
            ..longitude = replacement.longitude;
        }
      }
    });

    unawaited(appState.persistAccountData());
    widget.onSelected?.call();
    showToast(context, 'Address deleted');
  }

  void _openAddressEditor({DeliveryAddress? address, required bool isNew}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AddressEditorPage(
          address: address,
          isNew: isNew,
          onSaved: () {
            setState(() {});
            widget.onSelected?.call();
          },
        ),
      ),
    ).then((_) {
      setState(() {});
      widget.onSelected?.call();
    });
  }

  void _selectAddress(DeliveryAddress addr, int idx) {
    setState(() {
      selectedDeliveryAddressIndex = idx;
      defaultDeliveryAddressIndex = idx;
      activeDeliveryAddress.recipientName = addr.recipientName;
      activeDeliveryAddress.phoneNumber = addr.phoneNumber;
      activeDeliveryAddress.streetAddress = addr.streetAddress;
      activeDeliveryAddress.city = addr.city;
      activeDeliveryAddress.postalCode = addr.postalCode;
      activeDeliveryAddress.deliveryNotes = addr.deliveryNotes;
      activeDeliveryAddress.label = 'Address';
      activeDeliveryAddress.latitude = addr.latitude;
      activeDeliveryAddress.longitude = addr.longitude;
    });
    unawaited(appState.persistAccountData());
    widget.onSelected?.call();
    showToast(context, 'Delivery destination set to ${addr.recipientName}');
    if (widget.isPicker) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : AppColors.ink;
    final secondaryTextColor = isDark ? const Color(0xFF94A3B8) : AppColors.muted;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved addresses'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          // Top Delivery Destination Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF242E3B) : AppColors.blueSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.local_shipping_rounded,
                    color: isDark ? AppColors.blue : AppColors.ink, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delivery Destination & Recipient',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Specify who receives your pet products & where',
                      style: TextStyle(fontSize: 12, color: secondaryTextColor),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Section Header: Saved addresses + Add address
          Row(
            children: [
              Expanded(
                child: Text(
                  'Saved addresses',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: primaryTextColor,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openAddressEditor(isNew: true),
                icon: Icon(Icons.add, size: 16, color: isDark ? AppColors.blue : AppColors.ink),
                label: Text(
                  'Add address',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.blue : AppColors.ink,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: isDark ? AppColors.blue : AppColors.ink,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Saved Addresses List
          ...savedDeliveryAddresses.asMap().entries.map((entry) {
            final idx = entry.key;
            final addr = entry.value;
            final isDefault = idx == defaultDeliveryAddressIndex;
            final isSelected =
                addr.recipientName == activeDeliveryAddress.recipientName &&
                    addr.streetAddress == activeDeliveryAddress.streetAddress;

            return InkWell(
              onTap: () => addr.latitude == null || addr.longitude == null
                  ? _openAddressEditor(address: addr, isNew: false)
                  : _selectAddress(addr, idx),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Radio indicator matching screenshot
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? (isDark ? AppColors.blue : AppColors.ink)
                              : (isDark ? const Color(0xFF475569) : AppColors.muted.withOpacity(0.5)),
                          width: isSelected ? 6 : 2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Address + Default tag + Recipient Name
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              text: addr.fullAddress,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: primaryTextColor,
                              ),
                              children: [
                                if (isDefault)
                                  TextSpan(
                                    text: '  · Default',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? AppColors.blue : AppColors.ink,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (addr.latitude == null || addr.longitude == null)
                            const Padding(
                              padding: EdgeInsets.only(top: 3),
                              child: Text(
                                'Map pin required · tap to add it',
                                style: TextStyle(
                                  color: Colors.deepOrange,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const SizedBox(height: 3),
                          Text(
                            addr.recipientName,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit_outlined, size: 18, color: isDark ? Colors.white70 : AppColors.ink),
                          tooltip: 'Edit address',
                          onPressed: () => _openAddressEditor(address: addr, isNew: false),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.redAccent),
                          tooltip: 'Delete address',
                          onPressed: () => _deleteAddress(addr),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

          if (globalGoodiesOrders.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Past Delivery Destinations',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.sandSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: globalGoodiesOrders.take(3).map((o) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.history_rounded,
                            size: 16, color: AppColors.muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Order #${o.id} → ${o.address.streetAddress}, ${o.address.city}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// ===============================================================
/// 6. GOODIES START SELLING APPLICATION PAGE (Daily Tail Palette)
/// ===============================================================

class _GoodiesStartSellingPage extends StatefulWidget {
  const _GoodiesStartSellingPage();

  @override
  State<_GoodiesStartSellingPage> createState() =>
      _GoodiesStartSellingPageState();
}

class _GoodiesStartSellingPageState extends State<_GoodiesStartSellingPage> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _barangayCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  final _houseCtrl = TextEditingController();

  String? _province;
  String? _city;
  bool _loadingApplication = true;

  String _category = 'Dog Food & Treats';
  String _businessType = 'Individual / Hobbyist Seller';
  String _payoutMethod = 'GCash';
  bool _agreedToTerms = true;

  @override
  void initState() {
    super.initState();
    _emailCtrl.text = FirebaseAuth.instance.currentUser?.email ?? '';
    unawaited(_loadApplicationStatus());
  }

  Future<void> _loadApplicationStatus() async {
    final api = GoodiesApi();
    try {
      final application = await api.sellerApplicationStatus();
      if (application != null && mounted) {
        setState(() {
          globalSellerApplicationData = {
            'shopName': application['shopName'] ?? '',
            'owner': application['ownerName'] ?? '',
            'category': application['category'] ?? '',
            'payoutMethod': application['payoutMethod'] ?? '',
            'refNo': application['applicationId'] ?? '',
            'status': application['status'] ?? 'pending',
            'approvedShopId': application['approvedShopId'],
          };
        });
      }
    } catch (_) {
      // Keep the application form usable when the status endpoint is offline.
    } finally {
      api.close();
      if (mounted) setState(() => _loadingApplication = false);
    }
  }

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _barangayCtrl.dispose();
    _streetCtrl.dispose();
    _houseCtrl.dispose();
    super.dispose();
  }

  Future<void> _chooseBusinessLocation() async {
    final province = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(children: [
        const ListTile(title: Text('Select province')),
        ...philippineLocalities.keys.map((name) => ListTile(
              title: Text(name),
              onTap: () => Navigator.pop(context, name),
            )),
      ]),
    );
    if (province == null || !mounted) return;
    final city = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(children: [
        ListTile(title: Text('Select city / municipality in $province')),
        ...(philippineLocalities[province] ?? const <String>[]).map((name) => ListTile(
              title: Text(name),
              onTap: () => Navigator.pop(context, name),
            )),
      ]),
    );
    if (city != null && mounted) setState(() { _province = province; _city = city; });
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        Text(value,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink)),
      ],
    );
  }

  void _submitApplication() {
    if (_shopNameCtrl.text.trim().isEmpty ||
        _ownerCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _city == null ||
        _barangayCtrl.text.trim().isEmpty ||
        _streetCtrl.text.trim().isEmpty ||
        _houseCtrl.text.trim().isEmpty) {
      showToast(context, 'Complete the shop, contact, and pickup address fields.');
      return;
    }
    if (!_agreedToTerms) {
      showToast(context, 'Please confirm the seller requirements before submitting.');
      return;
    }

    final refNo = 'DT-SELLER-${math.Random().nextInt(89999) + 10000}';
    setState(() {
      globalSellerApplicationData = {
        'shopName': _shopNameCtrl.text.trim(),
        'owner': _ownerCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'category': _category,
        'businessType': _businessType,
        'payoutMethod': _payoutMethod,
        'status': 'Under Review',
        'refNo': refNo,
        'date': DateTime.now(),
      };
    });

    unawaited(() async {
      final api = GoodiesApi();
      try {
        await api.submitSellerApplication(
          applicationId: refNo,
          shopName: _shopNameCtrl.text.trim(),
          ownerName: _ownerCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          address: [
            _houseCtrl.text.trim(),
            _streetCtrl.text.trim(),
            'Brgy. ${_barangayCtrl.text.trim()}',
            _city == null ? '' : (_province == 'Metro Manila' ? '$_city, Metro Manila' : _province == 'Independent Cities' ? _city! : '$_city, $_province'),
          ].where((part) => part.trim().isNotEmpty && part != 'Brgy.').join(', '),
          category: _category,
          businessType: _businessType,
          payoutMethod: _payoutMethod,
        );
      } catch (_) {
      } finally {
        api.close();
      }
    }());

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.sand,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.storefront_rounded,
                  color: AppColors.ink, size: 36),
            ),
            const SizedBox(height: 16),
            const Text(
              'Application Submitted! 🎉',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Thank you, ${_ownerCtrl.text}! Your vendor application for "${_shopNameCtrl.text}" has been received.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.sandSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Reference #${globalSellerApplicationData!['refNo']}',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 12),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Our Goodies onboarding team will review your shop and activate your vendor portal within 24-48 hours.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Back to Goodies',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final application = globalSellerApplicationData;
    final applicationStatus = application?['status']?.toString().toLowerCase();
    final approved = applicationStatus == 'approved';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Start Selling on Goodies'),
      ),
      body: _loadingApplication && application == null
          ? const Center(child: CircularProgressIndicator())
          : application != null
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: AppColors.sand,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(approved ? Icons.verified_rounded : Icons.pending_actions_rounded,
                        color: AppColors.ink, size: 40),
                  ),
                  const SizedBox(height: 16),
                  Text(approved ? 'Welcome to Goodies!' : applicationStatus == 'rejected' ? 'Application Not Approved' : 'Application Under Review',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  if (approved) ...[
                    const SizedBox(height: 8),
                    const Text('Your seller application has been approved. Open your seller portal to add products and manage orders.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => launchUrl(Uri.parse('https://daily-tail-portal.daily-tail-profile-api.workers.dev/seller'), mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Open Seller Portal'),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'Reference #${application['refNo']}',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.sandSoft,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      children: [
                        _buildSummaryRow(
                            'Shop Name', application['shopName'] ?? ''),
                        const SizedBox(height: 6),
                        _buildSummaryRow('Applicant', application['owner'] ?? ''),
                        const SizedBox(height: 6),
                        _buildSummaryRow(
                            'Category', application['category'] ?? ''),
                        const SizedBox(height: 6),
                        _buildSummaryRow('Payout Method',
                            application['payoutMethod'] ?? ''),
                        const Divider(height: 18, color: AppColors.line),
                        Text(
                          approved ? 'Your seller access is ready.' : applicationStatus == 'rejected' ? 'Please contact Goodies support if you need more information.' : 'Estimated approval within 24 hours. We will notify you via SMS and Email.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11, color: AppColors.ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!approved) OutlinedButton(
                    onPressed: () {
                      setState(() => globalSellerApplicationData = null);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.ink),
                    ),
                    child: const Text('Submit another application'),
                  ),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  // Hero Header Banner
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.blue, AppColors.sandSoft],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.storefront_rounded,
                                color: AppColors.ink, size: 28),
                            SizedBox(width: 8),
                            Text('Become a Goodies Seller',
                                style: TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w900)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Reach over 50,000 active pet parents across the Philippines. List pet food, treats, toys, or grooming essentials with integrated courier pickup and fast payouts.',
                          style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.ink,
                              height: 1.4),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          children: const [
                            Text('✓ 0% Setup Fees',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink)),
                            Text('✓ GCash/Bank Payouts',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink)),
                            Text('✓ Express Pickup',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text('Shop Information',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),

                  TextField(
                    controller: _shopNameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Shop / Brand Name *',
                      hintText: 'e.g. Bark & Purr Organics',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  DropdownButtonFormField<String>(
                    value: _category,
                    decoration: InputDecoration(
                      labelText: 'Primary Product Category',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'Dog Food & Treats',
                          child: Text('Dog Food & Treats')),
                      DropdownMenuItem(
                          value: 'Cat Food & Care',
                          child: Text('Cat Food & Care')),
                      DropdownMenuItem(
                          value: 'Pet Grooming & Health',
                          child: Text('Pet Grooming & Health')),
                      DropdownMenuItem(
                          value: 'Toys & Accessories',
                          child: Text('Toys & Accessories')),
                      DropdownMenuItem(
                          value: 'Pet Beds & Housing',
                          child: Text('Pet Beds & Housing')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _category = v);
                    },
                  ),
                  const SizedBox(height: 10),

                  DropdownButtonFormField<String>(
                    value: _businessType,
                    decoration: InputDecoration(
                      labelText: 'Business Entity Type',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'Individual / Hobbyist Seller',
                          child: Text('Individual / Pet Artisan')),
                      DropdownMenuItem(
                          value: 'DTI Registered Sole Proprietor',
                          child: Text('DTI Registered Business')),
                      DropdownMenuItem(
                          value: 'SEC Registered Corporation',
                          child: Text('SEC Corporation')),
                      DropdownMenuItem(
                          value: 'Veterinary Clinic or Pharmacy',
                          child: Text('Veterinary Clinic')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _businessType = v);
                    },
                  ),
                  const SizedBox(height: 18),

                  const Text('Owner & Contact Details',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),

                  TextField(
                    controller: _ownerCtrl,
                    decoration: InputDecoration(
                      labelText: 'Owner / Contact Person *',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Contact Phone Number *',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  InkWell(
                    onTap: _chooseBusinessLocation,
                    child: InputDecorator(
                      decoration: InputDecoration(labelText: 'Province and City *', prefixIcon: const Icon(Icons.location_on_outlined), filled: true, fillColor: AppColors.sandSoft, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
                      child: Text(_city == null ? 'Choose province and city' : (_province == 'Metro Manila' ? '$_city, Metro Manila' : _province == 'Independent Cities' ? _city! : '$_city, $_province')),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final entry in [
                    (_barangayCtrl, 'Barangay *', 'Enter barangay'),
                    (_streetCtrl, 'Street *', 'Enter street'),
                    (_houseCtrl, 'House / Building No. *', 'Enter house or building number'),
                  ]) ...[
                    TextField(controller: entry.$1, decoration: InputDecoration(labelText: entry.$2, hintText: entry.$3, filled: true, fillColor: AppColors.sandSoft, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 18),

                  const Text('Preferred Payout Account',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),

                  DropdownButtonFormField<String>(
                    value: _payoutMethod,
                    decoration: InputDecoration(
                      labelText: 'Payout Method',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'GCash',
                          child: Text('GCash (Instant Payout)')),
                      DropdownMenuItem(
                          value: 'Maya', child: Text('Maya Wallet')),
                      DropdownMenuItem(
                          value: 'Bank Transfer (BDO / BPI / UnionBank)',
                          child: Text('Bank Transfer (PESONet / InstaPay)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _payoutMethod = v);
                    },
                  ),
                  const SizedBox(height: 14),

                  CheckboxListTile(
                    value: _agreedToTerms,
                    onChanged: (v) =>
                        setState(() => _agreedToTerms = v ?? true),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.ink,
                    title: const Text(
                      'I certify that products meet Philippine Pet Safety & Animal Welfare standards.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _submitApplication,
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Submit Seller Application',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w900)),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}
