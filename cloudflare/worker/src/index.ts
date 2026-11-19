import { createRemoteJWKSet, jwtVerify, type JWTPayload } from "jose";

interface Env {
  DB: D1Database;
  FIREBASE_PROJECT_ID: string;
}

interface FirebaseClaims extends JWTPayload {
  email?: string;
  name?: string;
  picture?: string;
}

interface UserProfile {
  firebase_uid: string;
  display_name: string;
  email: string;
  photo_url: string | null;
  photo_data?: string | null;
  created_at: string;
  updated_at: string;
}

const firebaseKeys = createRemoteJWKSet(
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"),
);

const allowedOrigins = new Set([
  "http://localhost:3000",
  "http://localhost:5000",
  "http://localhost:8080",
  "http://localhost:5173",
  "https://daily-tail-5c9ff.web.app",
  "https://daily-tail-5c9ff.firebaseapp.com",
]);

function isAllowedOrigin(origin: string | null): origin is string {
  if (!origin) return false;
  if (allowedOrigins.has(origin)) return true;
  try {
    const url = new URL(origin);
    return url.protocol === "http:" &&
      (url.hostname === "localhost" || url.hostname === "127.0.0.1");
  } catch {
    return false;
  }
}

function json(data: unknown, status = 200, origin: string | null = null): Response {
  const headers = new Headers({
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
  });
  if (isAllowedOrigin(origin)) {
    headers.set("Access-Control-Allow-Origin", origin);
    headers.set("Vary", "Origin");
  }
  return new Response(JSON.stringify(data), { status, headers });
}

function corsPreflight(origin: string | null): Response {
  const headers = new Headers({
    "Access-Control-Allow-Methods": "GET, PUT, OPTIONS",
    "Access-Control-Allow-Headers": "Authorization, Content-Type",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin",
  });
  if (isAllowedOrigin(origin)) {
    headers.set("Access-Control-Allow-Origin", origin);
  }
  return new Response(null, { status: 204, headers });
}

interface NearbyPlaceRow {
  osm_type: string;
  osm_id: string;
  name: string;
  category: string;
  latitude: number;
  longitude: number;
  address: string;
  phone: string | null;
  website: string | null;
  opening_hours: string | null;
  osm_url: string;
  updated_at: string;
}

interface CustomNearbyPlaceRow {
  place_id: string;
  name: string;
  category: string;
  latitude: number;
  longitude: number;
  address: string;
  phone: string | null;
  website: string | null;
  opening_hours: string | null;
  emergency_vet: number;
  updated_at: string;
}

interface BaiRegistryRow {
  registry_id: string;
  registration_no: string;
  facility_name: string;
  address: string;
  registration_type: string;
  registered_on: string;
  valid_until: string;
  region: string;
  source_as_of: string;
  source_url: string;
}

async function baiVetRegistry(env: Env, origin: string | null): Promise<Response> {
  const result = await env.DB.prepare(
    `SELECT registry_id, registration_no, facility_name, address, registration_type,
      registered_on, valid_until, region, source_as_of, source_url
     FROM bai_vet_registry ORDER BY facility_name, address`,
  ).all<BaiRegistryRow>();
  const facilities = result.results.map((row) => ({
    id: row.registry_id,
    registrationNumber: row.registration_no,
    name: row.facility_name,
    address: row.address,
    registrationType: row.registration_type,
    registeredOn: row.registered_on,
    validUntil: row.valid_until,
    region: row.region,
    sourceAsOf: row.source_as_of,
    sourceUrl: row.source_url,
  }));
  return json({ source: "philippine-bai-registry", facilities }, 200, origin);
}

function distanceMeters(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const radians = (degrees: number) => degrees * Math.PI / 180;
  const dLat = radians(lat2 - lat1);
  const dLon = radians(lon2 - lon1);
  const a = Math.sin(dLat / 2) ** 2 +
    Math.cos(radians(lat1)) * Math.cos(radians(lat2)) * Math.sin(dLon / 2) ** 2;
  return 6_371_000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

async function nearbyPlaces(url: URL, env: Env, origin: string | null): Promise<Response> {
  const rawLatitude = url.searchParams.get("lat");
  const rawLongitude = url.searchParams.get("lon");
  const latitude = Number(rawLatitude);
  const longitude = Number(rawLongitude);
  const radiusMeters = Math.min(15_000, Math.max(100, Number(url.searchParams.get("radius") ?? 15_000)));
  const categories = (url.searchParams.get("categories") ?? "")
    .split(",").map((value) => value.trim()).filter(Boolean);
  if (rawLatitude === null || rawLongitude === null ||
      !Number.isFinite(latitude) || latitude < -90 || latitude > 90 ||
      !Number.isFinite(longitude) || longitude < -180 || longitude > 180 ||
      !Number.isFinite(radiusMeters)) {
    return json({ error: "Valid latitude and longitude are required." }, 400, origin);
  }

  const latDelta = radiusMeters / 111_000;
  const lonDelta = radiusMeters / (111_000 * Math.max(0.1, Math.cos(latitude * Math.PI / 180)));
  const clauses = ["latitude BETWEEN ? AND ?", "longitude BETWEEN ? AND ?"];
  const bindings: (number | string)[] = [latitude - latDelta, latitude + latDelta, longitude - lonDelta, longitude + lonDelta];
  if (categories.length > 0) {
    clauses.push(`category IN (${categories.slice(0, 8).map(() => "?").join(",")})`);
    bindings.push(...categories.slice(0, 8));
  }
  const result = await env.DB.prepare(
    `SELECT osm_type, osm_id, name, category, latitude, longitude, address, phone, website, opening_hours, osm_url, updated_at FROM nearby_places WHERE ${clauses.join(" AND ")} LIMIT 3000`,
  ).bind(...bindings).all<NearbyPlaceRow>();
  const places = result.results
    .map((place) => ({
      id: `${place.osm_type}/${place.osm_id}`,
      source: "openstreetmap",
      name: place.name,
      category: place.category,
      latitude: place.latitude,
      longitude: place.longitude,
      address: place.address,
      phone: place.phone,
      website: place.website,
      openingHours: place.opening_hours,
      osmUrl: place.osm_url,
      updatedAt: place.updated_at,
      distanceMeters: distanceMeters(latitude, longitude, place.latitude, place.longitude),
    }))
    .filter((place) => place.distanceMeters <= radiusMeters)
    .sort((a, b) => a.distanceMeters - b.distanceMeters);
  return json({ source: "openstreetmap-d1-cache", places }, 200, origin);
}

async function customVets(url: URL, env: Env, origin: string | null): Promise<Response> {
  const latitude = Number(url.searchParams.get("lat"));
  const longitude = Number(url.searchParams.get("lon"));
  const radiusMeters = Math.min(15_000, Math.max(100, Number(url.searchParams.get("radius") ?? 15_000)));
  if (!Number.isFinite(latitude) || latitude < -90 || latitude > 90 ||
      !Number.isFinite(longitude) || longitude < -180 || longitude > 180 ||
      !Number.isFinite(radiusMeters)) {
    return json({ error: "Valid latitude and longitude are required." }, 400, origin);
  }
  const latDelta = radiusMeters / 111_000;
  const lonDelta = radiusMeters / (111_000 * Math.max(0.1, Math.cos(latitude * Math.PI / 180)));
  const result = await env.DB.prepare(
    `SELECT place_id, name, category, latitude, longitude, address, phone, website,
      opening_hours, emergency_vet, updated_at FROM custom_nearby_vet
     WHERE category = 'vet' AND latitude BETWEEN ? AND ? AND longitude BETWEEN ? AND ? LIMIT 1000`,
  ).bind(latitude - latDelta, latitude + latDelta, longitude - lonDelta, longitude + lonDelta)
    .all<CustomNearbyPlaceRow>();
  const places = result.results
    .map((place) => ({
      id: `custom/${place.place_id}`,
      source: "custom-vet-database",
      name: place.name,
      category: "vet",
      latitude: place.latitude,
      longitude: place.longitude,
      address: place.address,
      phone: place.phone,
      website: place.website,
      openingHours: place.opening_hours,
      emergencyVet: place.emergency_vet === 1,
      updatedAt: place.updated_at,
      distanceMeters: distanceMeters(latitude, longitude, place.latitude, place.longitude),
    }))
    .filter((place) => place.distanceMeters <= radiusMeters)
    .sort((a, b) => a.distanceMeters - b.distanceMeters);
  return json({ source: "custom-vet-database", places }, 200, origin);
}

async function authenticate(request: Request, env: Env): Promise<FirebaseClaims | null> {
  const authorization = request.headers.get("Authorization");
  const token = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!token) return null;

  try {
    const { payload } = await jwtVerify(token, firebaseKeys, {
      issuer: `https://securetoken.google.com/${env.FIREBASE_PROJECT_ID}`,
      audience: env.FIREBASE_PROJECT_ID,
      algorithms: ["RS256"],
    });
    if (typeof payload.sub !== "string" || payload.sub.length === 0) return null;
    return payload as FirebaseClaims;
  } catch (_) {
    return null;
  }
}

async function getProfile(env: Env, claims: FirebaseClaims): Promise<UserProfile> {
  const uid = claims.sub!;
  const row = await env.DB.prepare(
    "SELECT firebase_uid, display_name, email, photo_url, photo_data, created_at, updated_at FROM user_profiles WHERE firebase_uid = ?",
  ).bind(uid).first<UserProfile>();

  if (row) return row;
  await env.DB.prepare(`
    INSERT INTO user_profiles (firebase_uid, display_name, email, photo_url)
    VALUES (?, ?, ?, ?)
    ON CONFLICT(firebase_uid) DO NOTHING
  `).bind(uid, claims.name ?? "", claims.email ?? "", claims.picture ?? null).run();

  const created = await env.DB.prepare(
    "SELECT firebase_uid, display_name, email, photo_url, photo_data, created_at, updated_at FROM user_profiles WHERE firebase_uid = ?",
  ).bind(uid).first<UserProfile>();
  if (!created) throw new Error("Could not create the profile record.");
  return created;
}

async function saveProfile(request: Request, env: Env, claims: FirebaseClaims): Promise<UserProfile | Response> {
  const contentLength = Number(request.headers.get("Content-Length") ?? "0");
  if (contentLength > 1_500_000) return json({ error: "Profile request is too large." }, 413);

  let body: unknown;
  try {
    body = await request.json();
  } catch (_) {
    return json({ error: "A JSON profile body is required." }, 400);
  }
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return json({ error: "A JSON profile body is required." }, 400);
  }
  const displayName = (body as Record<string, unknown>).displayName;
  const photoData = (body as Record<string, unknown>).photoData;
  if (photoData !== undefined && photoData !== null && (typeof photoData !== "string" || photoData.length > 1_400_000)) {
    return json({ error: "Profile photo is too large. Choose a smaller image." }, 413);
  }
  if (typeof displayName !== "string" || displayName.trim().length === 0 || displayName.trim().length > 100) {
    return json({ error: "Name must contain 1 to 100 characters." }, 400);
  }

  const uid = claims.sub!;
  const cleanName = displayName.trim();
  await env.DB.prepare(`
    INSERT INTO user_profiles (firebase_uid, display_name, email, photo_url, photo_data)
    VALUES (?, ?, ?, ?, ?)
    ON CONFLICT(firebase_uid) DO UPDATE SET
      display_name = excluded.display_name,
      email = excluded.email,
      photo_url = COALESCE(user_profiles.photo_url, excluded.photo_url),
      photo_data = CASE WHEN ? THEN excluded.photo_data ELSE user_profiles.photo_data END,
      updated_at = CURRENT_TIMESTAMP
  `).bind(uid, cleanName, claims.email ?? "", claims.picture ?? null, photoData ?? null, photoData !== undefined ? 1 : 0).run();

  const saved = await env.DB.prepare(
    "SELECT firebase_uid, display_name, email, photo_url, photo_data, created_at, updated_at FROM user_profiles WHERE firebase_uid = ?",
  ).bind(uid).first<UserProfile>();
  if (!saved) return json({ error: "Could not read the saved profile." }, 500);
  return saved;
}

async function syncUserData(request: Request, env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const raw = await request.text();
  if (raw.length > 5_500_000) return json({ error: "Profile data is too large. Choose smaller photos." }, 413, origin);
  let data: any;
  try { data = JSON.parse(raw); } catch { return json({ error: "Invalid JSON." }, 400, origin); }
  if (!data || !Array.isArray(data.pets) || !Array.isArray(data.reminders) || !Array.isArray(data.events)) {
    return json({ error: "Pets, reminders and events must be arrays." }, 400, origin);
  }
  const uid = claims.sub!;
  const pets = data.pets.slice(0, 100);
  const reminders = data.reminders.slice(0, 1000);
  const events = data.events.slice(0, 1000);
  const statements: D1PreparedStatement[] = [];
  for (const p of pets) statements.push(env.DB.prepare(`
    INSERT INTO user_pets(firebase_uid,pet_id,name,type,breed,birthday,age_years,profile_photo,cover_photo,bio,avatar,weight_kg)
    VALUES(?,?,?,?,?,?,?,?,?,?,?,?)
    ON CONFLICT(firebase_uid,pet_id) DO UPDATE SET
      name=excluded.name,type=excluded.type,breed=excluded.breed,birthday=excluded.birthday,
      age_years=excluded.age_years,profile_photo=excluded.profile_photo,cover_photo=excluded.cover_photo,
      bio=excluded.bio,avatar=excluded.avatar,weight_kg=excluded.weight_kg,updated_at=CURRENT_TIMESTAMP
  `).bind(uid, String(p.id), String(p.name), String(p.type), String(p.breed), p.birthday ?? null,
    Number.isInteger(p.ageYears) ? p.ageYears : null, p.photo ?? null, p.cover ?? null, String(p.bio ?? ""), Number(p.avatar ?? 0),
    typeof p.weightKg === "number" && p.weightKg > 0 && p.weightKg < 300 ? p.weightKg : null));
  statements.push(pets.length === 0
    ? env.DB.prepare("DELETE FROM user_pets WHERE firebase_uid = ?").bind(uid)
    : env.DB.prepare(`DELETE FROM user_pets WHERE firebase_uid = ? AND pet_id NOT IN (${pets.map(() => "?").join(",")})`)
      .bind(uid, ...pets.map((p: any) => String(p.id))));
  for (const r of reminders) statements.push(env.DB.prepare(`
    INSERT INTO user_reminders(firebase_uid,reminder_id,kind,title,pet_name,due_at,repeat_days,alarm,notes,last_done,repeat_minutes,reminder_mode,sound_name,volume_level)
    VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)
    ON CONFLICT(firebase_uid,reminder_id) DO UPDATE SET
      kind=excluded.kind,title=excluded.title,pet_name=excluded.pet_name,due_at=excluded.due_at,
      repeat_days=excluded.repeat_days,alarm=excluded.alarm,notes=excluded.notes,last_done=excluded.last_done,
      repeat_minutes=excluded.repeat_minutes,reminder_mode=excluded.reminder_mode,sound_name=excluded.sound_name,volume_level=excluded.volume_level,
      updated_at=CURRENT_TIMESTAMP
  `).bind(uid, String(r.id), String(r.kind), String(r.title), String(r.pet ?? ""), String(r.due), Number(r.repeatDays ?? 0),
    r.alarm === false ? 0 : 1, String(r.notes ?? ""), r.lastDone ?? null, Number(r.repeatMinutes ?? (Number(r.repeatDays ?? 0) * 1440)),
    String(r.reminderMode ?? "alarm"), String(r.soundName ?? "default"), String(r.volumeLevel ?? "normal")));
  statements.push(reminders.length === 0
    ? env.DB.prepare("DELETE FROM user_reminders WHERE firebase_uid = ?").bind(uid)
    : env.DB.prepare(`DELETE FROM user_reminders WHERE firebase_uid = ? AND reminder_id NOT IN (${reminders.map(() => "?").join(",")})`)
      .bind(uid, ...reminders.map((r: any) => String(r.id))));
  for (const e of events) statements.push(env.DB.prepare(`
    INSERT INTO user_calendar_events(firebase_uid,event_id,event_date,title,kind,event_time,pet_name)
    VALUES(?,?,?,?,?,?,?)
    ON CONFLICT(firebase_uid,event_id) DO UPDATE SET
      event_date=excluded.event_date,title=excluded.title,kind=excluded.kind,event_time=excluded.event_time,
      pet_name=excluded.pet_name,updated_at=CURRENT_TIMESTAMP
  `).bind(uid, String(e.id), String(e.date), String(e.title), String(e.kind), String(e.time ?? ""), e.pet ?? null));
  statements.push(events.length === 0
    ? env.DB.prepare("DELETE FROM user_calendar_events WHERE firebase_uid = ?").bind(uid)
    : env.DB.prepare(`DELETE FROM user_calendar_events WHERE firebase_uid = ? AND event_id NOT IN (${events.map(() => "?").join(",")})`)
      .bind(uid, ...events.map((e: any) => String(e.id))));
  const prefs = data.settings ?? {};
  statements.push(env.DB.prepare(`
    INSERT INTO user_reminder_preferences(firebase_uid,appointments,activities,birthdays,trusted_vet_name,trusted_vet_phone,default_reminder_mode,default_alert_volume,default_alert_sound)
    VALUES(?,?,?,?,?,?,?,?,?) ON CONFLICT(firebase_uid) DO UPDATE SET
      appointments=excluded.appointments, activities=excluded.activities, birthdays=excluded.birthdays,
      trusted_vet_name=excluded.trusted_vet_name,trusted_vet_phone=excluded.trusted_vet_phone,
      default_reminder_mode=excluded.default_reminder_mode,default_alert_volume=excluded.default_alert_volume,
      default_alert_sound=excluded.default_alert_sound,
      updated_at=CURRENT_TIMESTAMP
  `).bind(uid, prefs.appointments === false ? 0 : 1, prefs.activities === false ? 0 : 1, prefs.birthdays === false ? 0 : 1,
    String(prefs.trustedVetName ?? ""), String(prefs.trustedVetPhone ?? ""),
    prefs.defaultReminderMode === "notification" ? "notification" : "alarm",
    ["quiet", "normal", "loud"].includes(String(prefs.defaultAlertVolume)) ? String(prefs.defaultAlertVolume) : "normal",
    typeof prefs.defaultAlertSound === "string" ? prefs.defaultAlertSound.slice(0, 100) : "default"));
  await env.DB.batch(statements);
  return json({ ok: true }, 200, origin);
}

async function loadUserData(env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const uid = claims.sub!;
  const [pets, reminders, events, settings] = await Promise.all([
    env.DB.prepare("SELECT pet_id AS id,name,type,breed,birthday,age_years AS ageYears,profile_photo AS photo,cover_photo AS cover,bio,avatar,weight_kg AS weightKg FROM user_pets WHERE firebase_uid = ? ORDER BY rowid").bind(uid).all(),
    env.DB.prepare("SELECT reminder_id AS id,kind,title,pet_name AS pet,due_at AS due,repeat_days AS repeatDays,repeat_minutes AS repeatMinutes,reminder_mode AS reminderMode,sound_name AS soundName,volume_level AS volumeLevel,alarm,notes,last_done AS lastDone FROM user_reminders WHERE firebase_uid = ? ORDER BY due_at").bind(uid).all(),
    env.DB.prepare("SELECT event_id AS id,event_date AS date,title,kind,event_time AS time,pet_name AS pet FROM user_calendar_events WHERE firebase_uid = ? ORDER BY event_date").bind(uid).all(),
    env.DB.prepare("SELECT appointments,activities,birthdays,trusted_vet_name AS trustedVetName,trusted_vet_phone AS trustedVetPhone,default_reminder_mode AS defaultReminderMode,default_alert_volume AS defaultAlertVolume,default_alert_sound AS defaultAlertSound FROM user_reminder_preferences WHERE firebase_uid = ?").bind(uid).first(),
  ]);
  return json({ pets: pets.results, reminders: reminders.results, events: events.results, settings }, 200, origin);
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    const origin = request.headers.get("Origin");

    if (request.method === "OPTIONS") return corsPreflight(origin);
    if (url.pathname === "/api/health" && request.method === "GET") {
      try {
        await env.DB.prepare("SELECT 1").first();
        return json({ ok: true, service: "daily-tail-profile-api", database: "connected" }, 200, origin);
      } catch (_) {
        return json({ ok: false, database: "unavailable" }, 503, origin);
      }
    }
    if (url.pathname === "/api/places" && request.method === "GET") {
      try {
        return await nearbyPlaces(url, env, origin);
      } catch (_) {
        return json({ error: "Saved nearby places are temporarily unavailable." }, 503, origin);
      }
    }
    if (url.pathname === "/api/vets" && request.method === "GET") {
      try {
        return await customVets(url, env, origin);
      } catch (_) {
        return json({ error: "Custom vet listings are temporarily unavailable." }, 503, origin);
      }
    }
    if (url.pathname === "/api/vet-registry" && request.method === "GET") {
      try {
        return await baiVetRegistry(env, origin);
      } catch (_) {
        return json({ error: "The BAI clinic registry is temporarily unavailable." }, 503, origin);
      }
    }
    if (url.pathname !== "/api/profile" && url.pathname !== "/api/data") return json({ error: "Not found." }, 404, origin);

    const claims = await authenticate(request, env);
    if (!claims) return json({ error: "Sign in is required." }, 401, origin);

    try {
      if (url.pathname === "/api/data" && request.method === "GET") return await loadUserData(env, claims, origin);
      if (url.pathname === "/api/data" && request.method === "PUT") return await syncUserData(request, env, claims, origin);
      if (url.pathname === "/api/data") return json({ error: "Method not allowed." }, 405, origin);
      if (request.method === "GET") {
        return json(await getProfile(env, claims), 200, origin);
      }
      if (request.method === "PUT") {
        const result = await saveProfile(request, env, claims);
        return result instanceof Response ? json(await result.json(), result.status, origin) : json(result, 200, origin);
      }
      return json({ error: "Method not allowed." }, 405, origin);
    } catch (_) {
      return json({ error: "Could not access the profile." }, 500, origin);
    }
  },
};
