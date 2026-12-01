ALTER TABLE user_saved_addresses ADD COLUMN latitude REAL;
ALTER TABLE user_saved_addresses ADD COLUMN longitude REAL;

ALTER TABLE goodies_orders ADD COLUMN delivery_latitude REAL;
ALTER TABLE goodies_orders ADD COLUMN delivery_longitude REAL;
