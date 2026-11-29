CREATE TABLE IF NOT EXISTS bai_vet_registry (
  registry_id TEXT PRIMARY KEY,
  registration_no TEXT NOT NULL,
  facility_name TEXT NOT NULL,
  address TEXT NOT NULL,
  registration_type TEXT NOT NULL,
  registered_on TEXT NOT NULL,
  valid_until TEXT NOT NULL,
  region TEXT NOT NULL,
  source_as_of TEXT NOT NULL,
  source_url TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS bai_vet_registry_name_idx
  ON bai_vet_registry(facility_name);
