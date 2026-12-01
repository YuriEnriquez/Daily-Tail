import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'goodies_api.dart';
import 'main.dart';
import 'user_data_api.dart';
import 'reminder_notifications.dart';
import 'philippine_localities.dart';
import 'carto_config.dart';

part 'goodies_services_pages.dart';

/// ===============================================================
/// DELIVERY DESTINATION & RECIPIENT MODEL
/// ===============================================================
class DeliveryAddress {
  String id;
  String recipientName;
  String phoneNumber;
  String streetAddress;
  String city;
  String postalCode;
  String deliveryNotes;
  String label; // 'Home', 'Work', 'Pet Daycare'
  double? latitude;
  double? longitude;

  DeliveryAddress({
    String? id,
    required this.recipientName,
    required this.phoneNumber,
    required this.streetAddress,
    required this.city,
    this.postalCode = '1100',
    this.deliveryNotes = 'Ring doorbell twice, dogs might bark! 🐾',
    this.label = 'Home',
    this.latitude,
    this.longitude,
  }) : id = id ?? 'addr-${DateTime.now().microsecondsSinceEpoch}';

  bool get isEmpty =>
      recipientName.trim().isEmpty ||
      phoneNumber.trim().isEmpty ||
      streetAddress.trim().isEmpty ||
      city.trim().isEmpty || latitude == null || longitude == null;

  String get fullAddress {
    final parts = [streetAddress.trim(), city.trim()]
        .where((p) => p.isNotEmpty)
        .toList();
    return parts.join(', ');
  }

  DeliveryAddress copyWith({
    String? recipientName,
    String? phoneNumber,
    String? streetAddress,
    String? city,
    String? postalCode,
    String? deliveryNotes,
    String? label,
    double? latitude,
    double? longitude,
  }) {
    return DeliveryAddress(
      id: id,
      recipientName: recipientName ?? this.recipientName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      streetAddress: streetAddress ?? this.streetAddress,
      city: city ?? this.city,
      postalCode: postalCode ?? this.postalCode,
      deliveryNotes: deliveryNotes ?? this.deliveryNotes,
      label: label ?? this.label,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) => DeliveryAddress(
        id: json['id'] as String?,
        recipientName: json['recipientName'] as String? ?? '',
        phoneNumber: json['phoneNumber'] as String? ?? '',
        streetAddress: json['streetAddress'] as String? ?? '',
        city: json['city'] as String? ?? '',
        postalCode: json['postalCode'] as String? ?? '',
        deliveryNotes: json['deliveryNotes'] as String? ?? '',
        label: json['label'] as String? ?? 'Home',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson({bool isDefault = false}) => {
        'id': id,
        'recipientName': recipientName,
        'phoneNumber': phoneNumber,
        'streetAddress': streetAddress,
        'city': city,
        'postalCode': postalCode,
        'deliveryNotes': deliveryNotes,
        'label': label,
        'isDefault': isDefault,
        'latitude': latitude,
        'longitude': longitude,
      };
}

// Global active delivery destination across Pet Shop, Cart, and Checkout
final DeliveryAddress activeDeliveryAddress = DeliveryAddress(
  recipientName: '',
  phoneNumber: '',
  streetAddress: '',
  city: '',
  postalCode: '',
  deliveryNotes: '',
  label: 'Address',
);

final List<DeliveryAddress> savedDeliveryAddresses = [];
int defaultDeliveryAddressIndex = -1;
int selectedDeliveryAddressIndex = -1;

class _PhilippinePhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 11) digits = digits.substring(0, 11);
    final formatted = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 4 || i == 7) formatted.write(' ');
      formatted.write(digits[i]);
    }
    final text = formatted.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// ===============================================================
/// PRODUCT REVIEW MODEL
/// ===============================================================
class ProductReview {
  final String id;
  final String reviewerName;
  final String petInfo;
  final double rating;
  final String date;
  final String comment;
  final bool verifiedPurchase;
  int helpfulCount;
  bool isHelpfulByMe;
  final List<String> tags;

  ProductReview({
    required this.id,
    required this.reviewerName,
    required this.petInfo,
    required this.rating,
    required this.date,
    required this.comment,
    this.verifiedPurchase = true,
    this.helpfulCount = 0,
    this.isHelpfulByMe = false,
    this.tags = const [],
  });
}

/// ===============================================================
/// SHOP MODEL
/// ===============================================================
class _GoodiesShop {
  final String id;
  final String name;
  final String location;
  final String description;
  final bool isOfficial;
  final String badge;
  final int productCount;

  const _GoodiesShop({
    required this.id,
    required this.name,
    required this.location,
    this.description = '',
    this.isOfficial = true,
    this.badge = '',
    this.productCount = 0,
  });

  factory _GoodiesShop.fromJson(Map<String, dynamic> json) {
    return _GoodiesShop(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Goodies Shop',
      location: json['location'] as String? ?? 'Metro Manila, PH',
      description: json['description'] as String? ?? '',
      isOfficial: json['isOfficial'] == true || json['isOfficial'] == 1,
      badge: json['badge'] as String? ?? '',
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
    );
  }
}

const List<_GoodiesShop> _defaultGoodiesShops = [
  _GoodiesShop(
    id: 'orijen-official-ph',
    name: 'ORIJEN Official Philippines',
    location: 'Taguig City, Metro Manila',
    description: 'Authorized ORIJEN & biologically appropriate pet nutrition store.',
    badge: 'OFFICIAL STORE',
  ),
  _GoodiesShop(
    id: 'daily-tail-haven',
    name: 'Daily Tail Pet Haven',
    location: 'Metro Manila, PH',
    description: 'Official Daily Tail curated nutrition, wellness, and care essentials.',
    badge: 'DAILY TAIL',
  ),
  _GoodiesShop(
    id: 'pet-warehouse-ph',
    name: 'Pet Warehouse PH',
    location: 'Makati City, Metro Manila',
    description: 'Trusted pet specialty store for food, toys, crates, and slow feeders.',
    badge: 'PARTNER SHOP',
  ),
  _GoodiesShop(
    id: 'pet-friendlys-ph',
    name: "Pet Friendly's PH",
    location: 'Quezon City, Metro Manila',
    description: 'Specialty pet nutrition and natural freerun formulas.',
    badge: 'PARTNER SHOP',
  ),
];

List<_GoodiesShop> _goodiesShops = List.from(_defaultGoodiesShops);

/// ===============================================================
/// SHOP PRODUCT MODEL
/// ===============================================================
class _ShopProduct {
  final String id;
  final String shopId;
  final String name;
  final String category;
  final String description;
  final String details;
  final String packageSize;
  final String imageAsset;
  final List<String> images;
  final String productUrl;
  final double price;
  final double originalPrice;
  final bool inStock;
  final String? badge;
  final List<ProductReview> reviews;
  final String sellerName;
  final String sellerLocation;
  final bool isOfficialSeller;

  const _ShopProduct({
    required this.id,
    this.shopId = 'daily-tail-haven',
    required this.name,
    required this.category,
    required this.description,
    required this.details,
    required this.packageSize,
    required this.imageAsset,
    this.images = const [],
    required this.productUrl,
    required this.price,
    required this.originalPrice,
    this.inStock = true,
    this.badge,
    this.reviews = const [],
    this.sellerName = 'Daily Tail Pet Haven',
    this.sellerLocation = 'Metro Manila, PH',
    this.isOfficialSeller = true,
  });

  factory _ShopProduct.fromJson(Map<String, dynamic> json) {
    final rawReviews = json['reviews'] as List? ?? const [];
    final parsedReviews = rawReviews
        .whereType<Map<String, dynamic>>()
        .map(
          (r) => ProductReview(
            id: r['id'] as String? ?? '',
            reviewerName: r['reviewerName'] as String? ?? 'Pet Parent',
            petInfo: r['petInfo'] as String? ?? '',
            rating: (r['rating'] as num?)?.toDouble() ?? 5.0,
            date: _formatReviewDate(r['date'] as String?),
            comment: r['comment'] as String? ?? '',
            verifiedPurchase: true,
            tags: (r['tags'] as List? ?? const [])
                .map((t) => t.toString())
                .toList(),
          ),
        )
        .toList();

    return _ShopProduct(
      id: json['id'] as String? ?? '',
      shopId: json['shopId'] as String? ?? 'daily-tail-haven',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'Dog Food',
      description: json['description'] as String? ?? '',
      details: json['details'] as String? ?? '',
      packageSize: json['packageSize'] as String? ?? '',
      imageAsset: json['imageAsset'] as String? ?? '',
      images: (json['images'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      productUrl: json['productUrl'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      originalPrice: (json['originalPrice'] as num?)?.toDouble() ?? 0,
      inStock: json['inStock'] == true || json['inStock'] == 1,
      badge: json['badge'] as String?,
      reviews: parsedReviews,
      sellerName: json['sellerName'] as String? ?? 'Daily Tail Pet Haven',
      sellerLocation: json['sellerLocation'] as String? ?? 'Metro Manila, PH',
      isOfficialSeller:
          json['isOfficialSeller'] == true || json['isOfficialSeller'] == 1,
    );
  }
}

Widget _productPhoto(
  _ShopProduct product, {
  BoxFit fit = BoxFit.contain,
  String? imageData,
}) {
  final selectedImage = imageData ??
      (product.images.isNotEmpty ? product.images.first : null);
  if (selectedImage != null) {
    final data = selectedImage;
    final comma = data.indexOf(',');
    if (data.startsWith('data:image/') && comma >= 0) {
      try {
        return Image.memory(
          base64Decode(data.substring(comma + 1)),
          fit: fit,
          errorBuilder: (_, _, _) => const Icon(
            Icons.image_not_supported_outlined,
            color: AppColors.muted,
            size: 36,
          ),
        );
      } catch (_) {
        // Use the bundled fallback if an older or malformed server record arrives.
      }
    }
  }
  return Image.asset(
    product.imageAsset,
    fit: fit,
    errorBuilder: (_, _, _) => const Icon(
      Icons.image_not_supported_outlined,
      color: AppColors.muted,
      size: 36,
    ),
  );
}

String _formatReviewDate(String? raw) {
  if (raw == null || raw.isEmpty) return 'Recently';
  final dt = DateTime.tryParse(raw);
  if (dt == null) return raw;
  return '${dt.month}/${dt.day}/${dt.year}';
}

String _shopPrice(num value) =>
    value <= 0 ? 'See store' : '₱${value.toStringAsFixed(2)}';

double _shopProductRating(_ShopProduct product) {
  final reviews = _displayReviews(product);
  if (reviews.isEmpty) return 0;
  return reviews.fold<double>(0, (sum, review) => sum + review.rating) /
      reviews.length;
}

List<ProductReview> _displayReviews(_ShopProduct product) {
  return List<ProductReview>.from(product.reviews);
}

/// ===============================================================
/// CURATED PRODUCT CATALOG (FALLBACK WHEN OFFLINE; PRIMARY SOURCE IS D1)
/// ===============================================================
final List<_ShopProduct> _defaultShopProducts = [
  _ShopProduct(
    id: 'p1',
    name: 'ORIJEN Amazing Grains Fit & Trim',
    category: 'Dog Food',
    description: 'High-protein dry dog food · 22.5 lb bag',
    details:
        'A weight-management dry food featuring a WholePrey-style recipe. Includes prebiotics, probiotics and fiber for digestive health, plus omega-3 and omega-6 fatty acids for skin and coat support. Biologically appropriate for adult dogs.',
    packageSize: '22.5 lb bag',
    imageAsset: 'assets/images/pet_shop/orijen.png',
    productUrl:
        'https://www.chewy.com/orijen-amazing-grains-fit-trim-adult/dp/1106942',
    price: 5999.00,
    originalPrice: 6599.00,
    badge: 'TOP SELLER',
    sellerName: 'ORIJEN Official Philippines',
    sellerLocation: 'Taguig City, Metro Manila',
    isOfficialSeller: true,
  ),
  _ShopProduct(
    id: 'p2',
    name: 'Eukanuba Premium Performance Puppy Pro',
    category: 'Dog Food',
    description: 'Chicken dry puppy food · 14 lb bag',
    details:
        'Complete nutrition for athletic, highly active puppies up to 15 months. The formula provides 28% minimum protein, 18% minimum fat, DHA for brain development, plus glucosamine and chondroitin for healthy joint development.',
    packageSize: '14 lb bag',
    imageAsset: 'assets/images/pet_shop/eukanuba.png',
    productUrl:
        'https://www.chewy.com/eukanuba-premium-performance-puppy/dp/5207470',
    price: 2899.00,
    originalPrice: 3200.00,
    badge: 'VET CHOICE',
  ),
  _ShopProduct(
    id: 'p3',
    name: 'Pedigree Complete Nutrition Grilled Steak & Veg',
    category: 'Dog Food',
    description: 'Adult dry dog food · 40 lb bag',
    details:
        'Complete and balanced adult dog kibble made with 36 vitamins, minerals and amino acids. Enriched with protein for lean muscle, prebiotic fiber for digestion, and omega-6 and zinc for healthy skin and radiant coat.',
    packageSize: '40 lb bag',
    imageAsset: 'assets/images/pet_shop/pedigree.png',
    productUrl:
        'https://www.chewy.com/pedigree-complete-nutrition-grilled/dp/3969182',
    price: 1499.00,
    originalPrice: 1750.00,
    badge: 'BEST VALUE',
  ),
  _ShopProduct(
    id: 'p4',
    name: 'IAMS Proactive Health Healthy Adult Chicken',
    category: 'Cat Food',
    description: 'Chicken dry cat food · 16 lb bag',
    details:
        'Real farm-raised chicken is the #1 ingredient. Formulated to support digestive health with prebiotics and beet pulp, vital organs, strong immune system, and a silky coat with omega-6 fatty acids.',
    packageSize: '16 lb bag',
    imageAsset: 'assets/images/pet_shop/iams_chicken.png',
    productUrl:
        'https://www.chewy.com/iams-proactive-health-healthy-adult/dp/121251',
    price: 1899.00,
    originalPrice: 2199.00,
    badge: 'POPULAR',
  ),
  _ShopProduct(
    id: 'p5',
    name: 'IAMS Proactive Health Indoor Weight & Hairball',
    category: 'Cat Food',
    description: 'Chicken & turkey dry cat food · 22 lb bag',
    details:
        'Indoor adult cat kibble formulated to support healthy weight and eliminate hairballs naturally. Chicken is the first ingredient; includes L-carnitine to burn fat and a proprietary fiber blend.',
    packageSize: '22 lb bag',
    imageAsset: 'assets/images/pet_shop/iams_turkey.png',
    productUrl:
        'https://www.chewy.com/iams-proactive-health-indoor-weight/dp/121284',
    price: 2229.00,
    originalPrice: 2550.00,
    badge: 'HAIRBALL CARE',
  ),
  _ShopProduct(
    id: 'p6',
    name: 'Taste of the Wild Feline Rocky Mountain',
    category: 'Cat Food',
    description: 'Roasted venison & smoked salmon grain-free dry food',
    details:
        'A grain-free, all-life-stages cat recipe featuring 42% protein from roasted venison and ocean salmon. Packed with taurine, antioxidants from real berries, and proprietary probiotics.',
    packageSize: '2 kg bag',
    imageAsset: 'assets/images/pet_shop/taste_of_the_wild.jpg',
    productUrl:
        'https://www.petwarehouse.ph/cat/taste-of-the-wild-feline-rocky-mountain-with-roasted-venison-smoked-salmon-grain-free-cat-dry-food.html',
    price: 950.00,
    originalPrice: 1100.00,
    badge: 'GRAIN FREE',
  ),
  _ShopProduct(
    id: 'p7',
    name: 'Kit Cat Chicken Cuisine',
    category: 'Cat Food',
    description: 'Adult cat dry food with chicken & enzymes',
    details:
        'Complete adult cat food formulated for urinary tract care and hairball control. Features omega-3 and omega-6 fatty acids, taurine, prebiotics, and added enzymes with zero pork and zero lard.',
    packageSize: '1.2 kg bag',
    imageAsset: 'assets/images/pet_shop/kit_cat.jpg',
    productUrl:
        'https://www.petwarehouse.ph/cat/kit-cat-chicken-cuisine-5kg-cat-dry-food.html',
    price: 1965.00,
    originalPrice: 2200.00,
    badge: 'URINARY CARE',
  ),
  _ShopProduct(
    id: 'p8',
    name: 'Doggo Anti-Parasitic Pet Shampoo',
    category: 'Care',
    description: 'Anti-parasitic shampoo for dogs & cats · 250ml',
    details:
        'Specially formulated medicated shampoo to combat external parasites like ticks and fleas while soothing irritated skin. Long-lasting fresh fragrance that leaves coats soft, clean and deodorized.',
    packageSize: '250 ml bottle',
    imageAsset: 'assets/images/pet_shop/doggo_anti_parasitic_pet_shampoo.jpg',
    productUrl:
        'https://www.petwarehouse.ph/dog/doggo-anti-parasitic-pet-shampoo.html',
    price: 179.00,
    originalPrice: 220.00,
    badge: 'HOT DEAL',
  ),
  _ShopProduct(
    id: 'p9',
    name: 'Brit Animals Complete Rabbit Junior Food',
    category: 'Small Pet Food',
    description: 'Complete dry food for junior rabbits · 300g',
    details:
        'Super-premium complete food for young rabbits aged 4 to 20 weeks. Made with alfalfa, dandelion, mountain herbs and linseed, featuring 16% protein and 3% fat to support digestion, teeth abrasion and immune vitality.',
    packageSize: '300 g pack',
    imageAsset:
        'assets/images/pet_shop/brit_animals_complete_rabbit_junior_food.jpg',
    productUrl:
        'https://www.petwarehouse.ph/small-pet/brit-animals-complete-rabbit-junior-food.html',
    price: 195.00,
    originalPrice: 230.00,
    badge: 'JUNIOR CARE',
  ),
  _ShopProduct(
    id: 'p10',
    name: 'Nutrilogic Mixed Harvest Bird Food',
    category: 'Bird Food',
    description: 'Fortified seed and grain mix for birds · 400g',
    details:
        'An all-natural 400g seed and grain blend fortified with essential avian vitamins and minerals. Perfect for lovebirds, cockatiels, parakeets, conures, and parrots.',
    packageSize: '400 g bag',
    imageAsset: 'assets/images/pet_shop/mixed_harvest.jpg',
    productUrl:
        'https://www.petwarehouse.ph/small-pet/nutrilogic-mixed-harvest-400g-bird-food.html',
    price: 120.00,
    originalPrice: 150.00,
    badge: 'HEALTHY MIX',
  ),
  _ShopProduct(
    id: 'p11',
    name: 'Spike Plush Monkey Dog Toy',
    category: 'Toys',
    description: 'Durable plush squeaker toy for dogs',
    details:
        'Soft yet reinforced plush monkey toy designed for interactive playtime, fetching, and cuddles. Features a hidden squeaker to stimulate canine curiosity.',
    packageSize: 'One plush toy',
    imageAsset: 'assets/images/pet_shop/spike.jpg',
    productUrl:
        'https://www.petwarehouse.ph/dog/spike-plush-monkey-dog-toy.html',
    price: 295.00,
    originalPrice: 350.00,
    badge: 'PLAYTIME',
  ),
  _ShopProduct(
    id: 'p12',
    name: 'Purple Foldable Pet Crate',
    category: 'Home',
    description: 'Foldable steel cage for dogs and cats · Size 3',
    details:
        'Durable coated wire crate with collapsible fold-flat mechanism. Includes removable leak-proof base tray, secure double latches, and carrying handle for vet trips or home resting.',
    packageSize: 'Size 3 (Medium)',
    imageAsset: 'assets/images/pet_shop/purple_pet_crate.jpg',
    productUrl:
        'https://www.petwarehouse.ph/dog/pet-crates-purple-foldable-cage.html',
    price: 1450.00,
    originalPrice: 1750.00,
    inStock: false,
    badge: 'TRAVEL READY',
  ),
  _ShopProduct(
    id: 'p13',
    name: 'Zee Grass Slow Feeder Bowl Insert',
    category: 'Feeding',
    description: 'Food-grade silicone slow feeder insert for bowls',
    details:
        'A food-grade silicone insert that transforms regular bowls into foraging slow feeders. Helps prevent bloat, vomiting, and obesity. Dishwasher-safe with suction cups on bottom.',
    packageSize: 'Large size',
    imageAsset: 'assets/images/pet_shop/slow_feeder.jpg',
    productUrl:
        'https://www.petwarehouse.ph/dog/zee-grass-slow-feeder-dog-bowl-insert.html',
    price: 295.00,
    originalPrice: 380.00,
    badge: 'BLOAT PREVENT',
  ),
  _ShopProduct(
    id: 'p14',
    name: 'Orijen Original Dog',
    category: 'Dog Food',
    description: 'High-protein, grain-free dry food for dogs · 11.4kg',
    details:
        'Biologically appropriate food for dogs of all breeds and life stages. The recipe is rich in poultry, fish and eggs, with fresh or raw meat ingredients and a limited carbohydrate content. The Pet Friendly\'s listing describes 38% protein and 19% carbohydrates. The listed price depends on the selected size; the 11.4kg price was not shown in the available listing, so check the store for current pricing.',
    packageSize: '11.4 kg bag',
    imageAsset:
        'assets/images/pet_shop/Orijen_Dog_DryFood_Original.webp',
    productUrl: 'https://petfriendlys.ph/products/orijen-original-dog-11-4kg',
    price: 0,
    originalPrice: 0,
    inStock: false,
    badge: 'SOLD OUT',
  ),
  _ShopProduct(
    id: 'p15',
    name: 'Charm Freerun Chicken K9',
    category: 'Dog Food',
    description: 'Freerun chicken dog food · 340g',
    details:
        'Charm Freerun Chicken K9 dog food in a 340g pack. The Pet Friendly\'s listing shows ₱389.00. Product reviews were not listed on the source page.',
    packageSize: '340 g pack',
    imageAsset: 'assets/images/pet_shop/charm_chicken.webp',
    productUrl:
        'https://petfriendlys.ph/products/charm-freerun-chicken-k9-340g',
    price: 389.00,
    originalPrice: 389.00,
    inStock: true,
    badge: 'FREERUN CHICKEN',
  ),
  _ShopProduct(
    id: 'p16',
    name: 'Brit Care Puppy Milk',
    category: 'Dog Food',
    description: 'Milk replacer for puppies from birth to 6 weeks',
    details:
        'Complete, highly digestible milk replacer for newborn puppies up to 6 weeks old. Enriched with probiotics to support digestion and intended to support early growth, immunity, bones and teeth. The source also notes it can supplement growing puppies, pregnant or lactating dogs, and dogs recovering from illness. The listing shows ₱890.00 and currently marks the product sold out.',
    packageSize: 'Puppy milk replacer',
    imageAsset: 'assets/images/pet_shop/brit_care_puppy_milk.webp',
    productUrl: 'https://petfriendlys.ph/products/brit-care-puppy-milk',
    price: 890.00,
    originalPrice: 890.00,
    inStock: false,
    badge: 'SOLD OUT',
  ),
];

// Active products list populated from D1 database (falls back to _defaultShopProducts offline)
List<_ShopProduct> _shopProducts = List.from(_defaultShopProducts);

/// ===============================================================
/// VOUCHERS (discount + shipping)
/// ===============================================================
enum _VoucherKind { percent, fixed, shipping }

/// Standard delivery fee. Only waived by a shipping voucher, or by a
/// discount voucher that comes with free shipping (e.g. new buyer).
const double _standardShippingFee = 120.0;

class _ShopVoucher {
  final String id;
  final String title; // e.g. "50% off"
  final String subtitle; // e.g. "Min. spend ₱300 · Capped at ₱150"
  final String badge; // small tag, e.g. "NEW BUYER"
  final _VoucherKind kind;
  final double value; // percent (0-100) or peso amount
  final double maxDiscount; // cap for percent vouchers (0 = no cap)
  final double minSpend;
  final bool firstOrderOnly;
  final bool includesFreeShipping; // discount voucher that also ships free
  final String expires;

  const _ShopVoucher({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.kind,
    this.value = 0,
    this.maxDiscount = 0,
    this.minSpend = 0,
    this.firstOrderOnly = false,
    this.includesFreeShipping = false,
    this.expires = 'Valid until end of month',
  });

  bool get isShipping => kind == _VoucherKind.shipping;

  bool isEligible(double subtotal, bool hasOrderedBefore) =>
      subtotal > 0 &&
          subtotal >= minSpend &&
          !(firstOrderOnly && hasOrderedBefore);

  /// Peso discount on the items (shipping vouchers return 0).
  double discountFor(double subtotal) {
    if (subtotal <= 0 || isShipping) return 0;
    double d = kind == _VoucherKind.percent ? subtotal * value / 100 : value;
    if (maxDiscount > 0 && d > maxDiscount) d = maxDiscount;
    if (d > subtotal) d = subtotal;
    return d;
  }
}

/// Becomes true after the first order so "new buyer" vouchers stop applying.
bool _hasPlacedFirstOrder = false;

const List<_ShopVoucher> _shopVouchers = [
  _ShopVoucher(
    id: 'NEWBUYER50',
    title: '50% off',
    subtitle: 'Min. spend ₱300 · Capped at ₱150 · Free shipping included',
    badge: 'NEW BUYER',
    kind: _VoucherKind.percent,
    value: 50,
    maxDiscount: 150,
    minSpend: 300,
    firstOrderOnly: true,
    includesFreeShipping: true,
    expires: 'First order only',
  ),
  _ShopVoucher(
    id: 'PAW100',
    title: '₱100 off',
    subtitle: 'Min. spend ₱800',
    badge: 'SHOP VOUCHER',
    kind: _VoucherKind.fixed,
    value: 100,
    minSpend: 800,
  ),
  _ShopVoucher(
    id: 'SAVE10',
    title: '10% off',
    subtitle: 'Min. spend ₱1,000 · Capped at ₱200',
    badge: 'SHOP VOUCHER',
    kind: _VoucherKind.percent,
    value: 10,
    maxDiscount: 200,
    minSpend: 1000,
  ),
  _ShopVoucher(
    id: 'PAW300',
    title: '₱300 off',
    subtitle: 'Min. spend ₱2,500',
    badge: 'BIG SAVER',
    kind: _VoucherKind.fixed,
    value: 300,
    minSpend: 2500,
  ),
  _ShopVoucher(
    id: 'MEGA500',
    title: '₱500 off',
    subtitle: 'Min. spend ₱5,000',
    badge: 'MEGA DEAL',
    kind: _VoucherKind.fixed,
    value: 500,
    minSpend: 5000,
  ),
  // Shipping voucher: delivery is only free while this is applied.
  _ShopVoucher(
    id: 'FREESHIP',
    title: 'Free shipping',
    subtitle: 'Min. spend ₱500 · Covers the ₱120 delivery fee',
    badge: 'SHIPPING',
    kind: _VoucherKind.shipping,
    minSpend: 500,
  ),
];

/// ===============================================================
/// TIKTOK SHOP STYLE BIG HERO BANNER CAROUSEL
/// ===============================================================
class _TikTokShopHeroBanner extends StatefulWidget {
  final ValueChanged<String>? onCategorySelected;

  const _TikTokShopHeroBanner({
    this.onCategorySelected,
  });

  @override
  State<_TikTokShopHeroBanner> createState() => _TikTokShopHeroBannerState();
}

class _TikTokShopHeroBannerState extends State<_TikTokShopHeroBanner> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;

  final List<_BannerItem> _banners = [
    _BannerItem(
      tag: 'NEW BUYER VOUCHER',
      title: '50% OFF',
      subtitle: 'Up to ₱150 off · free shipping included',
      ctaText: 'Shop the offer',
      gradient: const LinearGradient(
        colors: [Color(0xFFF6EACB), Color(0xFFFFF9E9)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      icon: Icons.local_shipping_rounded,
      category: 'All',
    ),
    _BannerItem(
      tag: 'GOODIES PEOPLE LOVE',
      title: 'Trending',
      subtitle: 'Popular picks for pets and their people',
      ctaText: 'Explore products',
      gradient: const LinearGradient(
        colors: [Color(0xFFD1E9F6), Color(0xFFF0F8FC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      icon: Icons.trending_up_rounded,
      category: 'All',
    ),
    _BannerItem(
      tag: 'LIMITED TIME',
      title: 'Today’s Deals',
      subtitle: 'Find a little something for your pet',
      ctaText: 'See deals',
      gradient: const LinearGradient(
        colors: [Color(0xFFF1D3CE), Color(0xFFFFF4F1)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      icon: Icons.sell_outlined,
      category: 'Care',
    ),
    _BannerItem(
      tag: 'JUST ARRIVED',
      title: 'New Arrivals',
      subtitle: 'Fresh finds for every kind of pet',
      ctaText: 'Browse all',
      gradient: const LinearGradient(
        colors: [Color(0xFFEECAD5), Color(0xFFFFF3F6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      icon: Icons.new_releases_outlined,
      category: 'All',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      if (_banners.isEmpty) return;
      final nextPage = (_currentPage + 1) % _banners.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 165,
          margin: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemCount: _banners.length,
            itemBuilder: (context, index) {
              final b = _banners[index];
              return Container(
                decoration: BoxDecoration(
                  gradient: b.gradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: b.gradient.colors.first.withOpacity(0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Decorative background circles
                    Positioned(
                      right: -30,
                      top: -30,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.ink.withOpacity(0.04),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 40,
                      bottom: -40,
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.ink.withOpacity(0.03),
                        ),
                      ),
                    ),
                    // Content
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: AppColors.ink.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    b.tag,
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  b.title,
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  b.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.ink.withOpacity(0.78),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                InkWell(
                                  onTap: () {
                                    if (b.category != 'All') {
                                      widget.onCategorySelected
                                          ?.call(b.category);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.12),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          b.ctaText,
                                          style: const TextStyle(
                                            color: AppColors.ink,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 11,
                                            color: AppColors.ink),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Big emoji / visual badge
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.55),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.ink.withOpacity(0.08),
                                  width: 2),
                            ),
                            alignment: Alignment.center,
                            child: Icon(b.icon, color: AppColors.ink, size: 36),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        // Dots indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = i == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 22 : 6,
              height: 5,
              decoration: BoxDecoration(
                color: active ? AppColors.ink : AppColors.muted.withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _BannerItem {
  final String tag;
  final String title;
  final String subtitle;
  final String ctaText;
  final LinearGradient gradient;
  final IconData icon;
  final String category;

  _BannerItem({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.ctaText,
    required this.gradient,
    required this.icon,
    required this.category,
  });
}

/// ===============================================================
/// SAVED DELIVERY ADDRESSES & ADDRESS EDITOR
/// ===============================================================
Future<void> _openAddressEditor(BuildContext context,
    {DeliveryAddress? address, required bool isNew, VoidCallback? onSaved}) {
  return Navigator.push<void>(
    context,
    MaterialPageRoute<void>(
      builder: (_) => _AddressEditorPage(
        address: address,
        isNew: isNew,
        onSaved: onSaved,
      ),
    ),
  );
}

class _AddressEditorPage extends StatefulWidget {
  final DeliveryAddress? address;
  final bool isNew;
  final VoidCallback? onSaved;

  const _AddressEditorPage({
    required this.address,
    required this.isNew,
    this.onSaved,
  });

  @override
  State<_AddressEditorPage> createState() => _AddressEditorPageState();
}

class _AddressEditorPageState extends State<_AddressEditorPage> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _street;
  late final TextEditingController _city;
  late final TextEditingController _notes;
  late bool _isDefault;
  double? _latitude;
  double? _longitude;
  static final List<String> _provinces = philippineLocalities.keys.toList();

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _name = TextEditingController(text: widget.isNew ? '' : address?.recipientName);
    _phone = TextEditingController(text: widget.isNew ? '' : address?.phoneNumber);
    _street = TextEditingController(text: widget.isNew ? '' : address?.streetAddress);
    _city = TextEditingController(text: widget.isNew ? '' : address?.city);
    _notes = TextEditingController(text: widget.isNew ? '' : address?.deliveryNotes);
    _isDefault = widget.isNew
        ? false
        : savedDeliveryAddresses.indexOf(address!) == defaultDeliveryAddressIndex;
    _latitude = widget.isNew ? null : address?.latitude;
    _longitude = widget.isNew ? null : address?.longitude;
    _street.addListener(_clearPinWhenAddressChanges);
  }

  void _clearPinWhenAddressChanges() {
    if (_latitude == null && _longitude == null) return;
    setState(() { _latitude = null; _longitude = null; });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    _city.dispose();
    _notes.dispose();
    _street.removeListener(_clearPinWhenAddressChanges);
    super.dispose();
  }

  void _setAsDefault() {
    final address = widget.address;
    if (address == null) return;
    final index = savedDeliveryAddresses.indexOf(address);
    if (index < 0) return;
    setState(() => _isDefault = true);
    defaultDeliveryAddressIndex = index;
    selectedDeliveryAddressIndex = index;
    activeDeliveryAddress.recipientName = address.recipientName;
    activeDeliveryAddress.phoneNumber = address.phoneNumber;
    activeDeliveryAddress.streetAddress = address.streetAddress;
    activeDeliveryAddress.city = address.city;
    activeDeliveryAddress.postalCode = address.postalCode;
    activeDeliveryAddress.deliveryNotes = address.deliveryNotes;
    activeDeliveryAddress.label = 'Address';
    activeDeliveryAddress.latitude = address.latitude;
    activeDeliveryAddress.longitude = address.longitude;
    unawaited(appState.persistAccountData());
  }

  void _save() {
    final name = _name.text.trim();
    final phone = _phone.text.replaceAll(RegExp(r'\D'), '');
    final street = _street.text.trim();
    final city = _city.text.trim();
    if (name.isEmpty || street.isEmpty || city.isEmpty) {
      showToast(context, 'Complete the recipient and address fields');
      return;
    }
    if (phone.length != 11) {
      showToast(context, 'Enter an 11-digit contact number');
      return;
    }
    if (_latitude == null || _longitude == null) {
      showToast(context, 'Pin the delivery address on the map before saving');
      return;
    }

    final saved = DeliveryAddress(
      id: widget.isNew ? null : widget.address!.id,
      recipientName: name,
      phoneNumber: _phone.text.trim(),
      streetAddress: street,
      city: city,
      deliveryNotes: _notes.text.trim(),
      label: 'Address',
      latitude: _latitude,
      longitude: _longitude,
    );
    int index;
    if (widget.isNew) {
      savedDeliveryAddresses.add(saved);
      index = savedDeliveryAddresses.length - 1;
    } else {
      index = savedDeliveryAddresses.indexOf(widget.address!);
      savedDeliveryAddresses[index] = saved;
    }
    // Adding an address must not change the current default. Only the
    // explicit "Set as default address" action can change it.
    if (_isDefault) {
      defaultDeliveryAddressIndex = index;
      activeDeliveryAddress.recipientName = saved.recipientName;
      activeDeliveryAddress.phoneNumber = saved.phoneNumber;
      activeDeliveryAddress.streetAddress = saved.streetAddress;
      activeDeliveryAddress.city = saved.city;
      activeDeliveryAddress.postalCode = '';
      activeDeliveryAddress.deliveryNotes = saved.deliveryNotes;
      activeDeliveryAddress.label = 'Address';
      activeDeliveryAddress.latitude = saved.latitude;
      activeDeliveryAddress.longitude = saved.longitude;
    }
    widget.onSaved?.call();
    unawaited(appState.persistAccountData());
    Navigator.pop(context);
  }

  Future<void> _chooseLocation() async {
    final province = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        children: [
          const ListTile(title: Text('Select province')),
          ..._provinces.map((name) => ListTile(
                title: Text(name),
                onTap: () => Navigator.pop(context, name),
              )),
        ],
      ),
    );
    if (province == null || !mounted) return;
    final places = philippineLocalities[province] ?? const <String>[];
    final city = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        children: [
          ListTile(title: Text('Select city / municipality in $province')),
          ...places.map((name) => ListTile(
                title: Text(name),
                onTap: () => Navigator.pop(context, name),
              )),
        ],
      ),
    );
    if (city != null && mounted) {
      setState(() {
        _city.text = province == 'Metro Manila'
            ? '$city, Metro Manila'
            : province == 'Independent Cities'
                ? city
                : '$city, $province';
        _latitude = null;
        _longitude = null;
      });
    }
  }

  Future<void> _pinAddress() async {
    final point = await Navigator.push<LatLng>(context, MaterialPageRoute(
      builder: (_) => _AddressMapPickerPage(
        initialPoint: _latitude != null && _longitude != null
            ? LatLng(_latitude!, _longitude!) : null,
      ),
    ));
    if (point != null && mounted) setState(() {
      _latitude = point.latitude;
      _longitude = point.longitude;
    });
  }

  InputDecoration _decoration(String label, IconData icon, String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: isDark ? AppColors.blue : AppColors.ink),
      filled: true,
      fillColor: isDark ? const Color(0xFF242E3B) : AppColors.sandSoft,
      labelStyle: TextStyle(color: isDark ? const Color(0xFF94A3B8) : AppColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: isDark ? const Color(0xFF334152) : Colors.transparent),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: isDark ? const Color(0xFF334152) : Colors.transparent),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.isNew ? 'Add address' : 'Edit address')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(controller: _name,
              decoration: _decoration('Recipient / Receiver Name',
                  Icons.person_outline_rounded, 'e.g. Maria Santos')),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 13,
            inputFormatters: [_PhilippinePhoneFormatter()],
            decoration: _decoration('Contact Phone Number', Icons.phone_outlined,
                'e.g. 0999 999 9999'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _street,
              decoration: _decoration('Street Address, Unit / House No.',
                  Icons.location_on_outlined, 'e.g. Unit 402, Bark Residences')),
          const SizedBox(height: 12),
          InkWell(
            onTap: _chooseLocation,
            child: InputDecorator(
              isEmpty: false,
              decoration: _decoration(
                'City / Municipality, Province',
                Icons.location_city,
                'Select a province and city / municipality',
              ).copyWith(
                floatingLabelBehavior: FloatingLabelBehavior.always,
                contentPadding: const EdgeInsets.fromLTRB(12, 22, 12, 16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      _city.text.isEmpty ? 'Select location' : _city.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down_rounded),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 4),
          Material(
            color: _latitude == null || _longitude == null
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _pinAddress,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(
                      _latitude == null || _longitude == null
                          ? Icons.add_location_alt_rounded
                          : Icons.location_on_rounded,
                      size: 28,
                      color: _latitude == null || _longitude == null
                          ? Theme.of(context).colorScheme.onPrimaryContainer
                          : Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _latitude == null || _longitude == null
                                ? 'PIN DELIVERY LOCATION · REQUIRED'
                                : 'DELIVERY LOCATION PINNED',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: _latitude == null || _longitude == null
                                      ? Theme.of(context).colorScheme.onPrimaryContainer
                                      : Theme.of(context).colorScheme.onSecondaryContainer,
                                ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _latitude == null || _longitude == null
                                ? 'Tap here and place the pin on your exact address.'
                                : 'Tap to adjust the pin on the map.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: _latitude == null || _longitude == null
                                      ? Theme.of(context).colorScheme.onPrimaryContainer
                                      : Theme.of(context).colorScheme.onSecondaryContainer,
                                ),
                          ),
                          if (_latitude != null && _longitude != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              '${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right_rounded,
                        color: _latitude == null || _longitude == null
                            ? Theme.of(context).colorScheme.onPrimaryContainer
                            : Theme.of(context).colorScheme.onSecondaryContainer),
                  ],
                ),
              ),
            ),
          ),
          TextField(controller: _notes, maxLines: 2,
              decoration: _decoration('Delivery Instructions for Rider',
                  Icons.sticky_note_2_outlined, 'Optional delivery notes')),
          if (!widget.isNew) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _isDefault ? null : _setAsDefault,
              child: Text(_isDefault ? 'Default address' : 'Set as default address'),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            child: Text(widget.isNew ? 'Save address' : 'Edit Address'),
          ),
        ],
      ),
    );
  }
}

class _AddressMapPickerPage extends StatefulWidget {
  final LatLng? initialPoint;
  const _AddressMapPickerPage({this.initialPoint});

  @override
  State<_AddressMapPickerPage> createState() => _AddressMapPickerPageState();
}

class _AddressMapPickerPageState extends State<_AddressMapPickerPage> {
  static const _defaultCenter = LatLng(14.5995, 120.9842);
  late final MapController _mapController;
  LatLng? _selected;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selected = widget.initialPoint;
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw StateError('Allow location access or tap the map to pin the address.');
      }
      final position = await Geolocator.getCurrentPosition();
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _selected = point);
      _mapController.move(point, 17);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pin delivery address')),
      body: Stack(children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _selected ?? _defaultCenter,
            initialZoom: _selected == null ? 12 : 17,
            onTap: (_, point) => setState(() => _selected = point),
          ),
          children: [
            TileLayer(urlTemplate: cartoTileUrlTemplate, userAgentPackageName: 'com.dailytail.app'),
            if (_selected != null) MarkerLayer(markers: [Marker(
              point: _selected!, width: 54, height: 54,
              child: const Icon(Icons.location_pin, color: Colors.red, size: 52),
            )]),
            RichAttributionWidget(attributions: const [
              TextSourceAttribution('© OpenStreetMap contributors'),
              TextSourceAttribution('© CARTO'),
            ]),
          ],
        ),
        Positioned(right: 16, top: 16, child: FloatingActionButton.small(
          heroTag: 'address_current_location',
          onPressed: _locating ? null : _useCurrentLocation,
          child: _locating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
        )),
        Positioned(left: 16, right: 16, bottom: 16, child: SafeArea(
          child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_selected == null ? 'Tap the map to place the address pin.' : 'Pin: ${_selected!.latitude.toStringAsFixed(6)}, ${_selected!.longitude.toStringAsFixed(6)}'),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _selected == null ? null : () => Navigator.pop(context, _selected),
                child: const Text('Use this location'),
              ),
            ],
          ))),
        )),
      ]),
    );
  }
}

void showDeliveryDestinationSheet(BuildContext context, {VoidCallback? onSaved}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => _GoodiesSavedAddressesPage(
        isPicker: true,
        onSelected: onSaved,
      ),
    ),
  ).then((_) => onSaved?.call());
}

/// ===============================================================
/// REDESIGNED PET SHOP PAGE
/// ===============================================================
class PetShopPage extends StatefulWidget {
  const PetShopPage({super.key});

  @override
  State<PetShopPage> createState() => _PetShopPageState();
}

class _PetShopPageState extends State<PetShopPage> {
  String _category = 'All';
  String _query = '';
  String _sortBy = 'Featured';
  bool _loadingProducts = false;
  final _goodiesApi = GoodiesApi();
  final _searchController = TextEditingController();
  final Map<_ShopProduct, int> _cart = {};

  int get _count => _cart.values.fold(0, (a, b) => a + b);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProductsFromDb());
  }

  Future<void> _loadProductsFromDb() async {
    if (_loadingProducts) return;
    setState(() => _loadingProducts = true);
    try {
      final catalog = await _goodiesApi.loadCatalog();
      if (mounted) {
        final loadedProducts = catalog.products.map(_ShopProduct.fromJson).toList();
        final loadedShops = catalog.shops.map(_GoodiesShop.fromJson).toList();
        setState(() {
          if (loadedProducts.isNotEmpty) {
            _shopProducts = loadedProducts;
          }
          if (loadedShops.isNotEmpty) {
            _goodiesShops = loadedShops;
          }
        });
      }
    } catch (_) {
      // Fall back smoothly to local catalog when offline or route unavailable.
    } finally {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _goodiesApi.close();
    super.dispose();
  }

  void _openCart() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => _PetShopCartPage(
        cart: _cart,
        onChanged: () => setState(() {}),
        onOrderPlaced: () => setState(_cart.clear),
      ),
    ),
  );

  List<_ShopProduct> _getFilteredProducts() {
    final list = _shopProducts.where((p) {
      final matchesCategory = _category == 'All' || p.category == _category;
      final matchesQuery = _query.isEmpty ||
          ('${p.name} ${p.description} ${p.category}')
              .toLowerCase()
              .contains(_query.toLowerCase());
      return matchesCategory && matchesQuery;
    }).toList();

    switch (_sortBy) {
      case 'Price: Low to High':
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'Price: High to Low':
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'Highest Rating':
        list.sort(
          (a, b) => _shopProductRating(b).compareTo(_shopProductRating(a)),
        );
        break;
      case 'Featured':
      default:
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final categories = [
      'All', 'Dog Food', 'Cat Food', 'Care', 'Small Pet Food', 'Bird Food',
      'Toys', 'Home', 'Feeding'
    ];

    final products = _getFilteredProducts();

    return Scaffold(
      appBar: tailAppBar('Goodies'),
      body: Column(
        children: [
          // Search and Cart Action Row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search pet food, treats, toys…',
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: AppColors.muted),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                      filled: true,
                      fillColor: AppColors.sandSoft,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Sort Menu
                PopupMenuButton<String>(
                  icon: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Icon(Icons.tune_rounded,
                        color: AppColors.ink, size: 20),
                  ),
                  tooltip: 'Sort Products',
                  onSelected: (val) => setState(() => _sortBy = val),
                  itemBuilder: (context) => [
                    'Featured',
                    'Highest Rating',
                    'Price: Low to High',
                    'Price: High to Low'
                  ]
                      .map((s) => PopupMenuItem(
                    value: s,
                    child: Row(
                      children: [
                        if (_sortBy == s)
                          const Icon(Icons.check_rounded,
                              size: 16, color: AppColors.ink)
                        else
                          const SizedBox(width: 16),
                        const SizedBox(width: 8),
                        Text(s,
                            style: TextStyle(
                                fontWeight: _sortBy == s
                                    ? FontWeight.w800
                                    : FontWeight.normal)),
                      ],
                    ),
                  ))
                      .toList(),
                ),
                const SizedBox(width: 8),
                // Cart Badge Button
                Badge(
                  isLabelVisible: _count > 0,
                  label: Text('$_count'),
                  backgroundColor: AppColors.ink,
                  child: IconButton.filledTonal(
                    onPressed: _openCart,
                    tooltip: 'Cart',
                    icon: const Icon(Icons.shopping_bag_outlined),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: AppColors.ink,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Search and delivery remain fixed; the shop content below scrolls.
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadProductsFromDb,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  if (_loadingProducts)
                    const LinearProgressIndicator(minHeight: 2),
                // TIKTOK SHOP BIG HERO BANNER
                _TikTokShopHeroBanner(
                  onCategorySelected: (cat) => setState(() => _category = cat),
                ),

                // GOODIES QUICK ACTIONS UNDER BANNER (Orders, Coupons, Messages, Payments, Address, Start Selling)
                _buildGoodiesQuickActions(context),

                // Categories horizontal list
                SizedBox(
                  height: 44,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: categories.length,
                    itemBuilder: (context, i) {
                      final c = categories[i];
                      final isSelected = _category == c;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: isSelected,
                          onSelected: (_) =>
                              setState(() => _category = c),
                          selectedColor: AppColors.blue,
                          backgroundColor: AppColors.sandSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: isSelected ? AppColors.ink : Colors.transparent,
                              width: 1,
                            ),
                          ),
                          labelStyle: TextStyle(
                            fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: AppColors.ink,
                            fontSize: 12.5,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 6),

                // Product Grid
                if (products.isEmpty)
                  SizedBox(
                    height: 260,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off_rounded,
                              size: 54, color: AppColors.muted),
                          const SizedBox(height: 10),
                          const Text('No products found',
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          const Text('Try searching for something else',
                              style: TextStyle(color: AppColors.muted)),
                          const SizedBox(height: 12),
                          FilledButton.tonal(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                                _category = 'All';
                              });
                            },
                            child: const Text('Reset filters'),
                          ),
                        ],
                      ),
                    ),
                  )
                else GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.64,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, i) {
                    final product = products[i];

                    return Card(
                      color: Theme.of(context).cardColor,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(
                            color: AppColors.line, width: 1.2),
                      ),
                      elevation: 1,
                      child: InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => _ShopProductDetailsPage(
                              product: product,
                              products: _shopProducts,
                              onAddProduct: (item) => setState(() =>
                              _cart[item] = (_cart[item] ?? 0) + 1),
                              onReviewAdded: () => setState(() {}),
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Thumbnail Image Container with Badges
                              Expanded(
                                child: Stack(
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: AppColors.blueSoft,
                                        borderRadius:
                                        BorderRadius.circular(14),
                                      ),
                                      padding: const EdgeInsets.all(10),
                                      child: _productPhoto(product),
                                    ),
                                    // Promo Badge
                                    if (!product.inStock && product.badge != null)
                                      Positioned(
                                        left: 6,
                                        top: 6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppColors.ink,
                                            borderRadius:
                                            BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'SOLD OUT',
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
                              ),
                              const SizedBox(height: 8),

                              // Category tag
                              Text(
                                product.category.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.muted,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 3),

                              // Product Title
                              Text(
                                product.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),

                              // Package size & real rating (only when real reviews exist)
                              if (_displayReviews(product).isNotEmpty)
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        size: 14, color: Color(0xFFFFA41C)),
                                    const SizedBox(width: 2),
                                    Text(
                                      _shopProductRating(product)
                                          .toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '(${_displayReviews(product).length})',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Text(
                                  product.packageSize,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Price
                                Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _shopPrice(product.price),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14.5,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: const Color(0xFF2E7D32)),
        const SizedBox(width: 3),
        Text(
          text,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

/// ===============================================================
/// PRODUCT DETAILS PAGE (WITH COMPLETE REVIEWS & WRITE A REVIEW)
/// ===============================================================
class _ShopProductDetailsPage extends StatefulWidget {
  final _ShopProduct product;
  final List<_ShopProduct> products;
  final ValueChanged<_ShopProduct> onAddProduct;
  final VoidCallback? onReviewAdded;

  const _ShopProductDetailsPage({
    required this.product,
    required this.products,
    required this.onAddProduct,
    this.onReviewAdded,
  });

  @override
  State<_ShopProductDetailsPage> createState() =>
      _ShopProductDetailsPageState();
}

class _ShopProductDetailsPageState extends State<_ShopProductDetailsPage> {
  String _reviewFilter = 'All';
  late List<ProductReview> _reviews;

  @override
  void initState() {
    super.initState();
    _reviews = _displayReviews(widget.product);
  }

  void _openWriteReviewModal() {
    final nameController =
    TextEditingController(text: appState.userName);
    final petInfoController = TextEditingController(
        text: '${appState.active.name} (${appState.active.breed})');
    final commentController = TextEditingController();
    double selectedRating = 5.0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.muted.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Write a Customer Review',
                    style:
                    TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                Text(
                  'Share your pet experience with ${widget.product.name}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                // Star rating selector
                Center(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final starVal = index + 1;
                          return IconButton(
                            onPressed: () => setSheetState(
                                    () => selectedRating = starVal.toDouble()),
                            icon: Icon(
                              starVal <= selectedRating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 36,
                              color: const Color(0xFFFFA41C),
                            ),
                          );
                        }),
                      ),
                      Text(
                        selectedRating == 5
                            ? 'Excellent! My pet loved it 🐾'
                            : selectedRating >= 4
                            ? 'Good quality product'
                            : 'Average experience',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Your Name',
                    filled: true,
                    fillColor: AppColors.sandSoft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: petInfoController,
                  decoration: InputDecoration(
                    labelText: 'Pet Name & Breed',
                    hintText: 'e.g. Goreo (Shih Tzu, 2yo)',
                    filled: true,
                    fillColor: AppColors.sandSoft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: commentController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Your Honest Review',
                    hintText:
                    'How did your pet like the taste, texture, or quality? Would you recommend it?',
                    filled: true,
                    fillColor: AppColors.sandSoft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final comment = commentController.text.trim();
                      if (comment.isEmpty) {
                        showToast(context, 'Please enter your review text');
                        return;
                      }
                      final reviewer = nameController.text.trim().isEmpty
                          ? 'Pet Parent'
                          : nameController.text.trim();
                      final petInfo = petInfoController.text.trim().isEmpty
                          ? 'Pet Parent'
                          : petInfoController.text.trim();
                      String reviewId =
                          'r_user_${DateTime.now().millisecondsSinceEpoch}';
                      String reviewDate = 'Just now';
                      bool savedToDb = false;
                      try {
                        final saved = await GoodiesApi().submitReview(
                          productId: widget.product.id,
                          reviewerName: reviewer,
                          petInfo: petInfo,
                          rating: selectedRating,
                          comment: comment,
                          tags: const ['Pet Approved'],
                        );
                        reviewId = saved['id'] as String? ?? reviewId;
                        reviewDate =
                            _formatReviewDate(saved['date'] as String?);
                        savedToDb = true;
                      } catch (_) {
                        // Still allow local session feedback if offline or not signed in.
                      }
                      final newReview = ProductReview(
                        id: reviewId,
                        reviewerName: reviewer,
                        petInfo: petInfo,
                        rating: selectedRating,
                        date: reviewDate,
                        comment: comment,
                        verifiedPurchase: savedToDb,
                        tags: const ['Pet Approved'],
                      );
                      if (!mounted) return;
                      setState(() {
                        _reviews.insert(0, newReview);
                      });
                      widget.onReviewAdded?.call();
                      if (ctx.mounted) Navigator.pop(ctx);
                      showToast(
                        context,
                        savedToDb
                            ? 'Thank you! Your review has been saved.'
                            : 'Review added locally (sign in to save to database).',
                      );
                    },
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Post Review',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openShopChat() {
    final shop = _goodiesShops.firstWhere(
      (s) => s.id == widget.product.shopId || s.name == widget.product.sellerName,
      orElse: () => _GoodiesShop(
        id: widget.product.shopId,
        name: widget.product.sellerName,
        location: widget.product.sellerLocation,
        isOfficial: widget.product.isOfficialSeller,
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _GoodiesShopChatPage(
          shop: shop,
          initialProduct: widget.product,
        ),
      ),
    );
  }

  List<ProductReview> _getFilteredReviews() {
    if (_reviewFilter == '5 Stars') {
      return _reviews.where((r) => r.rating >= 4.9).toList();
    } else if (_reviewFilter == '4 Stars') {
      return _reviews.where((r) => r.rating >= 3.9 && r.rating < 4.9).toList();
    }
    return _reviews;
  }

  @override
  Widget build(BuildContext context) {
    final sameCategory = widget.products
        .where((item) =>
    item != widget.product && item.category == widget.product.category)
        .toList();
    final recommendations = sameCategory.isEmpty
        ? widget.products.where((item) => item != widget.product).take(5).toList()
        : sameCategory.take(5).toList();

    final filteredReviews = _getFilteredReviews();
    final ratingCount = _reviews.length;
    final averageRating = ratingCount == 0
        ? 0.0
        : _reviews.fold<double>(0, (sum, review) => sum + review.rating) /
            ratingCount;
    double ratingShare(int stars) => ratingCount == 0
        ? 0.0
        : _reviews.where((review) => review.rating.round() == stars).length /
            ratingCount;

    return Scaffold(
      appBar: tailAppBar('Product Details'),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Hero Product Image
          Stack(
            children: [
              Container(
                height: 270,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.all(20),
                child: widget.product.images.length > 1
                    ? PageView.builder(
                        itemCount: widget.product.images.length,
                        itemBuilder: (_, index) => _productPhoto(
                          widget.product,
                          imageData: widget.product.images[index],
                        ),
                      )
                    : _productPhoto(widget.product),
              ),
              if (!widget.product.inStock && widget.product.badge != null)
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'SOLD OUT',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.product.inStock
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        size: 14,
                        color: widget.product.inStock
                            ? const Color(0xFF2E7D32)
                            : Colors.redAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.product.inStock ? 'In Stock' : 'Out of Stock',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: widget.product.inStock
                                ? const Color(0xFF2E7D32)
                                : Colors.redAccent),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Category & Title
          Row(
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.sandSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.product.category.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '· ${widget.product.packageSize}',
                style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.product.name,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w900, height: 1.2),
          ),
          const SizedBox(height: 10),

          // Price Row & Discount
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _shopPrice(widget.product.price),
                style: const TextStyle(
                  fontSize: 24,
                  color: AppColors.ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Rating summary line (only real ratings)
          if (_reviews.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.star_rounded,
                    color: Color(0xFFFFA41C), size: 22),
                const SizedBox(width: 4),
                Text(
                  averageRating.toStringAsFixed(1),
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 15),
                ),
                const SizedBox(width: 6),
                Text(
                  '· $ratingCount customer ${ratingCount == 1 ? 'rating' : 'ratings'}',
                  style: const TextStyle(
                      color: AppColors.muted, fontSize: 12.5),
                ),
              ],
            )
          else
            const Text(
              'No customer ratings yet',
              style: TextStyle(color: AppColors.muted, fontSize: 12.5),
            ),

          const SizedBox(height: 18),
          const Divider(color: AppColors.line),
          const SizedBox(height: 12),

          // Product Description
          const Text('Product Information & Benefits',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(
            widget.product.details,
            style: const TextStyle(
                height: 1.55, color: AppColors.ink, fontSize: 13.5),
          ),
          const SizedBox(height: 18),
          const Divider(color: AppColors.line),
          const SizedBox(height: 14),

          // SELLER INFORMATION UNDER PRODUCT BENEFITS
          const Text('Seller Information',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          _buildSellerInformationSection(
            context,
            widget.product,
            onMessageSellerPressed: _openShopChat,
            onViewStorePressed: () {
              final shop = _goodiesShops.firstWhere(
                (s) =>
                    s.id == widget.product.shopId ||
                    s.name == widget.product.sellerName,
                orElse: () => _GoodiesShop(
                  id: widget.product.shopId,
                  name: widget.product.sellerName,
                  location: widget.product.sellerLocation,
                  isOfficial: widget.product.isOfficialSeller,
                ),
              );
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => _GoodiesShopPage(
                    shop: shop,
                    allProducts: widget.products,
                    onAddProduct: widget.onAddProduct,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 20),
          const Divider(color: AppColors.line),
          const SizedBox(height: 12),

          // ==========================================
          // CUSTOMER REVIEWS SECTION
          // ==========================================
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer Reviews',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900)),
                    Text('Reviews submitted by Daily Tail pet parents',
                        style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _openWriteReviewModal,
                icon: const Icon(Icons.rate_review_rounded, size: 16),
                label: const Text('Write Review',
                    style:
                    TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blueSoft,
                  foregroundColor: AppColors.ink,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (_reviews.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.sandSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: const Column(
                children: [
                  Icon(Icons.rate_review_outlined,
                      size: 32, color: AppColors.muted),
                  SizedBox(height: 8),
                  Text(
                    'No reviews yet',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap "Write Review" to share real feedback from your pet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            )
          else ...[
            // Rating score box (real ratings only)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.sandSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Column(
                    children: [
                      Text(
                        averageRating.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            height: 1),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: List.generate(
                          5,
                          (index) => Icon(
                            index < averageRating.round()
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 16,
                            color: const Color(0xFFFFA41C),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$ratingCount ${ratingCount == 1 ? 'rating' : 'ratings'}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      children: [
                        _buildRatingBar('5 ★', ratingShare(5)),
                        _buildRatingBar('4 ★', ratingShare(4)),
                        _buildRatingBar('3 ★', ratingShare(3)),
                        _buildRatingBar('2 ★', ratingShare(2)),
                        _buildRatingBar('1 ★', ratingShare(1)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Review Filter Chips
            Row(
              children: ['All', '5 Stars', '4 Stars'].map((f) {
                final isSel = _reviewFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: isSel,
                    selectedColor: AppColors.blue,
                    onSelected: (_) => setState(() => _reviewFilter = f),
                    labelStyle: TextStyle(
                      fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 10),

            // Review List
            if (filteredReviews.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No reviews matching "$_reviewFilter"',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
              )
            else
              ...filteredReviews.map((review) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.peach,
                          child: Text(
                            review.reviewerName.isNotEmpty
                                ? review.reviewerName[0].toUpperCase()
                                : 'P',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    review.reviewerName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5),
                                  ),
                                  if (review.verifiedPurchase) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8F5E9),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_circle_rounded,
                                              size: 11,
                                              color: Color(0xFF2E7D32)),
                                          SizedBox(width: 2),
                                          Text(
                                            'Verified Buyer',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF2E7D32),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                review.petInfo,
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          review.date,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Stars
                    Row(
                      children: List.generate(
                        5,
                            (index) => Icon(
                          index < review.rating.round()
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 16,
                          color: const Color(0xFFFFA41C),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      review.comment,
                      style: const TextStyle(
                          fontSize: 13, height: 1.45, color: AppColors.ink),
                    ),
                    if (review.tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: review.tags.map((tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.sandSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '#$tag',
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.muted),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 6),
                    // Helpful button
                    Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (review.isHelpfulByMe) {
                              review.helpfulCount--;
                              review.isHelpfulByMe = false;
                            } else {
                              review.helpfulCount++;
                              review.isHelpfulByMe = true;
                            }
                          });
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              review.isHelpfulByMe
                                  ? Icons.thumb_up_rounded
                                  : Icons.thumb_up_alt_outlined,
                              size: 14,
                              color: review.isHelpfulByMe
                                  ? AppColors.ink
                                  : AppColors.muted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Helpful (${review.helpfulCount})',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: review.isHelpfulByMe
                                    ? AppColors.ink
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 20),
          const Divider(color: AppColors.line),
          const SizedBox(height: 12),

          // Recommendations
          const Text('Recommended for your pet',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          SizedBox(
            height: 180,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final related in recommendations)
                  Container(
                    width: 145,
                    margin: const EdgeInsets.only(right: 12),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.line),
                      ),
                      child: InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => _ShopProductDetailsPage(
                              product: related,
                              products: widget.products,
                              onAddProduct: widget.onAddProduct,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: AppColors.blueSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  child: _productPhoto(related),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                related.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                              Text(
                                _shopPrice(related.price),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    color: AppColors.ink),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: IconButton(
                  onPressed: _openShopChat,
                  tooltip: 'Message shop',
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.product.inStock
                      ? () {
                    widget.onAddProduct(widget.product);
                    showToast(
                        context, '${widget.product.name} added to cart');
                  }
                      : null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/icons/cart.png', width: 20, height: 20),
                      const SizedBox(width: 8),
                      Text(widget.product.inStock ? 'Add to Cart' : 'Out of Stock',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => _ConfirmPurchasePage(
                          products: {widget.product: 1},
                          onComplete: () {},
                        ),
                      ),
                    );
                  },
                  child: const Text('Buy Now',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatingBar(String label, double percent) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percent,
                backgroundColor: AppColors.line,
                color: const Color(0xFFFFA41C),
                minHeight: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ===============================================================
/// PET SHOP CART PAGE
/// ===============================================================
class _PetShopCartPage extends StatefulWidget {
  final Map<_ShopProduct, int> cart;
  final VoidCallback onChanged;
  final VoidCallback onOrderPlaced;

  const _PetShopCartPage({
    required this.cart,
    required this.onChanged,
    required this.onOrderPlaced,
  });

  @override
  State<_PetShopCartPage> createState() => _PetShopCartPageState();
}

class _PetShopCartPageState extends State<_PetShopCartPage> {
  final Set<_ShopProduct> _selected = {};

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.cart.keys);
  }

  double get _total => _selected.fold(
      0.0, (sum, p) => sum + (p.price * (widget.cart[p] ?? 0)));

  void _change(_ShopProduct product, int delta) => setState(() {
    final next = (widget.cart[product] ?? 0) + delta;
    if (next <= 0) {
      widget.cart.remove(product);
      _selected.remove(product);
    } else {
      widget.cart[product] = next;
    }
    widget.onChanged();
  });

  void _checkout() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _ConfirmPurchasePage(
          products: {for (final p in _selected) p: widget.cart[p]!},
          onComplete: () {
            for (final p in _selected) {
              widget.cart.remove(p);
            }
            widget.onChanged();
            widget.onOrderPlaced();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: tailAppBar('My Pet Cart'),
      body: widget.cart.isEmpty
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.blueSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.shopping_bag_outlined,
                  size: 42, color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            const Text('Your cart is empty',
                style:
                TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Add tasty food or fun toys for your pet!',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Start Shopping'),
            ),
          ],
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Delivery to banner
          InkWell(
            onTap: () => showDeliveryDestinationSheet(context,
                onSaved: () => setState(() {})),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.sandSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_outlined,
                      color: AppColors.ink, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeDeliveryAddress.isEmpty
                              ? 'Add delivery address'
                              : 'Delivering to: ${activeDeliveryAddress.recipientName}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                        Text(
                          activeDeliveryAddress.isEmpty
                              ? 'Tap to set your delivery destination'
                              : activeDeliveryAddress.fullAddress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const Text('Change',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: AppColors.ink)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Select all row
          Row(
            children: [
              Checkbox(
                value: _selected.length == widget.cart.length &&
                    widget.cart.isNotEmpty,
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      _selected.addAll(widget.cart.keys);
                    } else {
                      _selected.clear();
                    }
                  });
                },
              ),
              const Text('Select All Products',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('${_selected.length} items selected',
                  style: const TextStyle(
                      color: AppColors.muted, fontSize: 12)),
            ],
          ),

          // Items list
          ...widget.cart.keys.map((product) {
            final isChecked = _selected.contains(product);
            final qty = widget.cart[product] ?? 1;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: isChecked,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selected.add(product);
                        } else {
                          _selected.remove(product);
                        }
                      });
                    },
                  ),
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _productPhoto(product),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                        Text(
                          product.packageSize,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _shopPrice(product.price * qty),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Steppers
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.sandSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _change(product, -1),
                          icon: const Icon(Icons.remove, size: 14),
                          visualDensity: VisualDensity.compact,
                        ),
                        Text('$qty',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12)),
                        IconButton(
                          onPressed: () => _change(product, 1),
                          icon: const Icon(Icons.add, size: 14),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
      bottomNavigationBar: widget.cart.isEmpty
          ? null
          : Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Estimated Total',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.muted)),
                      Text('Shipping & vouchers applied at checkout',
                          style: TextStyle(
                              fontSize: 10, color: AppColors.muted)),
                    ],
                  ),
                  Text(
                    _shopPrice(_total),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _selected.isEmpty ? null : _checkout,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    _selected.isEmpty
                        ? 'Select items to checkout'
                        : 'Check Out (${_selected.length})',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ===============================================================
/// REDESIGNED CONFIRM PURCHASE & CHECKOUT PAGE
/// ===============================================================
class _ConfirmPurchasePage extends StatefulWidget {
  final Map<_ShopProduct, int> products;
  final VoidCallback onComplete;

  const _ConfirmPurchasePage({
    required this.products,
    required this.onComplete,
  });

  @override
  State<_ConfirmPurchasePage> createState() => _ConfirmPurchasePageState();
}

class _ConfirmPurchasePageState extends State<_ConfirmPurchasePage> {
  String _paymentMethod = 'Cash on Delivery';
  String? _selectedCardBank;
  _ShopVoucher? _voucher; // discount voucher
  _ShopVoucher? _shipVoucher; // shipping voucher

  String get _paymentLabel => _paymentMethod == 'Card' && _selectedCardBank != null
      ? 'Credit / Debit Card (${_selectedCardBank!})'
      : _paymentMethod;

  @override
  void initState() {
    super.initState();
    _voucher = _bestVoucher();
    _shipVoucher = _bestShipVoucher();
  }

  double get _subtotal => widget.products.entries
      .fold(0.0, (sum, e) => sum + e.key.price * e.value);

  /// Best eligible discount voucher (auto-selected, like TikTok Shop).
  _ShopVoucher? _bestVoucher() {
    _ShopVoucher? best;
    double bestSave = 0;
    for (final v in _shopVouchers) {
      if (v.isShipping || !v.isEligible(_subtotal, _hasPlacedFirstOrder)) {
        continue;
      }
      final save = v.discountFor(_subtotal);
      if (save > bestSave) {
        bestSave = save;
        best = v;
      }
    }
    return best;
  }

  /// A shipping voucher is only auto-applied when shipping isn't already free.
  _ShopVoucher? _bestShipVoucher() {
    if (_voucher?.includesFreeShipping ?? false) return null;
    for (final v in _shopVouchers) {
      if (v.isShipping && v.isEligible(_subtotal, _hasPlacedFirstOrder)) {
        return v;
      }
    }
    return null;
  }

  double get _discountAmount {
    final v = _voucher;
    if (v == null || !v.isEligible(_subtotal, _hasPlacedFirstOrder)) return 0.0;
    return v.discountFor(_subtotal);
  }

  bool get _freeShipping {
    final d = _voucher;
    final s = _shipVoucher;
    final fromDiscount = d != null &&
        d.includesFreeShipping &&
        d.isEligible(_subtotal, _hasPlacedFirstOrder);
    final fromShipping =
        s != null && s.isEligible(_subtotal, _hasPlacedFirstOrder);
    return fromDiscount || fromShipping;
  }

  /// Which voucher is making shipping free (for the summary line).
  String get _freeShipSource {
    final s = _shipVoucher;
    if (s != null && s.isEligible(_subtotal, _hasPlacedFirstOrder)) {
      return s.title;
    }
    return _voucher?.title ?? '';
  }

  double get _shippingFee => _freeShipping ? 0.0 : _standardShippingFee;

  double get _grandTotal {
    final t = _subtotal + _shippingFee - _discountAmount;
    return t < 0 ? 0 : t;
  }

  Future<void> _openVoucherSheet() async {
    final result =
    await showModalBottomSheet<(_ShopVoucher?, _ShopVoucher?)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _VoucherPickerSheet(
        subtotal: _subtotal,
        hasOrderedBefore: _hasPlacedFirstOrder,
        selectedDiscount: _voucher,
        selectedShipping: _shipVoucher,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _voucher = result.$1;
      _shipVoucher = result.$2;
    });
    final saved = _discountAmount + (_freeShipping ? _standardShippingFee : 0);
    if (saved > 0) {
      showToast(context, '🎉 Vouchers applied! You save ${_shopPrice(saved)}');
    }
  }

  Future<void> _confirmAndPlaceOrder() async {
    if (activeDeliveryAddress.isEmpty) {
      showToast(context, 'Choose a saved address with a map pin, or add one and pin it first.');
      return;
    }
    final orderId = 'DT-${math.Random().nextInt(89999) + 10000}';
    final seller = widget.products.isNotEmpty
        ? widget.products.keys.first.sellerName
        : 'Goodies Verified Seller';
    final newOrder = GoodiesOrder(
      id: orderId,
      orderDate: DateTime.now(),
      status: GoodiesOrderStatus.processing,
      sellerName: seller,
      courierName: 'Daily Tail Express',
      trackingNumber: 'DTE-PH-${math.Random().nextInt(899999) + 100000}',
      subtotal: _subtotal,
      shippingFee:
          _standardShippingFee - (_freeShipping ? _standardShippingFee : 0),
      discount: _discountAmount,
      totalAmount: _grandTotal,
      paymentMethod: _paymentLabel,
      address: activeDeliveryAddress.copyWith(),
      items: widget.products.entries
          .map((e) => GoodiesOrderItem(
                productId: e.key.id,
                shopId: e.key.shopId,
                name: e.key.name,
                imageAsset: e.key.imageAsset,
                price: e.key.price,
                quantity: e.value,
                packageSize: e.key.packageSize,
                sellerName: e.key.sellerName,
              ))
          .toList(),
      trackingLogs: [
        'Seller notified to pack your order',
        _paymentMethod == 'Cash on Delivery'
            ? 'Payment due when the parcel arrives'
            : 'Payment is waiting for checkout confirmation',
        'Order #$orderId placed successfully',
      ],
    );
    globalGoodiesOrders.insert(0, newOrder);

    final api = GoodiesApi();
    var orderSaved = false;
    try {
      await api.submitOrder(
          orderId: orderId,
          sellerName: seller,
          shopId: widget.products.isNotEmpty
              ? widget.products.keys.first.shopId
              : 'daily-tail-haven',
          subtotal: _subtotal,
          shippingFee: _standardShippingFee -
              (_freeShipping ? _standardShippingFee : 0),
          discount: _discountAmount,
          totalAmount: _grandTotal,
          paymentMethod: _paymentLabel,
          deliveryAddress: activeDeliveryAddress.fullAddress,
          deliveryLatitude: activeDeliveryAddress.latitude!,
          deliveryLongitude: activeDeliveryAddress.longitude!,
          buyerName: activeDeliveryAddress.recipientName,
          buyerPhone: activeDeliveryAddress.phoneNumber,
          deliveryInstructions: activeDeliveryAddress.deliveryNotes,
          trackingNumber: newOrder.trackingNumber,
          items: widget.products.entries
              .map((e) => {
                    'productId': e.key.id,
                    'shopId': e.key.shopId,
                    'name': e.key.name,
                    'packageSize': e.key.packageSize,
                    'price': e.key.price,
                    'quantity': e.value,
                  })
              .toList(),
      );
      orderSaved = true;
      if (_paymentMethod != 'Cash on Delivery') {
        final checkoutUrl = await api.createXenditSession(orderId);
        final launched = await launchUrl(Uri.parse(checkoutUrl), mode: LaunchMode.externalApplication);
        if (!launched) throw StateError('Could not open Xendit checkout.');
      }
    } catch (error) {
      if (!orderSaved) globalGoodiesOrders.removeWhere((order) => order.id == orderId);
      if (mounted) showToast(context, error.toString().replaceFirst('Bad state: ', ''));
      api.close();
      return;
    } finally {
      api.close();
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: const BoxDecoration(
                  color: AppColors.blueSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: AppColors.ink, size: 44),
              ),
              const SizedBox(height: 16),
              Text(
                _paymentMethod == 'Cash on Delivery' ? 'Order Placed Successfully! 🎉' : 'Order saved · payment pending',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Order #$orderId',
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                    fontSize: 12),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.sandSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_rounded,
                            size: 16, color: AppColors.ink),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Recipient: ${activeDeliveryAddress.recipientName}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 16, color: AppColors.ink),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            activeDeliveryAddress.fullAddress,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _paymentMethod == 'Cash on Delivery'
                    ? 'Your pet\'s items will arrive within 2-3 business days via $_paymentLabel.'
                    : 'Complete checkout in the Xendit window. Refresh My Orders after paying to see the latest status.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx); // Close dialog
                    _hasPlacedFirstOrder = true;
                    widget.onComplete();
                    Navigator.pop(context); // Close confirm purchase
                    Navigator.pop(context); // Close cart
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const _GoodiesOrdersPage()),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.ink),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('View Orders',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx); // Close dialog
                    _hasPlacedFirstOrder = true;
                    widget.onComplete();
                    Navigator.pop(context); // Close confirm purchase
                    Navigator.pop(context); // Close cart
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Back to Shop',
                      style: TextStyle(fontWeight: FontWeight.w800)),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B222C) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334152) : AppColors.line;
    return Scaffold(
      appBar: tailAppBar('Confirm Purchase'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ==========================================
          // 1. DELIVERY DESTINATION & RECIPIENT CARD
          // ==========================================
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.blueSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.location_on_rounded,
                          color: AppColors.ink, size: 18),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Delivery Address & Recipient',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showDeliveryDestinationSheet(
                        context,
                        onSaved: () => setState(() {}),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 14),
                      label: const Text('Edit',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (activeDeliveryAddress.isEmpty)
                  const Text(
                    'No delivery address set yet. Tap Edit to add your delivery details.',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  )
                else ...[
                  Row(
                    children: [
                      Text(
                        activeDeliveryAddress.recipientName,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.sandSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          activeDeliveryAddress.label.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        activeDeliveryAddress.phoneNumber,
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activeDeliveryAddress.fullAddress,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.ink, height: 1.3),
                  ),
                ],
                if (activeDeliveryAddress.deliveryNotes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.note_alt_outlined,
                          size: 13, color: AppColors.muted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Note: "${activeDeliveryAddress.deliveryNotes}"',
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                              fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ==========================================
          // 2. ORDER ITEMS PREVIEW
          // ==========================================
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.storefront_rounded,
                        size: 18, color: AppColors.ink),
                    const SizedBox(width: 8),
                    const Text(
                      'Daily Tail Official Pet Store 🐾',
                      style:
                      TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    Text(
                      '${widget.products.length} items',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...widget.products.entries.map((e) {
                  final p = e.key;
                  final q = e.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.blueSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        child: _productPhoto(p),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                              Text(
                                'Qty: $q · ${p.packageSize}',
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _shopPrice(p.price * q),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 13),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ==========================================
          // 3. SHIPPING METHOD & GUARANTEE
          // ==========================================
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.local_shipping_rounded,
                        size: 18, color: AppColors.goalDot),
                    SizedBox(width: 8),
                    Text('Shipping Option',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Standard Delivery',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13)),
                        Text('Guaranteed arrival in 2 - 3 business days',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.muted)),
                      ],
                    ),
                    if (_freeShipping)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _shopPrice(_standardShippingFee),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'FREE',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: AppColors.goalDot,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        _shopPrice(_standardShippingFee),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                  ],
                ),
                if (!_freeShipping) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _openVoucherSheet,
                    child: const Text(
                      'Use a shipping voucher to ship free ›',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goalDot,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ==========================================
          // 4. VOUCHERS
          // ==========================================
          Builder(builder: (context) {
            final eligibleCount = _shopVouchers
                .where((v) => v.isEligible(_subtotal, _hasPlacedFirstOrder))
                .length;
            final applied = <String>[
              if (_discountAmount > 0 && _voucher != null) _voucher!.title,
              if (_freeShipping) 'Free shipping',
            ];
            final saved =
                _discountAmount + (_freeShipping ? _standardShippingFee : 0);
            final hasApplied = applied.isNotEmpty;
            return InkWell(
              onTap: _openVoucherSheet,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: hasApplied
                      ? (isDark ? AppColors.blue.withAlpha(45) : AppColors.blueSoft)
                      : cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: hasApplied
                        ? (isDark ? AppColors.blue : AppColors.ink)
                        : cardBorder,
                    width: hasApplied ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.blue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.confirmation_number_outlined,
                          size: 18, color: AppColors.ink),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Vouchers',
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 2),
                          Text(
                            hasApplied
                                ? '${applied.join(' + ')} applied · You save ${_shopPrice(saved)}'
                                : (eligibleCount > 0
                                ? '$eligibleCount voucher${eligibleCount > 1 ? 's' : ''} available'
                                : 'Spend more to unlock vouchers'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: hasApplied
                                  ? AppColors.goalDot
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.muted),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 14),

          // ==========================================
          // 5. PAYMENT METHOD SELECTOR
          // ==========================================
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.payment_rounded,
                        size: 18, color: AppColors.ink),
                    SizedBox(width: 8),
                    Text('Payment Method',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 8),
                _buildPaymentOption(
                  'Cash on Delivery',
                  'Cash on Delivery (COD)',
                  subtitle: 'Pay cash upon parcel arrival',
                  asset: 'assets/icons/payment/cash.png',
                  icon: Icons.payments_outlined,
                ),
                _buildPaymentOption(
                  'GCash',
                  'GCash',
                  asset: 'assets/icons/payment/gcash.webp',
                  icon: Icons.account_balance_wallet_outlined,
                ),
                _buildPaymentOption(
                  'Card',
                  'Credit / Debit Card',
                  icon: Icons.credit_card_rounded,
                ),
                if (_paymentMethod == 'Card') ...[
                  const Padding(
                    padding: EdgeInsets.only(left: 54, top: 6, bottom: 2),
                    child: Text(
                      'Choose your card-issuing bank',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ),
                  ..._cardBanks.map(_buildCardBankOption),
                ],
                _buildPaymentOption(
                  'Maya',
                  'Maya',
                  asset: 'assets/icons/payment/maya_icon.png',
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ==========================================
          // 6. ORDER FINANCIAL BREAKDOWN
          // ==========================================
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1B222C) : AppColors.sandSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cardBorder),
            ),
            child: Column(
              children: [
                _buildSummaryRow('Items Subtotal', _shopPrice(_subtotal)),
                const SizedBox(height: 6),
                _buildSummaryRow(
                  'Shipping Fee',
                  _shopPrice(_standardShippingFee),
                ),
                if (_freeShipping) ...[
                  const SizedBox(height: 6),
                  _buildSummaryRow(
                    'Shipping Discount ($_freeShipSource)',
                    '-${_shopPrice(_standardShippingFee)}',
                    highlightGreen: true,
                  ),
                ],
                if (_discountAmount > 0) ...[
                  const SizedBox(height: 6),
                  _buildSummaryRow(
                    'Voucher (${_voucher!.title})',
                    '-${_shopPrice(_discountAmount)}',
                    highlightGreen: true,
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Divider(color: isDark ? const Color(0xFF2B3444) : AppColors.line),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Amount Due',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900)),
                    Text(
                      _shopPrice(_grandTotal),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Payment',
                        style: TextStyle(fontSize: 11, color: AppColors.muted)),
                    Text(
                      _shopPrice(_grandTotal),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _confirmAndPlaceOrder,
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text('Confirm Purchase',
                      style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _cardBanks = <Map<String, String>>[
    {'name': 'BDO', 'asset': 'assets/icons/payment/bdo.webp'},
    {'name': 'BPI', 'asset': 'assets/icons/payment/bpi.svg'},
    {'name': 'PNB', 'asset': 'assets/icons/payment/pnb.svg'},
    {'name': 'Security Bank', 'asset': 'assets/icons/payment/Security_Bank.svg'},
    {'name': 'China Bank', 'asset': 'assets/icons/payment/chinabank.png'},
    {'name': 'Metrobank', 'asset': 'assets/icons/payment/metrobank.webp'},
    {'name': 'UnionBank', 'asset': 'assets/icons/payment/Unionbank.png'},
  ];

  Widget _buildCardBankOption(Map<String, String> bank) {
    final selected = _selectedCardBank == bank['name'];
    return InkWell(
      onTap: () => setState(() {
        _paymentMethod = 'Card';
        _selectedCardBank = bank['name'];
      }),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(left: 50, top: 3, bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.blueSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.line,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: bank['name']!,
              groupValue: _selectedCardBank,
              onChanged: (value) => setState(() {
                _paymentMethod = 'Card';
                _selectedCardBank = value;
              }),
              activeColor: AppColors.ink,
              visualDensity: VisualDensity.compact,
            ),
            Container(
              width: 54,
              height: 30,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.line),
              ),
              child: bank['asset']!.toLowerCase().endsWith('.svg')
                  ? SvgPicture.asset(
                      bank['asset']!,
                      fit: BoxFit.contain,
                      placeholderBuilder: (_) => const Icon(
                          Icons.account_balance_rounded,
                          size: 18,
                          color: AppColors.ink),
                    )
                  : Image.asset(
                      bank['asset']!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                          Icons.account_balance_rounded,
                          size: 18,
                          color: AppColors.ink),
                    ),
            ),
            const SizedBox(width: 10),
            Text(bank['name']!,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(
      String value,
      String title, {
        String? subtitle,
        String? asset,
        required IconData icon,
      }) {
    final isSelected = _paymentMethod == value;
    return InkWell(
      onTap: () => setState(() => _paymentMethod = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.blueSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.ink : AppColors.line,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() => _paymentMethod = v!),
              activeColor: AppColors.ink,
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 4),
            // Payment logo
            Container(
              width: 46,
              height: 36,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.line),
              ),
              child: asset == null
                  ? Icon(icon, size: 20, color: AppColors.ink)
                  : Image.asset(
                asset,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    Icon(icon, size: 20, color: AppColors.ink),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13)),
                  if (subtitle != null)
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String title, String value,
      {bool highlightGreen = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: TextStyle(
                fontSize: 12.5,
                color: isDark ? const Color(0xFF94A3B8) : AppColors.muted)),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: highlightGreen
                ? AppColors.goalDot
                : (isDark ? Colors.white : AppColors.ink),
          ),
        ),
      ],
    );
  }
}


/// ===============================================================
/// VOUCHER PICKER SHEET (Daily Tail colours)
/// ===============================================================
class _VoucherPickerSheet extends StatefulWidget {
  final double subtotal;
  final bool hasOrderedBefore;
  final _ShopVoucher? selectedDiscount;
  final _ShopVoucher? selectedShipping;

  const _VoucherPickerSheet({
    required this.subtotal,
    required this.hasOrderedBefore,
    required this.selectedDiscount,
    required this.selectedShipping,
  });

  @override
  State<_VoucherPickerSheet> createState() => _VoucherPickerSheetState();
}

class _VoucherPickerSheetState extends State<_VoucherPickerSheet> {
  _ShopVoucher? _d;
  _ShopVoucher? _s;

  @override
  void initState() {
    super.initState();
    _d = widget.selectedDiscount;
    _s = widget.selectedShipping;
  }

  bool _eligible(_ShopVoucher v) =>
      v.isEligible(widget.subtotal, widget.hasOrderedBefore);

  bool get _shipFree =>
      (_s != null && _eligible(_s!)) ||
          (_d != null && _d!.includesFreeShipping && _eligible(_d!));

  double get _saving =>
      (_d != null && _eligible(_d!) ? _d!.discountFor(widget.subtotal) : 0) +
          (_shipFree ? _standardShippingFee : 0);

  Widget _section(String title, List<_ShopVoucher> list) {
    final eligible = list.where(_eligible).toList()
      ..sort((a, b) => b
          .discountFor(widget.subtotal)
          .compareTo(a.discountFor(widget.subtotal)));
    final locked = list
        .where((v) =>
    !_eligible(v) && !(v.firstOrderOnly && widget.hasOrderedBefore))
        .toList();
    if (eligible.isEmpty && locked.isEmpty) return const SizedBox.shrink();
    final bestId = (eligible.isNotEmpty && !eligible.first.isShipping)
        ? eligible.first.id
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(title,
              style:
              const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
        ),
        for (final v in eligible)
          _ticket(v, enabled: true, isBest: v.id == bestId),
        for (final v in locked) _ticket(v, enabled: false, isBest: false),
        const SizedBox(height: 6),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final discounts = _shopVouchers.where((v) => !v.isShipping).toList();
    final shipping = _shopVouchers.where((v) => v.isShipping).toList();

    return SafeArea(
      child: ConstrainedBox(
        constraints:
        BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.muted.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Vouchers',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              const Text(
                  'One discount voucher + one shipping voucher per order',
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _section('Discount vouchers', discounts),
                    _section('Shipping vouchers', shipping),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, (_d, _s)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    _saving > 0
                        ? 'Apply · You save ${_shopPrice(_saving)}'
                        : 'Continue without vouchers',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ticket(_ShopVoucher v,
      {required bool enabled, required bool isBest}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = v.isShipping ? _s?.id == v.id : _d?.id == v.id;
    final save = v.discountFor(widget.subtotal);
    final stubColor = v.isShipping ? AppColors.sand : AppColors.blue;

    String detail;
    if (!enabled) {
      detail = v.minSpend > widget.subtotal
          ? 'Add ${_shopPrice(v.minSpend - widget.subtotal)} more to use'
          : (v.expires.isNotEmpty ? v.expires : 'Not eligible');
    } else if (v.isShipping) {
      detail = 'Saves ${_shopPrice(_standardShippingFee)} on delivery';
    } else {
      detail = 'You save ${_shopPrice(save)} · ${v.expires}';
    }

    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: InkWell(
        onTap: enabled
            ? () => setState(() {
          if (v.isShipping) {
            _s = isSelected ? null : v;
          } else {
            _d = isSelected ? null : v;
          }
        })
            : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1B222C) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? (isDark ? AppColors.blue : AppColors.ink)
                  : (isDark ? const Color(0xFF334152) : AppColors.line),
              width: isSelected ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                // Left Ticket Badge (Matches Goodies Home Coupons)
                Container(
                  width: 95,
                  decoration: BoxDecoration(
                    color: stubColor,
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
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink.withOpacity(0.7),
                        ),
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                v.title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: isDark ? Colors.white : AppColors.ink,
                                ),
                              ),
                            ),
                            if (isBest)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.sand,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'BEST',
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          v.subtitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                detail,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: enabled
                                      ? AppColors.ink
                                      : AppColors.muted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (enabled)
                              Icon(
                                isSelected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: isSelected
                                    ? AppColors.ink
                                    : AppColors.muted,
                                size: 22,
                              )
                            else
                              Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.muted.withOpacity(0.5),
                                size: 18,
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
        ),
      ),
    );
  }
}
