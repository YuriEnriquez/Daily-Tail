ALTER TABLE custom_nearby_places RENAME TO custom_nearby_vet;
ALTER TABLE custom_nearby_vet
  ADD COLUMN emergency_vet INTEGER NOT NULL DEFAULT 0
  CHECK (emergency_vet IN (0, 1));

CREATE INDEX IF NOT EXISTS custom_nearby_vet_coordinates_idx
  ON custom_nearby_vet(latitude, longitude);
