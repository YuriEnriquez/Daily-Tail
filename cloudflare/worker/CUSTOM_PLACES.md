# Adding a custom nearby vet

Custom vet listings are stored in `custom_nearby_vet`; they do not need OSM IDs or URLs.

1. Apply all pending migrations, including `0010_custom_nearby_vet.sql`, and deploy the Worker.
2. Insert a row in the Cloudflare D1 console, or with Wrangler:

```sql
INSERT INTO custom_nearby_vet
  (place_id, name, category, latitude, longitude, address, phone, website, opening_hours, notes, emergency_vet)
VALUES
  ('my-clinic-01', 'Clinic name', 'vet', 14.40000, 120.94000,
   'Full street address', '+63 900 000 0000', NULL, NULL, 'Added by app owner', 0);
```

Use a unique `place_id` and actual latitude/longitude. Set `emergency_vet` to `1` if the clinic offers emergency veterinary service, otherwise `0`. Optional contact and hours fields can be `NULL`.

Find Vet reads only from this table. Activity places continue to use the OpenStreetMap database. Clinics marked with `emergency_vet = 1` show an emergency-service badge.
