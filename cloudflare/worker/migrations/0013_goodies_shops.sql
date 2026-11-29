CREATE TABLE IF NOT EXISTS goodies_shops (
  shop_id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  location TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  is_official INTEGER NOT NULL DEFAULT 1 CHECK (is_official IN (0, 1)),
  badge TEXT NOT NULL DEFAULT '',
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE goodies_products ADD COLUMN shop_id TEXT NOT NULL DEFAULT 'daily-tail-haven';

CREATE INDEX IF NOT EXISTS goodies_products_shop_idx
  ON goodies_products(shop_id);

CREATE TABLE IF NOT EXISTS goodies_shop_messages (
  message_id TEXT PRIMARY KEY NOT NULL,
  shop_id TEXT NOT NULL,
  firebase_uid TEXT NOT NULL,
  sender_role TEXT NOT NULL CHECK (sender_role IN ('buyer', 'shop')),
  message_text TEXT NOT NULL,
  product_id TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS goodies_shop_messages_user_idx
  ON goodies_shop_messages(firebase_uid, shop_id, created_at ASC);

INSERT INTO goodies_shops (
  shop_id, name, location, description, is_official, badge, sort_order
) VALUES
(
  'orijen-official-ph',
  'ORIJEN Official Philippines',
  'Taguig City, Metro Manila',
  'Authorized ORIJEN & biologically appropriate pet nutrition store.',
  1,
  'OFFICIAL STORE',
  1
),
(
  'daily-tail-haven',
  'Daily Tail Pet Haven',
  'Metro Manila, PH',
  'Official Daily Tail curated nutrition, wellness, and care essentials.',
  1,
  'DAILY TAIL',
  2
),
(
  'pet-warehouse-ph',
  'Pet Warehouse PH',
  'Makati City, Metro Manila',
  'Trusted pet specialty store for food, toys, crates, and slow feeders.',
  1,
  'PARTNER SHOP',
  3
),
(
  'pet-friendlys-ph',
  'Pet Friendly''s PH',
  'Quezon City, Metro Manila',
  'Specialty pet nutrition and natural freerun formulas.',
  1,
  'PARTNER SHOP',
  4
)
ON CONFLICT(shop_id) DO UPDATE SET
  name = excluded.name,
  location = excluded.location,
  description = excluded.description,
  is_official = excluded.is_official,
  badge = excluded.badge,
  sort_order = excluded.sort_order,
  updated_at = CURRENT_TIMESTAMP;

UPDATE goodies_products SET product_url = '';

UPDATE goodies_products
SET shop_id = 'orijen-official-ph',
    seller_name = 'ORIJEN Official Philippines',
    seller_location = 'Taguig City, Metro Manila'
WHERE product_id IN ('p1', 'p14');

UPDATE goodies_products
SET shop_id = 'daily-tail-haven',
    seller_name = 'Daily Tail Pet Haven',
    seller_location = 'Metro Manila, PH'
WHERE product_id IN ('p2', 'p3', 'p4', 'p5', 'p8', 'p9', 'p10', 'p16');

UPDATE goodies_products
SET shop_id = 'pet-warehouse-ph',
    seller_name = 'Pet Warehouse PH',
    seller_location = 'Makati City, Metro Manila'
WHERE product_id IN ('p6', 'p7', 'p11', 'p12', 'p13');

UPDATE goodies_products
SET shop_id = 'pet-friendlys-ph',
    seller_name = 'Pet Friendly''s PH',
    seller_location = 'Quezon City, Metro Manila'
WHERE product_id IN ('p15');
