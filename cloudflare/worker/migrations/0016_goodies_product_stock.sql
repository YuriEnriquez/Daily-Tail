ALTER TABLE goodies_products ADD COLUMN stock_qty INTEGER NOT NULL DEFAULT 25;

UPDATE goodies_products
SET stock_qty = CASE WHEN in_stock = 1 THEN 25 ELSE 0 END;
