CREATE TABLE IF NOT EXISTS custom_nearby_places (
  place_id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('vet', 'dog_park', 'pet_cafe', 'trail')),
  latitude REAL NOT NULL CHECK (latitude >= -90 AND latitude <= 90),
  longitude REAL NOT NULL CHECK (longitude >= -180 AND longitude <= 180),
  address TEXT NOT NULL DEFAULT '',
  phone TEXT,
  website TEXT,
  opening_hours TEXT,
  notes TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS custom_nearby_places_coordinates_idx
  ON custom_nearby_places(latitude, longitude);

CREATE INDEX IF NOT EXISTS custom_nearby_places_category_idx
  ON custom_nearby_places(category);
