CREATE TABLE IF NOT EXISTS goodies_orders (
  order_id TEXT PRIMARY KEY NOT NULL,
  firebase_uid TEXT NOT NULL,
  buyer_email TEXT NOT NULL DEFAULT '',
  buyer_name TEXT NOT NULL DEFAULT '',
  shop_id TEXT NOT NULL DEFAULT 'daily-tail-haven',
  seller_name TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'processing' CHECK (status IN ('processing', 'beingDelivered', 'delivered')),
  subtotal REAL NOT NULL DEFAULT 0,
  shipping_fee REAL NOT NULL DEFAULT 0,
  discount REAL NOT NULL DEFAULT 0,
  total_amount REAL NOT NULL DEFAULT 0,
  payment_method TEXT NOT NULL DEFAULT '',
  delivery_address TEXT NOT NULL DEFAULT '',
  tracking_number TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS goodies_orders_shop_idx
  ON goodies_orders(shop_id, created_at DESC);

CREATE INDEX IF NOT EXISTS goodies_orders_status_idx
  ON goodies_orders(status, created_at DESC);

CREATE TABLE IF NOT EXISTS goodies_order_items (
  item_id TEXT PRIMARY KEY NOT NULL,
  order_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  shop_id TEXT NOT NULL DEFAULT 'daily-tail-haven',
  product_name TEXT NOT NULL,
  package_size TEXT NOT NULL DEFAULT '',
  price REAL NOT NULL DEFAULT 0,
  quantity INTEGER NOT NULL DEFAULT 1
);

CREATE INDEX IF NOT EXISTS goodies_order_items_order_idx
  ON goodies_order_items(order_id);

CREATE TABLE IF NOT EXISTS seller_applications (
  application_id TEXT PRIMARY KEY NOT NULL,
  firebase_uid TEXT NOT NULL DEFAULT '',
  shop_name TEXT NOT NULL,
  owner_name TEXT NOT NULL,
  phone TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  address TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT '',
  business_type TEXT NOT NULL DEFAULT '',
  payout_method TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  approved_shop_id TEXT,
  reviewed_by TEXT,
  reviewed_at TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS seller_applications_status_idx
  ON seller_applications(status, created_at DESC);
