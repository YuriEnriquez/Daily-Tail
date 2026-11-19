-- When an owner adds a custom place, remove its matching OSM copy so it is
-- shown only once. Match only same-category records close to the supplied pin.
-- Common descriptive words and spaces are stripped to handle small name variants.
CREATE TRIGGER IF NOT EXISTS remove_osm_duplicate_after_custom_place_insert
AFTER INSERT ON custom_nearby_places
BEGIN
  DELETE FROM nearby_places
  WHERE category = NEW.category
    AND abs(latitude - NEW.latitude) <= 0.0025
    AND abs(longitude - NEW.longitude) <= 0.0025
    AND length(
      replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
        lower(name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
        'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
    ) >= 5
    AND (
      replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
        lower(name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
        'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
      =
      replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
        lower(NEW.name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
        'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
      OR instr(
        replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
          lower(name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
          'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', ''),
        replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
          lower(NEW.name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
          'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
      ) > 0
      OR instr(
        replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
          lower(NEW.name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
          'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', ''),
        replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
          lower(name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
          'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
      ) > 0
    );
END;

CREATE TRIGGER IF NOT EXISTS remove_osm_duplicate_after_custom_place_update
AFTER UPDATE OF name, category, latitude, longitude ON custom_nearby_places
BEGIN
  DELETE FROM nearby_places
  WHERE category = NEW.category
    AND abs(latitude - NEW.latitude) <= 0.0025
    AND abs(longitude - NEW.longitude) <= 0.0025
    AND length(
      replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
        lower(name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
        'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
    ) >= 5
    AND (
      replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
        lower(name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
        'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
      =
      replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
        lower(NEW.name), 'veterinary', ''), 'animal', ''), 'clinic', ''), 'hospital', ''),
        'grooming', ''), 'center', ''), 'pet', ''), 'and', ''), ' ', ''), '-', '')
    );
END;
