CREATE TABLE IF NOT EXISTS nearby_places (
  osm_type TEXT NOT NULL,
  osm_id TEXT NOT NULL,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  address TEXT NOT NULL DEFAULT '',
  phone TEXT,
  website TEXT,
  opening_hours TEXT,
  osm_url TEXT NOT NULL,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (osm_type, osm_id)
);

CREATE INDEX IF NOT EXISTS nearby_places_coordinates_idx
  ON nearby_places(latitude, longitude);
CREATE INDEX IF NOT EXISTS nearby_places_category_idx
  ON nearby_places(category);
