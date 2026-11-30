CREATE TABLE IF NOT EXISTS user_saved_addresses (
  firebase_uid TEXT NOT NULL,
  address_id TEXT NOT NULL,
  recipient_name TEXT NOT NULL,
  phone_number TEXT NOT NULL,
  street_address TEXT NOT NULL,
  city TEXT NOT NULL,
  postal_code TEXT NOT NULL DEFAULT '',
  delivery_notes TEXT NOT NULL DEFAULT '',
  label TEXT NOT NULL DEFAULT 'Home',
  is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (firebase_uid, address_id)
);

CREATE INDEX IF NOT EXISTS user_saved_addresses_owner_idx
  ON user_saved_addresses(firebase_uid, is_default DESC, created_at ASC);

ALTER TABLE user_reminder_preferences
  ADD COLUMN seller_message_notifications INTEGER NOT NULL DEFAULT 1;

CREATE TABLE goodies_orders_new (
  order_id TEXT PRIMARY KEY NOT NULL,
  firebase_uid TEXT NOT NULL,
  buyer_email TEXT NOT NULL DEFAULT '',
  buyer_name TEXT NOT NULL DEFAULT '',
  buyer_phone TEXT NOT NULL DEFAULT '',
  shop_id TEXT NOT NULL DEFAULT 'daily-tail-haven',
  seller_name TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'processing' CHECK (status IN (
    'processing', 'confirmed', 'packed', 'shipped', 'ready_for_delivery',
    'out_for_delivery', 'successful_delivery', 'unsuccessful_delivery', 'cancelled'
  )),
  subtotal REAL NOT NULL DEFAULT 0,
  shipping_fee REAL NOT NULL DEFAULT 0,
  discount REAL NOT NULL DEFAULT 0,
  total_amount REAL NOT NULL DEFAULT 0,
  payment_method TEXT NOT NULL DEFAULT '',
  payment_status TEXT NOT NULL DEFAULT 'pending',
  xendit_session_id TEXT NOT NULL DEFAULT '',
  xendit_checkout_url TEXT NOT NULL DEFAULT '',
  delivery_address TEXT NOT NULL DEFAULT '',
  delivery_instructions TEXT NOT NULL DEFAULT '',
  tracking_number TEXT NOT NULL DEFAULT '',
  delivery_driver_uid TEXT,
  delivery_driver_name TEXT,
  delivery_cancel_reason TEXT,
  delivery_proof_url TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO goodies_orders_new (
  order_id, firebase_uid, buyer_email, buyer_name, shop_id, seller_name, status,
  subtotal, shipping_fee, discount, total_amount, payment_method, delivery_address,
  tracking_number, created_at, updated_at
)
SELECT order_id, firebase_uid, buyer_email, buyer_name, shop_id, seller_name,
  CASE
    WHEN status = 'beingDelivered' THEN 'out_for_delivery'
    WHEN status = 'delivered' THEN 'successful_delivery'
    WHEN status IN ('processing','confirmed','packed','shipped','ready_for_delivery','out_for_delivery','successful_delivery','unsuccessful_delivery','cancelled') THEN status
    ELSE 'processing'
  END,
  subtotal, shipping_fee, discount, total_amount, payment_method, delivery_address,
  tracking_number, created_at, updated_at
FROM goodies_orders;

DROP TABLE goodies_orders;
ALTER TABLE goodies_orders_new RENAME TO goodies_orders;

CREATE INDEX IF NOT EXISTS goodies_orders_shop_idx
  ON goodies_orders(shop_id, created_at DESC);
CREATE INDEX IF NOT EXISTS goodies_orders_status_idx
  ON goodies_orders(status, created_at DESC);
CREATE INDEX IF NOT EXISTS goodies_orders_buyer_idx
  ON goodies_orders(firebase_uid, created_at DESC);
CREATE INDEX IF NOT EXISTS goodies_orders_driver_idx
  ON goodies_orders(delivery_driver_uid, status, created_at DESC);
