CREATE TABLE IF NOT EXISTS goodies_products (
  product_id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  description TEXT NOT NULL,
  details TEXT NOT NULL,
  package_size TEXT NOT NULL,
  image_asset TEXT NOT NULL,
  product_url TEXT NOT NULL DEFAULT '',
  price REAL NOT NULL DEFAULT 0,
  original_price REAL NOT NULL DEFAULT 0,
  in_stock INTEGER NOT NULL DEFAULT 1 CHECK (in_stock IN (0, 1)),
  badge TEXT,
  seller_name TEXT NOT NULL DEFAULT 'Daily Tail Goodies',
  seller_location TEXT NOT NULL DEFAULT 'Metro Manila, PH',
  is_official_seller INTEGER NOT NULL DEFAULT 1 CHECK (is_official_seller IN (0, 1)),
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS goodies_products_category_idx
  ON goodies_products(category);

CREATE TABLE IF NOT EXISTS goodies_product_reviews (
  review_id TEXT PRIMARY KEY NOT NULL,
  product_id TEXT NOT NULL,
  firebase_uid TEXT NOT NULL,
  reviewer_name TEXT NOT NULL,
  pet_info TEXT NOT NULL DEFAULT '',
  rating REAL NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT NOT NULL,
  tags_json TEXT NOT NULL DEFAULT '[]',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS goodies_product_reviews_product_idx
  ON goodies_product_reviews(product_id, created_at DESC);

INSERT INTO goodies_products (
  product_id, name, category, description, details, package_size, image_asset, product_url,
  price, original_price, in_stock, badge, seller_name, seller_location, is_official_seller, sort_order
) VALUES
(
  'p1',
  'ORIJEN Amazing Grains Fit & Trim',
  'Dog Food',
  'High-protein dry dog food · 22.5 lb bag',
  'A weight-management dry food featuring a WholePrey-style recipe. Includes prebiotics, probiotics and fiber for digestive health, plus omega-3 and omega-6 fatty acids for skin and coat support. Biologically appropriate for adult dogs.',
  '22.5 lb bag',
  'assets/images/pet_shop/orijen.png',
  'https://www.chewy.com/orijen-amazing-grains-fit-trim-adult/dp/1106942',
  5999.00, 6599.00, 1, 'TOP SELLER', 'ORIJEN Official Philippines', 'Taguig City, Metro Manila', 1, 1
),
(
  'p2',
  'Eukanuba Premium Performance Puppy Pro',
  'Dog Food',
  'Chicken dry puppy food · 14 lb bag',
  'Complete nutrition for athletic, highly active puppies up to 15 months. The formula provides 28% minimum protein, 18% minimum fat, DHA for brain development, plus glucosamine and chondroitin for healthy joint development.',
  '14 lb bag',
  'assets/images/pet_shop/eukanuba.png',
  'https://www.chewy.com/eukanuba-premium-performance-puppy/dp/5207470',
  2899.00, 3200.00, 1, 'VET CHOICE', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 2
),
(
  'p3',
  'Pedigree Complete Nutrition Grilled Steak & Veg',
  'Dog Food',
  'Adult dry dog food · 40 lb bag',
  'Complete and balanced adult dog kibble made with 36 vitamins, minerals and amino acids. Enriched with protein for lean muscle, prebiotic fiber for digestion, and omega-6 and zinc for healthy skin and radiant coat.',
  '40 lb bag',
  'assets/images/pet_shop/pedigree.png',
  'https://www.chewy.com/pedigree-complete-nutrition-grilled/dp/3969182',
  1499.00, 1750.00, 1, 'BEST VALUE', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 3
),
(
  'p4',
  'IAMS Proactive Health Healthy Adult Chicken',
  'Cat Food',
  'Chicken dry cat food · 16 lb bag',
  'Real farm-raised chicken is the #1 ingredient. Formulated to support digestive health with prebiotics and beet pulp, vital organs, strong immune system, and a silky coat with omega-6 fatty acids.',
  '16 lb bag',
  'assets/images/pet_shop/iams_chicken.png',
  'https://www.chewy.com/iams-proactive-health-healthy-adult/dp/121251',
  1899.00, 2199.00, 1, 'POPULAR', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 4
),
(
  'p5',
  'IAMS Proactive Health Indoor Weight & Hairball',
  'Cat Food',
  'Chicken & turkey dry cat food · 22 lb bag',
  'Indoor adult cat kibble formulated to support healthy weight and eliminate hairballs naturally. Chicken is the first ingredient; includes L-carnitine to burn fat and a proprietary fiber blend.',
  '22 lb bag',
  'assets/images/pet_shop/iams_turkey.png',
  'https://www.chewy.com/iams-proactive-health-indoor-weight/dp/121284',
  2229.00, 2550.00, 1, 'HAIRBALL CARE', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 5
),
(
  'p6',
  'Taste of the Wild Feline Rocky Mountain',
  'Cat Food',
  'Roasted venison & smoked salmon grain-free dry food',
  'A grain-free, all-life-stages cat recipe featuring 42% protein from roasted venison and ocean salmon. Packed with taurine, antioxidants from real berries, and proprietary probiotics.',
  '2 kg bag',
  'assets/images/pet_shop/taste_of_the_wild.jpg',
  'https://www.petwarehouse.ph/cat/taste-of-the-wild-feline-rocky-mountain-with-roasted-venison-smoked-salmon-grain-free-cat-dry-food.html',
  950.00, 1100.00, 1, 'GRAIN FREE', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 6
),
(
  'p7',
  'Kit Cat Chicken Cuisine',
  'Cat Food',
  'Adult cat dry food with chicken & enzymes',
  'Complete adult cat food formulated for urinary tract care and hairball control. Features omega-3 and omega-6 fatty acids, taurine, prebiotics, and added enzymes with zero pork and zero lard.',
  '1.2 kg bag',
  'assets/images/pet_shop/kit_cat.jpg',
  'https://www.petwarehouse.ph/cat/kit-cat-chicken-cuisine-5kg-cat-dry-food.html',
  1965.00, 2200.00, 1, 'URINARY CARE', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 7
),
(
  'p8',
  'Doggo Anti-Parasitic Pet Shampoo',
  'Care',
  'Anti-parasitic shampoo for dogs & cats · 250ml',
  'Specially formulated medicated shampoo to combat external parasites like ticks and fleas while soothing irritated skin. Long-lasting fresh fragrance that leaves coats soft, clean and deodorized.',
  '250 ml bottle',
  'assets/images/pet_shop/doggo_anti_parasitic_pet_shampoo.jpg',
  'https://www.petwarehouse.ph/dog/doggo-anti-parasitic-pet-shampoo.html',
  179.00, 220.00, 1, 'HOT DEAL', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 8
),
(
  'p9',
  'Brit Animals Complete Rabbit Junior Food',
  'Small Pet Food',
  'Complete dry food for junior rabbits · 300g',
  'Super-premium complete food for young rabbits aged 4 to 20 weeks. Made with alfalfa, dandelion, mountain herbs and linseed, featuring 16% protein and 3% fat to support digestion, teeth abrasion and immune vitality.',
  '300 g pack',
  'assets/images/pet_shop/brit_animals_complete_rabbit_junior_food.jpg',
  'https://www.petwarehouse.ph/small-pet/brit-animals-complete-rabbit-junior-food.html',
  195.00, 230.00, 1, 'JUNIOR CARE', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 9
),
(
  'p10',
  'Nutrilogic Mixed Harvest Bird Food',
  'Bird Food',
  'Fortified seed and grain mix for birds · 400g',
  'An all-natural 400g seed and grain blend fortified with essential avian vitamins and minerals. Perfect for lovebirds, cockatiels, parakeets, conures, and parrots.',
  '400 g bag',
  'assets/images/pet_shop/mixed_harvest.jpg',
  'https://www.petwarehouse.ph/small-pet/nutrilogic-mixed-harvest-400g-bird-food.html',
  120.00, 150.00, 1, 'HEALTHY MIX', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 10
),
(
  'p11',
  'Spike Plush Monkey Dog Toy',
  'Toys',
  'Durable plush squeaker toy for dogs',
  'Soft yet reinforced plush monkey toy designed for interactive playtime, fetching, and cuddles. Features a hidden squeaker to stimulate canine curiosity.',
  'One plush toy',
  'assets/images/pet_shop/spike.jpg',
  'https://www.petwarehouse.ph/dog/spike-plush-monkey-dog-toy.html',
  295.00, 350.00, 1, 'PLAYTIME', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 11
),
(
  'p12',
  'Purple Foldable Pet Crate',
  'Home',
  'Foldable steel cage for dogs and cats · Size 3',
  'Durable coated wire crate with collapsible fold-flat mechanism. Includes removable leak-proof base tray, secure double latches, and carrying handle for vet trips or home resting.',
  'Size 3 (Medium)',
  'assets/images/pet_shop/purple_pet_crate.jpg',
  'https://www.petwarehouse.ph/dog/pet-crates-purple-foldable-cage.html',
  1450.00, 1750.00, 0, 'SOLD OUT', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 12
),
(
  'p13',
  'Zee Grass Slow Feeder Bowl Insert',
  'Feeding',
  'Food-grade silicone slow feeder insert for bowls',
  'A food-grade silicone insert that transforms regular bowls into foraging slow feeders. Helps prevent bloat, vomiting, and obesity. Dishwasher-safe with suction cups on bottom.',
  'Large size',
  'assets/images/pet_shop/slow_feeder.jpg',
  'https://www.petwarehouse.ph/dog/zee-grass-slow-feeder-dog-bowl-insert.html',
  295.00, 380.00, 1, 'BLOAT PREVENT', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 13
),
(
  'p14',
  'Orijen Original Dog',
  'Dog Food',
  'High-protein, grain-free dry food for dogs · 11.4kg',
  'Biologically appropriate food for dogs of all breeds and life stages. The recipe is rich in poultry, fish and eggs, with fresh or raw meat ingredients and a limited carbohydrate content. The Pet Friendly''s listing describes 38% protein and 19% carbohydrates. The listed price depends on the selected size; the 11.4kg price was not shown in the available listing, so check the store for current pricing.',
  '11.4 kg bag',
  'assets/images/pet_shop/Orijen_Dog_DryFood_Original.webp',
  'https://petfriendlys.ph/products/orijen-original-dog-11-4kg',
  0, 0, 0, 'SOLD OUT', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 14
),
(
  'p15',
  'Charm Freerun Chicken K9',
  'Dog Food',
  'Freerun chicken dog food · 340g',
  'Charm Freerun Chicken K9 dog food in a 340g pack. The Pet Friendly''s listing shows ₱389.00. Product reviews were not listed on the source page.',
  '340 g pack',
  'assets/images/pet_shop/charm_chicken.webp',
  'https://petfriendlys.ph/products/charm-freerun-chicken-k9-340g',
  389.00, 389.00, 1, 'FREERUN CHICKEN', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 15
),
(
  'p16',
  'Brit Care Puppy Milk',
  'Dog Food',
  'Milk replacer for puppies from birth to 6 weeks',
  'Complete, highly digestible milk replacer for newborn puppies up to 6 weeks old. Enriched with probiotics to support digestion and intended to support early growth, immunity, bones and teeth. The source also notes it can supplement growing puppies, pregnant or lactating dogs, and dogs recovering from illness. The listing shows ₱890.00 and currently marks the product sold out.',
  'Puppy milk replacer',
  'assets/images/pet_shop/brit_care_puppy_milk.webp',
  'https://petfriendlys.ph/products/brit-care-puppy-milk',
  890.00, 890.00, 0, 'SOLD OUT', 'Daily Tail Pet Haven', 'Metro Manila, PH', 1, 16
)
ON CONFLICT(product_id) DO UPDATE SET
  name = excluded.name,
  category = excluded.category,
  description = excluded.description,
  details = excluded.details,
  package_size = excluded.package_size,
  image_asset = excluded.image_asset,
  product_url = excluded.product_url,
  price = excluded.price,
  original_price = excluded.original_price,
  in_stock = excluded.in_stock,
  badge = excluded.badge,
  seller_name = excluded.seller_name,
  seller_location = excluded.seller_location,
  is_official_seller = excluded.is_official_seller,
  sort_order = excluded.sort_order,
  updated_at = CURRENT_TIMESTAMP;
