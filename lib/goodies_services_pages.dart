part of 'pet_shop_page.dart';

/// ===============================================================
/// GOODIES ORDERS & TRACKING MODELS & GLOBAL STATE
/// ===============================================================

enum GoodiesOrderStatus {
  processing,
  beingDelivered,
  delivered,
}

class GoodiesOrderItem {
  final String productId;
  final String name;
  final String imageAsset;
  final double price;
  final int quantity;
  final String packageSize;
  final String sellerName;

  GoodiesOrderItem({
    required this.productId,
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
    required this.address,
    this.courierName = 'Daily Tail Express',
    this.trackingNumber = '',
    required this.sellerName,
    this.trackingLogs = const [],
  });

  String get statusText {
    switch (status) {
      case GoodiesOrderStatus.processing:
        return 'Processing';
      case GoodiesOrderStatus.beingDelivered:
        return 'Being Delivered';
      case GoodiesOrderStatus.delivered:
        return 'Delivered';
    }
  }

  Color get statusColor => AppColors.ink;

  Color get statusBgColor {
    switch (status) {
      case GoodiesOrderStatus.processing:
        return AppColors.sand;
      case GoodiesOrderStatus.beingDelivered:
        return AppColors.blue;
      case GoodiesOrderStatus.delivered:
        return AppColors.peach;
    }
  }

  Color get statusDotColor {
    switch (status) {
      case GoodiesOrderStatus.processing:
        return AppColors.bdayDot;
      case GoodiesOrderStatus.beingDelivered:
        return AppColors.goalDot;
      case GoodiesOrderStatus.delivered:
        return AppColors.actDot;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case GoodiesOrderStatus.processing:
        return Icons.hourglass_top_rounded;
      case GoodiesOrderStatus.beingDelivered:
        return Icons.local_shipping_rounded;
      case GoodiesOrderStatus.delivered:
        return Icons.check_circle_rounded;
    }
  }
}

/// Global list of orders with realistic initial orders demonstrating all 3 states
final List<GoodiesOrder> globalGoodiesOrders = [
  GoodiesOrder(
    id: 'DT-84192',
    orderDate: DateTime.now().subtract(const Duration(hours: 4)),
    status: GoodiesOrderStatus.beingDelivered,
    sellerName: 'ORIJEN Official Philippines',
    courierName: 'Daily Tail Express',
    trackingNumber: 'DTE-PH-992014',
    subtotal: 5999.00,
    shippingFee: 0.00,
    discount: 150.00,
    totalAmount: 5849.00,
    paymentMethod: 'GCash',
    address: activeDeliveryAddress.copyWith(),
    items: [
      GoodiesOrderItem(
        productId: 'p1',
        name: 'ORIJEN Amazing Grains Fit & Trim',
        imageAsset: 'assets/images/pet_shop/orijen.png',
        price: 5999.00,
        quantity: 1,
        packageSize: '22.5 lb bag',
        sellerName: 'ORIJEN Official Philippines',
      ),
    ],
    trackingLogs: [
      'Parcel is out for delivery with courier rider Mark V. (0917 555 4321)',
      'Arrived at Imus Cavite Delivery Sorting Hub',
      'Departed Metro Manila Central Logistics Hub',
      'Parcel picked up from seller warehouse',
      'Order placed and payment verified via GCash',
    ],
  ),
  GoodiesOrder(
    id: 'DT-85031',
    orderDate: DateTime.now().subtract(const Duration(hours: 1)),
    status: GoodiesOrderStatus.processing,
    sellerName: 'Royal Canin Flagship',
    courierName: 'Daily Tail Express',
    trackingNumber: 'DTE-PH-993412',
    subtotal: 1080.00,
    shippingFee: 120.00,
    discount: 100.00,
    totalAmount: 1100.00,
    paymentMethod: 'Cash on Delivery (COD)',
    address: activeDeliveryAddress.copyWith(),
    items: [
      GoodiesOrderItem(
        productId: 'p2',
        name: 'Eukanuba Premium Performance Puppy Pro',
        imageAsset: 'assets/images/pet_shop/eukanuba.png',
        price: 2899.00,
        quantity: 1,
        packageSize: '14 lb bag',
        sellerName: 'Eukanuba Official PH',
      ),
    ],
    trackingLogs: [
      'Seller is preparing package for courier dispatch',
      'Order confirmed via Cash on Delivery',
      'Order successfully received by shop system',
    ],
  ),
  GoodiesOrder(
    id: 'DT-79105',
    orderDate: DateTime.now().subtract(const Duration(days: 3)),
    status: GoodiesOrderStatus.delivered,
    sellerName: 'Daily Tail Pet Haven',
    courierName: 'Daily Tail Express',
    trackingNumber: 'DTE-PH-981240',
    subtotal: 2499.00,
    shippingFee: 0.00,
    discount: 200.00,
    totalAmount: 2299.00,
    paymentMethod: 'Maya',
    address: activeDeliveryAddress.copyWith(),
    items: [
      GoodiesOrderItem(
        productId: 'bed_1',
        name: 'Barkify Premium Orthopedic Memory Foam Pet Bed',
        imageAsset: 'assets/images/pet_shop/orijen.png',
        price: 2499.00,
        quantity: 1,
        packageSize: 'Large (36" x 28")',
        sellerName: 'Daily Tail Pet Haven',
      ),
    ],
    trackingLogs: [
      'Delivered successfully · Signed by Yuri Enriquez',
      'Rider is approaching delivery destination',
      'Parcel out for delivery with Daily Tail Express',
      'Arrived at local distribution station',
      'Shipped from seller warehouse',
    ],
  ),
];

/// ===============================================================
/// GOODIES MESSAGES & CHAT MODELS & GLOBAL STATE
/// ===============================================================

class GoodiesChatMessage {
  final String sender; // 'user' or 'seller'
  final String text;
  final DateTime timestamp;

  GoodiesChatMessage({
    required this.sender,
    required this.text,
    required this.timestamp,
  });
}

class GoodiesChatThread {
  final String id;
  final String sellerName;
  final String sellerAvatar;
  final String? relatedOrderId;
  final String? relatedProductName;
  final String? relatedProductImage;
  final double? relatedProductPrice;
  final List<GoodiesChatMessage> messages;
  int unreadCount;
  DateTime lastTimestamp;

  GoodiesChatThread({
    required this.id,
    required this.sellerName,
    this.sellerAvatar = '',
    this.relatedOrderId,
    this.relatedProductName,
    this.relatedProductImage,
    this.relatedProductPrice,
    required this.messages,
    this.unreadCount = 0,
    required this.lastTimestamp,
  });
}

final List<GoodiesChatThread> globalGoodiesChatThreads = [
  GoodiesChatThread(
    id: 't_orijen',
    sellerName: 'ORIJEN Official Philippines',
    relatedOrderId: '#DT-84192',
    relatedProductName: 'ORIJEN Amazing Grains Fit & Trim',
    relatedProductImage: 'assets/images/pet_shop/orijen.png',
    relatedProductPrice: 5999.00,
    unreadCount: 1,
    lastTimestamp: DateTime.now().subtract(const Duration(minutes: 32)),
    messages: [
      GoodiesChatMessage(
        sender: 'seller',
        text: 'Hello Yuri! 👋 Thank you for purchasing ORIJEN Amazing Grains (Order #DT-84192). Your order has been packed securely and is out for delivery with Daily Tail Express courier! 🐾',
        timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      GoodiesChatMessage(
        sender: 'user',
        text: 'Awesome! Thank you so much. What is the recommended transition period for this food?',
        timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      GoodiesChatMessage(
        sender: 'seller',
        text: 'Great question! We recommend a 7-day gradual mix: 25% ORIJEN for days 1-2, 50% for days 3-4, 75% for days 5-6, and 100% by day 7. Let us know if you have any questions! ✨',
        timestamp: DateTime.now().subtract(const Duration(minutes: 32)),
      ),
    ],
  ),
  GoodiesChatThread(
    id: 't_royalcanin',
    sellerName: 'Royal Canin Flagship',
    relatedOrderId: '#DT-85031',
    relatedProductName: 'Eukanuba Premium Performance Puppy Pro',
    relatedProductImage: 'assets/images/pet_shop/eukanuba.png',
    relatedProductPrice: 2899.00,
    unreadCount: 1,
    lastTimestamp: DateTime.now().subtract(const Duration(minutes: 50)),
    messages: [
      GoodiesChatMessage(
        sender: 'seller',
        text: 'Hi Yuri! We have received your order #DT-85031. Our team is currently preparing your puppy formula batch with fresh shelf life until 2027. We will notify you once dispatched! 🐶',
        timestamp: DateTime.now().subtract(const Duration(minutes: 50)),
      ),
    ],
  ),
  GoodiesChatThread(
    id: 't_dailytail',
    sellerName: 'Daily Tail Pet Haven',
    relatedOrderId: '#DT-79105',
    relatedProductName: 'Barkify Premium Orthopedic Memory Foam Pet Bed',
    relatedProductImage: 'assets/images/pet_shop/orijen.png',
    relatedProductPrice: 2499.00,
    unreadCount: 0,
    lastTimestamp: DateTime.now().subtract(const Duration(days: 2)),
    messages: [
      GoodiesChatMessage(
        sender: 'seller',
        text: 'Hi pet parent! Your orthopedic bed #DT-79105 has been marked as delivered. We hope your fur baby enjoys supreme comfort! Don\'t forget to leave a review for extra Goodies coins! 🐾',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ],
  ),
];

/// Helper to open or create a chat thread with a seller
void _openSellerChatPage(
  BuildContext context, {
  required String sellerName,
  _ShopProduct? product,
  String? orderId,
}) {
  GoodiesChatThread thread;
  try {
    thread = globalGoodiesChatThreads.firstWhere(
      (t) => t.sellerName.toLowerCase() == sellerName.toLowerCase(),
    );
  } catch (_) {
    thread = GoodiesChatThread(
      id: 'thread_${DateTime.now().millisecondsSinceEpoch}',
      sellerName: sellerName,
      relatedProductName: product?.name,
      relatedProductImage: product?.imageAsset,
      relatedProductPrice: product?.price,
      relatedOrderId: orderId,
      unreadCount: 0,
      lastTimestamp: DateTime.now(),
      messages: [
        GoodiesChatMessage(
          sender: 'seller',
          text: 'Hello! Welcome to $sellerName on Daily Tail Goodies. How can we help you and your fur baby today? 🐾',
          timestamp: DateTime.now(),
        ),
      ],
    );
    globalGoodiesChatThreads.insert(0, thread);
  }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => _GoodiesChatDetailPage(
        thread: thread,
        product: product,
      ),
    ),
  );
}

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
      .where((o) => o.status != GoodiesOrderStatus.delivered)
      .length;
  final totalUnread = globalGoodiesChatThreads.fold<int>(
      0, (sum, t) => sum + t.unreadCount);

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
      bgColor: AppColors.blue,
      iconColor: const Color(0xFF1A1A1A),
                badgeText: totalUnread > 0 ? '$totalUnread' : null,
                badgeColor: AppColors.alertDot,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _GoodiesMessagesPage()),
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
  required VoidCallback onChatPressed,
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          product.sellerName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded,
                          color: AppColors.goalDot, size: 16),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.goalDot,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Active now · ${product.sellerLocation}',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Seller Statistics Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSellerStatColumn('Rating', '${product.sellerRating} ★',
                  AppColors.bdayDot),
              Container(width: 1, height: 26, color: AppColors.line),
              _buildSellerStatColumn(
                  'Response', product.sellerResponseRate, AppColors.ink),
              Container(width: 1, height: 26, color: AppColors.line),
              _buildSellerStatColumn(
                  'Followers', product.sellerFollowers, AppColors.ink),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Action Buttons Row
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onChatPressed,
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                label: const Text('Chat Seller',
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
                onPressed: () {
                  _showSellerStoreSheet(context, product);
                },
                icon: const Icon(Icons.store_rounded, size: 16),
                label: const Text('Visit Store',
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
        const SizedBox(height: 10),

        // Trust Badges
        const Row(
          children: [
            Icon(Icons.shield_outlined, size: 15, color: AppColors.ink),
            SizedBox(width: 5),
            Expanded(
              child: Text(
                '100% Authentic Goodies · Daily Tail Verified Partner',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _buildSellerStatColumn(String label, String value, Color valueColor) {
  return Column(
    children: [
      Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: valueColor,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        label,
        style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
      ),
    ],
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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<GoodiesOrder> _getFilteredOrders(int tabIndex) {
    switch (tabIndex) {
      case 1:
        return globalGoodiesOrders
            .where((o) => o.status == GoodiesOrderStatus.processing)
            .toList();
      case 2:
        return globalGoodiesOrders
            .where((o) => o.status == GoodiesOrderStatus.beingDelivered)
            .toList();
      case 3:
        return globalGoodiesOrders
            .where((o) => o.status == GoodiesOrderStatus.delivered)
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
                'Paid via ${order.paymentMethod}',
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    _openSellerChatPage(
                      context,
                      sellerName: order.sellerName,
                      orderId: order.id,
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                      size: 15),
                  label: const Text('Message Seller',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _showOrderTrackingSheet(order),
                  icon: const Icon(Icons.local_shipping_outlined, size: 15),
                  label: const Text('Track Order',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blueSoft,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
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
/// 3. GOODIES MESSAGES PAGE & CHAT DETAIL PAGE (Daily Tail Palette)
/// ===============================================================

class _GoodiesMessagesPage extends StatefulWidget {
  const _GoodiesMessagesPage();

  @override
  State<_GoodiesMessagesPage> createState() => _GoodiesMessagesPageState();
}

class _GoodiesMessagesPageState extends State<_GoodiesMessagesPage> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final threads = globalGoodiesChatThreads.where((t) {
      if (_searchQuery.isEmpty) return true;
      return t.sellerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (t.relatedOrderId != null &&
              t.relatedOrderId!
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()));
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search seller or order number…',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: AppColors.sandSoft,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: threads.isEmpty
                ? const Center(
                    child: Text('No messages found',
                        style: TextStyle(color: AppColors.muted)),
                  )
                : ListView.separated(
                    itemCount: threads.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AppColors.line),
                    itemBuilder: (ctx, i) {
                      final t = threads[i];
                      final lastMsg = t.messages.isNotEmpty
                          ? t.messages.last.text
                          : 'No messages yet';
                      return ListTile(
                        onTap: () {
                          setState(() => t.unreadCount = 0);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _GoodiesChatDetailPage(thread: t),
                            ),
                          ).then((_) => setState(() {}));
                        },
                        leading: Stack(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: AppColors.blue,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.storefront_rounded,
                                  color: AppColors.ink),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: AppColors.goalDot,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.sellerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (t.relatedOrderId != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.sandSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  t.relatedOrderId!,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Text(
                          lastMsg,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: t.unreadCount > 0
                                ? FontWeight.w800
                                : FontWeight.normal,
                            color: t.unreadCount > 0
                                ? AppColors.ink
                                : AppColors.muted,
                          ),
                        ),
                        trailing: t.unreadCount > 0
                            ? Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppColors.alertDot,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${t.unreadCount}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900),
                                ),
                              )
                            : const Icon(Icons.chevron_right_rounded,
                                color: AppColors.muted),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _GoodiesChatDetailPage extends StatefulWidget {
  final GoodiesChatThread thread;
  final _ShopProduct? product;

  const _GoodiesChatDetailPage({
    required this.thread,
    this.product,
  });

  @override
  State<_GoodiesChatDetailPage> createState() => _GoodiesChatDetailPageState();
}

class _GoodiesChatDetailPageState extends State<_GoodiesChatDetailPage> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      widget.thread.messages.add(
        GoodiesChatMessage(
          sender: 'user',
          text: text,
          timestamp: DateTime.now(),
        ),
      );
      widget.thread.lastTimestamp = DateTime.now();
    });
    _msgController.clear();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });

    // Simulated responsive reply from seller
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        widget.thread.messages.add(
          GoodiesChatMessage(
            sender: 'seller',
            text: 'Thank you for reaching out! We received your inquiry and our shop team will assist you shortly. 🐾✨',
            timestamp: DateTime.now(),
          ),
        );
      });
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final prodName = widget.product?.name ?? widget.thread.relatedProductName;
    final prodImg =
        widget.product?.imageAsset ?? widget.thread.relatedProductImage;
    final prodPrice = widget.product?.price ?? widget.thread.relatedProductPrice;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.storefront_rounded,
                  color: AppColors.ink, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.thread.sellerName,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w900),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text('Active Now · Verified Seller',
                      style: TextStyle(
                          fontSize: 10.5, color: AppColors.goalDot)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Pinned Product / Order Context Banner
          if (prodName != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: AppColors.sandSoft,
              child: Row(
                children: [
                  if (prodImg != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 40,
                        height: 40,
                        color: Colors.white,
                        child: Image.asset(prodImg, fit: BoxFit.contain),
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          prodName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                        if (prodPrice != null)
                          Text(_shopPrice(prodPrice),
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.ink)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      _msgController.text =
                          'Hi! Is $prodName available in stock?';
                    },
                    child: const Text('Inquire',
                        style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),

          // Messages List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: widget.thread.messages.length,
              itemBuilder: (ctx, i) {
                final m = widget.thread.messages[i];
                final isMe = m.sender == 'user';
                return Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.76,
                    ),
                    decoration: BoxDecoration(
                      color: isMe ? AppColors.ink : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMe ? 16 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 16),
                      ),
                      border: isMe ? null : Border.all(color: AppColors.line),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.ink.withOpacity(0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      m.text,
                      style: TextStyle(
                        fontSize: 13,
                        color: isMe ? Colors.white : AppColors.ink,
                        height: 1.35,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Message Input Field
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Message seller…',
                        filled: true,
                        fillColor: AppColors.sandSoft,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.ink,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 20),
                    ),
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
      activeDeliveryAddress.recipientName = addr.recipientName;
      activeDeliveryAddress.phoneNumber = addr.phoneNumber;
      activeDeliveryAddress.streetAddress = addr.streetAddress;
      activeDeliveryAddress.city = addr.city;
      activeDeliveryAddress.postalCode = addr.postalCode;
      activeDeliveryAddress.deliveryNotes = addr.deliveryNotes;
      activeDeliveryAddress.label = 'Address';
    });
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
              onTap: () => _selectAddress(addr, idx),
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
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18, color: isDark ? Colors.white70 : AppColors.ink),
                      tooltip: 'Edit address',
                      onPressed: () => _openAddressEditor(address: addr, isNew: false),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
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
  final _ownerCtrl = TextEditingController(text: 'Yuri Enriquez');
  final _phoneCtrl = TextEditingController(text: '0997 760 1917');
  final _emailCtrl = TextEditingController(text: 'yuri@dailytail.ph');
  final _addressCtrl = TextEditingController(text: 'Imus City, Cavite');

  String _category = 'Dog Food & Treats';
  String _businessType = 'Individual / Hobbyist Seller';
  String _payoutMethod = 'GCash';
  bool _agreedToTerms = true;

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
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
    if (_shopNameCtrl.text.trim().isEmpty) {
      showToast(context, 'Please enter your Shop Name');
      return;
    }

    setState(() {
      globalSellerApplicationData = {
        'shopName': _shopNameCtrl.text.trim(),
        'owner': _ownerCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'category': _category,
        'businessType': _businessType,
        'payoutMethod': _payoutMethod,
        'status': 'Under Review',
        'refNo': 'DT-SELLER-${math.Random().nextInt(89999) + 10000}',
        'date': DateTime.now(),
      };
    });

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Start Selling on Goodies'),
      ),
      body: application != null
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
                    child: const Icon(Icons.pending_actions_rounded,
                        color: AppColors.ink, size: 40),
                  ),
                  const SizedBox(height: 16),
                  const Text('Application Under Review',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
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
                        const Text(
                          'Estimated approval within 24 hours. We will notify you via SMS and Email.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11, color: AppColors.ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton(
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
                    controller: _addressCtrl,
                    decoration: InputDecoration(
                      labelText: 'Pickup City / Warehouse Address *',
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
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
