import { spawnSync } from "node:child_process";
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const worker = path.resolve(here, "..");
const areas = [
  { label: "PCU Cavite Campus", lat: 14.29306, lon: 120.96351 },
  { label: "Old Imus Plaza", lat: 14.42970, lon: 120.93670 },
];
const publicEndpoints = [
  "https://overpass-api.de/api/interpreter",
  "https://overpass.nchc.org.tw/api/interpreter",
  "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
  "https://overpass.private.coffee/api/interpreter",
];
const nextgisKey = process.env.NEXTGIS_OVERPASS_API_KEY?.trim();
const endpoints = [
  ...(nextgisKey
    ? [`https://overpass.nextgis.com/${encodeURIComponent(nextgisKey)}/api/interpreter`]
    : []),
  ...publicEndpoints,
];
const failedGroups = [];

function sql(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  if (typeof value === "number") return Number.isFinite(value) ? String(value) : "NULL";
  return `'${String(value).replaceAll("'", "''")}'`;
}

function classify(tags) {
  if (tags.amenity === "veterinary" || tags.healthcare === "veterinary") return "vet";
  if (tags.leisure === "dog_park") return "dog_park";
  if (tags.amenity === "cafe") return "pet_cafe";
  return "trail";
}

function queriesFor({ lat, lon }) {
  const around = `(around:15000,${lat},${lon})`;
  return [
    {
      label: "vets",
      query: `[out:json][timeout:15];(nwr["amenity"="veterinary"]${around};nwr["healthcare"="veterinary"]${around};);out center tags;`,
    },
    {
      label: "dog parks",
      query: `[out:json][timeout:15];nwr["leisure"="dog_park"]${around};out center tags;`,
    },
    {
      label: "pet-friendly cafes",
      query: `[out:json][timeout:15];(nwr["amenity"="cafe"]["dog"~"yes|designated|permissive|leashed",i]${around};nwr["amenity"="cafe"]["pets"~"yes|allowed|leashed",i]${around};nwr["amenity"="cafe"]["name"~"pet|paw|dog|cat",i]${around};);out center tags;`,
    },
    {
      label: "trails",
      query: `[out:json][timeout:15];(nwr["highway"="trailhead"]${around};nwr["route"~"hiking|foot|dog_walking",i]${around};);out center tags;`,
    },
  ];
}

function parseElements(elements) {
  const parsed = new Map();
  for (const element of elements) {
    const tags = element.tags ?? {};
    const position = element.lat != null && element.lon != null
      ? { lat: element.lat, lon: element.lon }
      : element.center;
    if (!position || !Number.isFinite(position.lat) || !Number.isFinite(position.lon)) continue;
    const osmType = String(element.type);
    const osmId = String(element.id);
    const category = classify(tags);
    const fallbackName = {
      vet: "Veterinary clinic",
      dog_park: "Dog park",
      pet_cafe: "Pet-friendly cafe",
      trail: tags.highway === "trailhead" ? "Trailhead" : "Walking trail",
    }[category];
    const addressParts = [
      tags["addr:housenumber"], tags["addr:street"],
      tags["addr:suburb"] ?? tags["addr:district"],
      tags["addr:city"] ?? tags["addr:town"] ?? tags["addr:municipality"],
    ].filter(Boolean);
    // OSM often has coordinates and a name but no postal address. D1 requires
    // address to be non-null, so label missing address data explicitly.
    const address = addressParts.length > 0
      ? addressParts.join(", ")
      : "Address not listed";
    parsed.set(`${osmType}/${osmId}`, {
      osmType, osmId, name: String(tags.name ?? tags.brand ?? fallbackName), category,
      lat: Number(position.lat), lon: Number(position.lon), address,
      phone: tags["contact:phone"] ?? tags.phone ?? tags.mobile ?? null,
      website: tags["contact:website"] ?? tags.website ?? tags.url ?? null,
      hours: tags.opening_hours ?? null,
      osmUrl: `https://www.openstreetmap.org/${osmType}/${osmId}`,
    });
  }
  return parsed;
}

async function fetchGroup(area, group) {
  let lastError;
  for (const endpoint of endpoints) {
    try {
      const response = await fetch(endpoint, {
        method: "POST",
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
          "User-Agent": "DailyTail/1.0 (+https://daily-tail-5c9ff.web.app)",
          "Accept": "application/json",
        },
        body: new URLSearchParams({ data: group.query }),
        signal: AbortSignal.timeout(18_000),
      });
      if (!response.ok) throw new Error(`${response.status} ${response.statusText}`);
      const json = await response.json();
      if (!Array.isArray(json.elements)) throw new Error("Overpass response did not contain elements.");
      const places = parseElements(json.elements);
      console.log(`  ${area.label} · ${group.label}: ${places.size} places.`);
      return places;
    } catch (error) {
      lastError = error;
      console.warn(`  ${group.label}: ${new URL(endpoint).host} timed out or failed; trying another server.`);
    }
  }
  failedGroups.push(`${area.label} · ${group.label}`);
  console.warn(`  ${area.label} · ${group.label}: skipped after all servers failed (${lastError?.message ?? "unknown error"}).`);
  return new Map();
}

console.log("Applying the nearby-places D1 migration...");
const migration = spawnSync("npx", ["wrangler", "d1", "migrations", "apply", "daily-tail-profiles", "--remote"], {
  cwd: worker, stdio: "inherit", shell: process.platform === "win32",
});
if (migration.status !== 0) process.exit(migration.status ?? 1);

const combined = new Map();
for (const area of areas) {
  for (const group of queriesFor(area)) {
    const places = await fetchGroup(area, group);
    for (const [id, place] of places) combined.set(id, place);
    // Keep requests serial and leave public community servers breathing room.
    await new Promise((resolve) => setTimeout(resolve, 600));
  }
}
if (combined.size === 0) {
  console.error("OpenStreetMap returned no records. Existing D1 place records were left untouched.");
  if (!nextgisKey) {
    console.error("All public Overpass servers failed. A no-cost fallback is NextGIS Overpass: create an API key, then set NEXTGIS_OVERPASS_API_KEY before rerunning this command.");
    console.error("Get a key at https://my.nextgis.com/software?tab=api-keys");
  }
  process.exit(2);
}

const values = [...combined.values()].map((place) =>
  `(${sql(place.osmType)},${sql(place.osmId)},${sql(place.name)},${sql(place.category)},${sql(place.lat)},${sql(place.lon)},${sql(place.address)},${sql(place.phone)},${sql(place.website)},${sql(place.hours)},${sql(place.osmUrl)},CURRENT_TIMESTAMP)`,
);
const statements = [];
for (let index = 0; index < values.length; index += 150) {
  statements.push(
    "INSERT INTO nearby_places (osm_type,osm_id,name,category,latitude,longitude,address,phone,website,opening_hours,osm_url,updated_at) VALUES\n" +
      values.slice(index, index + 150).join(",\n") +
      "\nON CONFLICT(osm_type,osm_id) DO UPDATE SET name=excluded.name,category=excluded.category,latitude=excluded.latitude,longitude=excluded.longitude,address=excluded.address,phone=excluded.phone,website=excluded.website,opening_hours=excluded.opening_hours,osm_url=excluded.osm_url,updated_at=CURRENT_TIMESTAMP;",
  );
}
const tempDir = path.join(worker, ".wrangler", "tmp");
await mkdir(tempDir, { recursive: true });
const sqlPath = path.join(tempDir, "nearby-places-refresh.sql");
await writeFile(sqlPath, `${statements.join("\n\n")}\n`, "utf8");
console.log(`Saving ${combined.size} real OpenStreetMap records to Cloudflare D1...`);
const seed = spawnSync("npx", ["wrangler", "d1", "execute", "daily-tail-profiles", "--remote", "--file", sqlPath], {
  cwd: worker, stdio: "inherit", shell: process.platform === "win32",
});
if (seed.status !== 0) process.exit(seed.status ?? 1);

if (failedGroups.length > 0) {
  console.error(`Saved partial results. These groups still need a refresh: ${failedGroups.join("; ")}`);
  console.error("Run npm run db:refresh-places again later to fill missing categories; existing records are kept.");
  process.exitCode = 2;
} else {
  console.log("Nearby-place cache refreshed. Source: OpenStreetMap contributors; verify venue details before visiting.");
}
