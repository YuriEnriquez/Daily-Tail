import { createRemoteJWKSet, jwtVerify, type JWTPayload } from "jose";

interface Env {
  DB: D1Database;
  FIREBASE_PROJECT_ID: string;
  XENDIT_SECRET_KEY?: string;
  XENDIT_WEBHOOK_TOKEN?: string;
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
  "https://daily-tail-portal.daily-tail-profile-api.workers.dev",
  "https://daily-tail-portal.pages.dev",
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
    "Access-Control-Allow-Methods": "GET, POST, PUT, OPTIONS",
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

interface CustomNearbyActivityRow {
  place_id: string;
  name: string;
  category: string;
  latitude: number;
  longitude: number;
  address: string;
  phone: string | null;
  website: string | null;
  opening_hours: string | null;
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

async function customActivityPlaces(url: URL, env: Env, origin: string | null): Promise<Response> {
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
      opening_hours, updated_at FROM custom_nearby_activity
     WHERE latitude BETWEEN ? AND ? AND longitude BETWEEN ? AND ? LIMIT 1000`,
  ).bind(latitude - latDelta, latitude + latDelta, longitude - lonDelta, longitude + lonDelta)
    .all<CustomNearbyActivityRow>();
  const places = result.results
    .map((place) => ({
      id: `custom-activity/${place.place_id}`,
      source: "custom-activity-database",
      name: place.name,
      category: place.category,
      latitude: place.latitude,
      longitude: place.longitude,
      address: place.address,
      phone: place.phone,
      website: place.website,
      openingHours: place.opening_hours,
      updatedAt: place.updated_at,
      distanceMeters: distanceMeters(latitude, longitude, place.latitude, place.longitude),
    }))
    .filter((place) => place.distanceMeters <= radiusMeters)
    .sort((a, b) => a.distanceMeters - b.distanceMeters);
  return json({ source: "custom-activity-database", places }, 200, origin);
}

interface GoodiesShopRow {
  shop_id: string;
  name: string;
  location: string;
  description: string;
  is_official: number;
  badge: string;
  sort_order: number;
}

interface GoodiesProductRow {
  product_id: string;
  shop_id: string;
  name: string;
  category: string;
  description: string;
  details: string;
  package_size: string;
  image_asset: string;
  product_url: string;
  price: number;
  original_price: number;
  in_stock: number;
  badge: string | null;
  seller_name: string;
  seller_location: string;
  is_official_seller: number;
  sort_order: number;
}

interface GoodiesProductImageRow {
  product_id: string;
  image_index: number;
  mime_type: string;
  image_data: string;
}

async function getGoodiesProductImages(
  env: Env,
  productIds: string[],
): Promise<Map<string, string[]>> {
  const byProduct = new Map<string, string[]>();
  if (productIds.length === 0) return byProduct;
  const placeholders = productIds.map(() => "?").join(", ");
  const { results } = await env.DB.prepare(
    `SELECT product_id, image_index, mime_type, image_data
     FROM goodies_product_images
     WHERE product_id IN (${placeholders})
     ORDER BY product_id, image_index`,
  ).bind(...productIds).all<GoodiesProductImageRow>();
  for (const row of results) {
    const images = byProduct.get(row.product_id) ?? [];
    images.push(`data:${row.mime_type};base64,${row.image_data}`);
    byProduct.set(row.product_id, images);
  }
  return byProduct;
}

interface GoodiesReviewRow {
  review_id: string;
  product_id: string;
  reviewer_name: string;
  pet_info: string;
  rating: number;
  comment: string;
  tags_json: string;
  created_at: string;
}

async function listGoodiesProducts(env: Env, origin: string | null): Promise<Response> {
  const [shopResult, productResult, reviewResult] = await Promise.all([
    env.DB.prepare(
      `SELECT shop_id, name, location, description, is_official, badge, sort_order
       FROM goodies_shops
       ORDER BY sort_order ASC, name ASC`,
    ).all<GoodiesShopRow>(),
    env.DB.prepare(
      `SELECT p.product_id, COALESCE(p.shop_id, 'daily-tail-haven') AS shop_id,
        p.name, p.category, p.description, p.details, p.package_size, p.image_asset,
        p.product_url, p.price, p.original_price, p.in_stock, p.badge,
        COALESCE(s.name, p.seller_name) AS seller_name,
        COALESCE(s.location, p.seller_location) AS seller_location,
        COALESCE(s.is_official, p.is_official_seller) AS is_official_seller,
        p.sort_order
       FROM goodies_products p
       LEFT JOIN goodies_shops s ON s.shop_id = p.shop_id
       ORDER BY p.sort_order ASC, p.name ASC`,
    ).all<GoodiesProductRow>(),
    env.DB.prepare(
      `SELECT review_id, product_id, reviewer_name, pet_info, rating, comment, tags_json, created_at
       FROM goodies_product_reviews
       ORDER BY created_at DESC`,
    ).all<GoodiesReviewRow>(),
  ]);

  const reviewsByProduct = new Map<string, Array<{
    id: string;
    reviewerName: string;
    petInfo: string;
    rating: number;
    date: string;
    comment: string;
    tags: string[];
  }>>();

  for (const row of reviewResult.results) {
    let tags: string[] = [];
    try {
      const parsed = JSON.parse(row.tags_json);
      if (Array.isArray(parsed)) {
        tags = parsed.map((v) => String(v));
      }
    } catch {
      tags = [];
    }
    const list = reviewsByProduct.get(row.product_id) ?? [];
    list.push({
      id: row.review_id,
      reviewerName: row.reviewer_name,
      petInfo: row.pet_info,
      rating: row.rating,
      date: row.created_at,
      comment: row.comment,
      tags,
    });
    reviewsByProduct.set(row.product_id, list);
  }

  const imagesByProduct = await getGoodiesProductImages(
    env,
    productResult.results.map((row) => row.product_id),
  );
  const products = productResult.results.map((row) => {
    const reviews = reviewsByProduct.get(row.product_id) ?? [];
    const avgRating = reviews.length === 0
      ? 0
      : reviews.reduce((sum, r) => sum + r.rating, 0) / reviews.length;
    return {
      id: row.product_id,
      shopId: row.shop_id,
      name: row.name,
      category: row.category,
      description: row.description,
      details: row.details,
      packageSize: row.package_size,
      imageAsset: row.image_asset,
      images: imagesByProduct.get(row.product_id) ?? [],
      price: row.price,
      originalPrice: row.original_price,
      inStock: row.in_stock === 1,
      badge: row.badge,
      sellerName: row.seller_name,
      sellerLocation: row.seller_location,
      isOfficialSeller: row.is_official_seller === 1,
      rating: avgRating,
      reviewCount: reviews.length,
      reviews,
    };
  });

  const shops = shopResult.results.map((shop) => {
    const shopProducts = products.filter((p) => p.shopId === shop.shop_id);
    return {
      id: shop.shop_id,
      name: shop.name,
      location: shop.location,
      description: shop.description,
      isOfficial: shop.is_official === 1,
      badge: shop.badge,
      productCount: shopProducts.length,
    };
  });

  return json({ source: "goodies-d1-database", shops, products }, 200, origin);
}

async function createGoodiesReview(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return json({ error: "A JSON review body is required." }, 400, origin);
  }
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return json({ error: "Invalid review payload." }, 400, origin);
  }
  const payload = body as Record<string, unknown>;
  const productId = String(payload.productId ?? "").trim();
  const reviewerName = String(payload.reviewerName ?? "").trim().slice(0, 80);
  const petInfo = String(payload.petInfo ?? "").trim().slice(0, 120);
  const comment = String(payload.comment ?? "").trim().slice(0, 1000);
  const rating = Number(payload.rating ?? 0);
  const tags = Array.isArray(payload.tags)
    ? payload.tags.map((v) => String(v).trim()).filter(Boolean).slice(0, 6)
    : [];

  if (!productId || !reviewerName || !comment || !Number.isFinite(rating) || rating < 1 || rating > 5) {
    return json({ error: "Product, name, rating (1-5), and comment are required." }, 400, origin);
  }

  const product = await env.DB.prepare(
    "SELECT product_id FROM goodies_products WHERE product_id = ?",
  ).bind(productId).first<{ product_id: string }>();
  if (!product) {
    return json({ error: "Product not found." }, 404, origin);
  }

  const reviewId = `rev_${Date.now()}_${crypto.randomUUID().slice(0, 8)}`;
  await env.DB.prepare(
    `INSERT INTO goodies_product_reviews (review_id, product_id, firebase_uid, reviewer_name, pet_info, rating, comment, tags_json)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
  ).bind(
    reviewId,
    productId,
    claims.sub!,
    reviewerName,
    petInfo,
    rating,
    comment,
    JSON.stringify(tags),
  ).run();

  return json({
    review: {
      id: reviewId,
      productId,
      reviewerName,
      petInfo,
      rating,
      date: new Date().toISOString(),
      comment,
      tags,
    },
  }, 201, origin);
}

interface GoodiesMessageRow {
  message_id: string;
  shop_id: string;
  sender_role: string;
  message_text: string;
  product_id: string | null;
  created_at: string;
}

async function listGoodiesMessages(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const { results } = await env.DB.prepare(
    `SELECT message_id, shop_id, sender_role, message_text, product_id, created_at
     FROM goodies_shop_messages
     WHERE firebase_uid = ?
     ORDER BY created_at ASC`,
  ).bind(claims.sub!).all<GoodiesMessageRow>();

  return json({
    messages: results.map((row) => ({
      id: row.message_id,
      shopId: row.shop_id,
      senderRole: row.sender_role,
      text: row.message_text,
      productId: row.product_id,
      createdAt: row.created_at,
    })),
  }, 200, origin);
}

async function sendGoodiesMessage(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return json({ error: "A JSON message body is required." }, 400, origin);
  }
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return json({ error: "Invalid message payload." }, 400, origin);
  }
  const payload = body as Record<string, unknown>;
  const shopId = String(payload.shopId ?? "").trim();
  const text = String(payload.text ?? "").trim().slice(0, 1000);
  const productId = payload.productId == null ? null : String(payload.productId).trim() || null;

  if (!shopId || !text) {
    return json({ error: "Shop and message text are required." }, 400, origin);
  }

  const shop = await env.DB.prepare(
    "SELECT shop_id FROM goodies_shops WHERE shop_id = ?",
  ).bind(shopId).first<{ shop_id: string }>();
  if (!shop) {
    return json({ error: "Shop not found." }, 404, origin);
  }

  const messageId = `msg_${Date.now()}_${crypto.randomUUID().slice(0, 8)}`;
  await env.DB.prepare(
    `INSERT INTO goodies_shop_messages (message_id, shop_id, firebase_uid, sender_role, message_text, product_id)
     VALUES (?, ?, ?, 'buyer', ?, ?)`,
  ).bind(messageId, shopId, claims.sub!, text, productId).run();

  return json({
    message: {
      id: messageId,
      shopId,
      senderRole: "buyer",
      text,
      productId,
      createdAt: new Date().toISOString(),
    },
  }, 201, origin);
}

interface PortalAccountRow {
  firebase_uid: string;
  email: string;
  display_name: string;
  role: "admin" | "seller";
  shop_id: string | null;
  status: "active" | "pending" | "suspended";
  last_login_at: string;
  created_at: string;
}

async function recordPortalLogin(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  let body: Record<string, unknown> = {};
  try {
    const parsed = await request.json();
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      body = parsed as Record<string, unknown>;
    }
  } catch {
    body = {};
  }

  const requestedPortal = body.role === "admin" ? "admin" : "seller";
  const email = (claims.email ?? "").trim();
  const displayName = String(body.displayName ?? claims.name ?? "").trim().slice(0, 80);
  const userAgent = (request.headers.get("User-Agent") ?? "").slice(0, 240);
  const now = new Date().toISOString();

  const existing = await env.DB.prepare(
    `SELECT firebase_uid, email, display_name, role, shop_id, status, last_login_at, created_at
     FROM portal_accounts WHERE firebase_uid = ?`,
  ).bind(claims.sub!).first<PortalAccountRow>();

  let accountRole: "admin" | "seller" = requestedPortal;
  let shopId: string | null = null;
  let status: "active" | "pending" | "suspended" = "active";

  if (!existing) {
    await env.DB.prepare(
      `INSERT INTO portal_accounts (firebase_uid, email, display_name, role, status, last_login_at, updated_at)
       VALUES (?, ?, ?, ?, 'active', ?, ?)`,
    ).bind(claims.sub!, email, displayName, requestedPortal, now, now).run();
  } else {
    accountRole = existing.role;
    shopId = existing.shop_id;
    status = existing.status;
    await env.DB.prepare(
      `UPDATE portal_accounts
       SET email = ?,
           display_name = CASE WHEN ? != '' THEN ? ELSE display_name END,
           last_login_at = ?,
           updated_at = ?
       WHERE firebase_uid = ?`,
    ).bind(email, displayName, displayName, now, now, claims.sub!).run();
  }

  const logId = `plog_${Date.now()}_${crypto.randomUUID().slice(0, 8)}`;
  await env.DB.prepare(
    `INSERT INTO portal_login_logs (log_id, firebase_uid, email, role, portal, user_agent, logged_in_at)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
  ).bind(logId, claims.sub!, email, accountRole, requestedPortal, userAgent, now).run();

  return json({
    account: {
      uid: claims.sub!,
      email,
      displayName: displayName || existing?.display_name || "",
      role: accountRole,
      portal: requestedPortal,
      shopId,
      status,
      lastLoginAt: now,
    },
    logId,
  }, 200, origin);
}

async function getPortalAccount(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const account = await env.DB.prepare(
    `SELECT firebase_uid, email, display_name, role, shop_id, status, last_login_at, created_at
     FROM portal_accounts WHERE firebase_uid = ?`,
  ).bind(claims.sub!).first<PortalAccountRow>();

  if (!account) {
    return json({ account: null }, 200, origin);
  }

  return json({
    account: {
      uid: account.firebase_uid,
      email: account.email,
      displayName: account.display_name,
      role: account.role,
      shopId: account.shop_id,
      status: account.status,
      lastLoginAt: account.last_login_at,
      createdAt: account.created_at,
    },
  }, 200, origin);
}

async function getAdminOverview(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const account = await env.DB.prepare(
    `SELECT role FROM portal_accounts WHERE firebase_uid = ?`,
  ).bind(claims.sub!).first<{ role: string }>();

  if (!account || account.role !== "admin") {
    return json({ error: "Admin access is required." }, 403, origin);
  }

  const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();

  const [
    usersTotalRow,
    usersMauRow,
    shopsResult,
    productsResult,
    reviewsResult,
    portalStatsRow,
    recentLoginsResult,
    orderSummaryRow,
    revenueTrendResult,
    pendingAppsRow,
  ] = await Promise.all([
    env.DB.prepare(`SELECT COUNT(*) AS count FROM user_profiles`).first<{ count: number }>(),
    env.DB.prepare(
      `SELECT COUNT(*) AS count FROM user_profiles WHERE updated_at >= ?`,
    ).bind(thirtyDaysAgo).first<{ count: number }>(),
    env.DB.prepare(
      `SELECT shop_id, name, location, is_official, badge FROM goodies_shops ORDER BY sort_order ASC, name ASC`,
    ).all<{ shop_id: string; name: string; location: string; is_official: number; badge: string }>(),
    env.DB.prepare(
      `SELECT product_id, shop_id, category, price, in_stock FROM goodies_products`,
    ).all<{ product_id: string; shop_id: string; category: string; price: number; in_stock: number }>(),
    env.DB.prepare(
      `SELECT product_id, rating FROM goodies_product_reviews`,
    ).all<{ product_id: string; rating: number }>(),
    env.DB.prepare(
      `SELECT
         SUM(CASE WHEN role = 'seller' THEN 1 ELSE 0 END) AS seller_accounts,
         SUM(CASE WHEN role = 'admin' THEN 1 ELSE 0 END) AS admin_accounts,
         SUM(CASE WHEN role = 'seller' AND status = 'pending' THEN 1 ELSE 0 END) AS pending_sellers
       FROM portal_accounts`,
    ).first<{ seller_accounts: number | null; admin_accounts: number | null; pending_sellers: number | null }>(),
    env.DB.prepare(
      `SELECT log_id, email, role, portal, logged_in_at
       FROM portal_login_logs
       ORDER BY logged_in_at DESC
       LIMIT 8`,
    ).all<{ log_id: string; email: string; role: string; portal: string; logged_in_at: string }>(),
    env.DB.prepare(
      `SELECT COUNT(*) AS order_count,
              COALESCE(SUM(CASE WHEN status = 'successful_delivery' THEN total_amount ELSE 0 END), 0) AS total_sales
       FROM goodies_orders`,
    ).first<{ order_count: number; total_sales: number }>(),
    env.DB.prepare(
      `SELECT date(created_at) AS day, COALESCE(SUM(total_amount), 0) AS revenue
       FROM goodies_orders
       WHERE status = 'successful_delivery' AND date(created_at) >= date('now', '-13 days')
       GROUP BY date(created_at)
       ORDER BY day ASC`,
    ).all<{ day: string; revenue: number }>(),
    env.DB.prepare(
      `SELECT COUNT(*) AS count FROM seller_applications WHERE status = 'pending'`,
    ).first<{ count: number }>(),
  ]);

  const reviewsByProduct = new Map<string, { count: number; sum: number }>();
  for (const r of reviewsResult.results) {
    const cur = reviewsByProduct.get(r.product_id) ?? { count: 0, sum: 0 };
    cur.count += 1;
    cur.sum += r.rating;
    reviewsByProduct.set(r.product_id, cur);
  }

  const categoryMap = new Map<string, number>();
  for (const p of productsResult.results) {
    categoryMap.set(p.category, (categoryMap.get(p.category) ?? 0) + 1);
  }

  const shops = shopsResult.results.map((shop) => {
    const shopProducts = productsResult.results.filter((p) => p.shop_id === shop.shop_id);
    const inStockCount = shopProducts.filter((p) => p.in_stock === 1).length;
    let reviewCount = 0;
    let ratingSum = 0;
    for (const p of shopProducts) {
      const rev = reviewsByProduct.get(p.product_id);
      if (rev) {
        reviewCount += rev.count;
        ratingSum += rev.sum;
      }
    }
    return {
      id: shop.shop_id,
      name: shop.name,
      location: shop.location,
      badge: shop.badge,
      isOfficial: shop.is_official === 1,
      productCount: shopProducts.length,
      inStockCount,
      reviewCount,
      avgRating: reviewCount > 0 ? Number((ratingSum / reviewCount).toFixed(1)) : 0,
    };
  });

  const totalProducts = productsResult.results.length;
  const inStockProducts = productsResult.results.filter((p) => p.in_stock === 1).length;

  return json({
    metrics: {
      totalUsers: usersTotalRow?.count ?? 0,
      monthlyActiveUsers: usersMauRow?.count ?? 0,
      totalShops: shops.length,
      totalProducts,
      inStockProducts,
      totalReviews: reviewsResult.results.length,
      sellerAccounts: portalStatsRow?.seller_accounts ?? 0,
      adminAccounts: portalStatsRow?.admin_accounts ?? 0,
      pendingSellers: portalStatsRow?.pending_sellers ?? 0,
      totalOrders: orderSummaryRow?.order_count ?? 0,
      totalSales: Number((orderSummaryRow?.total_sales ?? 0).toFixed(2)),
      pendingApplications: pendingAppsRow?.count ?? 0,
    },
    categories: Array.from(categoryMap.entries()).map(([name, count]) => ({ name, count })),
    revenueTrend: revenueTrendResult.results.map((row) => ({
      day: row.day,
      revenue: Number(row.revenue.toFixed(2)),
    })),
    shops,
    recentLogins: recentLoginsResult.results.map((row) => ({
      id: row.log_id,
      email: row.email,
      role: row.role,
      portal: row.portal,
      loggedInAt: row.logged_in_at,
    })),
  }, 200, origin);
}

async function getSellerOverview(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const account = await env.DB.prepare(
    `SELECT role, shop_id, display_name, email, status FROM portal_accounts WHERE firebase_uid = ?`,
  ).bind(claims.sub!).first<{
    role: string;
    shop_id: string | null;
    display_name: string;
    email: string;
    status: string;
  }>();

  if (!account || (account.role !== "seller" && account.role !== "admin")) {
    return json({ error: "Seller access is required." }, 403, origin);
  }

  const targetShopId = account.shop_id || "daily-tail-haven";
  const [shopRow, productsResult, reviewsResult, messagesRow, salesRow] = await Promise.all([
    env.DB.prepare(
      `SELECT shop_id, name, location, description, badge FROM goodies_shops WHERE shop_id = ?`,
    ).bind(targetShopId).first<{
      shop_id: string;
      name: string;
      location: string;
      description: string;
      badge: string;
    }>(),
    env.DB.prepare(
      `SELECT product_id, name, category, price, original_price, in_stock, stock_qty, badge
       FROM goodies_products
       WHERE shop_id = ?
       ORDER BY sort_order ASC, name ASC`,
    ).bind(targetShopId).all<{
      product_id: string;
      name: string;
      category: string;
      price: number;
      original_price: number;
      in_stock: number;
      stock_qty: number;
      badge: string | null;
    }>(),
    env.DB.prepare(
      `SELECT r.product_id, r.rating
       FROM goodies_product_reviews r
       INNER JOIN goodies_products p ON p.product_id = r.product_id
       WHERE p.shop_id = ?`,
    ).bind(targetShopId).all<{ product_id: string; rating: number }>(),
    env.DB.prepare(
      `SELECT COUNT(*) AS count FROM goodies_shop_messages WHERE shop_id = ?`,
    ).bind(targetShopId).first<{ count: number }>(),
    env.DB.prepare(
      `SELECT COUNT(*) AS order_count,
              COALESCE(SUM(CASE WHEN status = 'successful_delivery' THEN total_amount ELSE 0 END), 0) AS total_sales
       FROM goodies_orders WHERE shop_id = ?`,
    ).bind(targetShopId).first<{ order_count: number; total_sales: number }>(),
  ]);

  const reviewStats = new Map<string, { count: number; sum: number }>();
  let totalRatingSum = 0;
  for (const r of reviewsResult.results) {
    totalRatingSum += r.rating;
    const cur = reviewStats.get(r.product_id) ?? { count: 0, sum: 0 };
    cur.count += 1;
    cur.sum += r.rating;
    reviewStats.set(r.product_id, cur);
  }

  const categoryMap = new Map<string, number>();
  const products = productsResult.results.map((p) => {
    categoryMap.set(p.category, (categoryMap.get(p.category) ?? 0) + 1);
    const rev = reviewStats.get(p.product_id);
    return {
      id: p.product_id,
      name: p.name,
      category: p.category,
      price: p.price,
      originalPrice: p.original_price,
      inStock: p.in_stock === 1,
      stockQty: p.stock_qty ?? (p.in_stock === 1 ? 25 : 0),
      badge: p.badge,
      reviewCount: rev?.count ?? 0,
      avgRating: rev && rev.count > 0 ? Number((rev.sum / rev.count).toFixed(1)) : 0,
    };
  });

  const inStockCount = products.filter((p) => p.inStock).length;
  const totalReviews = reviewsResult.results.length;

  return json({
    shop: shopRow
      ? {
          id: shopRow.shop_id,
          name: shopRow.name,
          location: shopRow.location,
          description: shopRow.description,
          badge: shopRow.badge,
        }
      : {
          id: targetShopId,
          name: account.display_name || "Your Goodies Shop",
          location: "Metro Manila, PH",
          description: "",
          badge: "SELLER",
        },
    metrics: {
      totalProducts: products.length,
      inStockProducts: inStockCount,
      outOfStockProducts: products.length - inStockCount,
      totalReviews,
      avgRating: totalReviews > 0 ? Number((totalRatingSum / totalReviews).toFixed(1)) : 0,
      totalMessages: messagesRow?.count ?? 0,
      totalOrders: salesRow?.order_count ?? 0,
      totalSales: Number((salesRow?.total_sales ?? 0).toFixed(2)),
    },
    categories: Array.from(categoryMap.entries()).map(([name, count]) => ({ name, count })),
    products,
  }, 200, origin);
}

async function resolveSellerContext(
  env: Env,
  uid: string,
): Promise<{ shopId: string; shopName: string; shopLocation: string } | null> {
  const account = await env.DB.prepare(
    `SELECT role, shop_id, status FROM portal_accounts WHERE firebase_uid = ?`,
  ).bind(uid).first<{ role: string; shop_id: string | null; status: string }>();
  if (!account || (account.role !== "seller" && account.role !== "admin") || account.status === "suspended") {
    return null;
  }
  const shopId = account.shop_id || "daily-tail-haven";
  const shop = await env.DB.prepare(
    `SELECT name, location FROM goodies_shops WHERE shop_id = ?`,
  ).bind(shopId).first<{ name: string; location: string }>();
  return {
    shopId,
    shopName: shop?.name ?? "Daily Tail Pet Haven",
    shopLocation: shop?.location ?? "Metro Manila, PH",
  };
}

async function listSellerProducts(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const { results } = await env.DB.prepare(
    `SELECT product_id, name, category, description, details, package_size,
            image_asset, price, original_price, in_stock, stock_qty, badge, sort_order
     FROM goodies_products
     WHERE shop_id = ?
     ORDER BY sort_order ASC, name ASC`,
  ).bind(ctx.shopId).all<{
    product_id: string;
    name: string;
    category: string;
    description: string;
    details: string;
    package_size: string;
    image_asset: string;
    price: number;
    original_price: number;
    in_stock: number;
    stock_qty: number;
    badge: string | null;
    sort_order: number;
  }>();

  const imagesByProduct = await getGoodiesProductImages(
    env,
    results.map((product) => product.product_id),
  );
  return json({
    shopId: ctx.shopId,
    shopName: ctx.shopName,
    products: results.map((p) => ({
      id: p.product_id,
      name: p.name,
      category: p.category,
      description: p.description,
      details: p.details,
      packageSize: p.package_size,
      imageAsset: p.image_asset,
      images: imagesByProduct.get(p.product_id) ?? [],
      price: p.price,
      originalPrice: p.original_price,
      inStock: p.in_stock === 1,
      stockQty: p.stock_qty ?? (p.in_stock === 1 ? 25 : 0),
      badge: p.badge ?? "",
    })),
  }, 200, origin);
}

async function saveSellerProduct(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const body = await request.json() as Record<string, unknown>;
  const existingId = String(body.id ?? "").trim();
  const productId = existingId || `p_${Date.now()}_${crypto.randomUUID().slice(0, 6)}`;
  const name = String(body.name ?? "").trim().slice(0, 120);
  const category = String(body.category ?? "Dog Food").trim().slice(0, 60);
  const description = String(body.description ?? "").trim().slice(0, 240);
  const details = String(body.details ?? description).trim().slice(0, 1200);
  const packageSize = String(body.packageSize ?? "Standard").trim().slice(0, 60);
  const imageAsset = String(body.imageAsset ?? "assets/images/pet_shop/orijen.png").trim();
  const price = Math.max(0, Number(body.price ?? 0));
  const originalPrice = Math.max(price, Number(body.originalPrice ?? price));
  const stockQty = Math.max(0, Math.round(Number(body.stockQty ?? 25)));
  const inStock = body.inStock === false || stockQty === 0 ? 0 : 1;
  const badge = String(body.badge ?? "").trim().slice(0, 40) || null;
  let submittedImages: Array<{ mimeType: string; data: string }> | null = null;
  if (Object.prototype.hasOwnProperty.call(body, "images")) {
    if (!Array.isArray(body.images) || body.images.length > 5) {
      return json({ error: "A product can have up to 5 photos." }, 400, origin);
    }
    submittedImages = [];
    for (const value of body.images) {
      if (typeof value !== "string") {
        return json({ error: "Each product photo must be a valid image." }, 400, origin);
      }
      const match = /^data:(image\/(?:jpeg|png|webp|gif));base64,([A-Za-z0-9+/]*={0,2})$/.exec(value);
      if (!match || match[2].length === 0) {
        return json({ error: "Product photos must be JPG, PNG, WEBP, or GIF." }, 400, origin);
      }
      const base64 = match[2];
      const byteLength = Math.floor((base64.length * 3) / 4) -
        (base64.endsWith("==") ? 2 : base64.endsWith("=") ? 1 : 0);
      if (byteLength > 200 * 1024) {
        return json({ error: "Each product photo must be 200 KB or smaller." }, 400, origin);
      }
      submittedImages.push({ mimeType: match[1], data: base64 });
    }
  }

  if (!name || price <= 0) {
    return json({ error: "Product name and price (> 0) are required." }, 400, origin);
  }

  if (existingId) {
    const owned = await env.DB.prepare(
      `SELECT product_id FROM goodies_products WHERE product_id = ? AND shop_id = ?`,
    ).bind(existingId, ctx.shopId).first<{ product_id: string }>();
    if (!owned) {
      return json({ error: "Product not found in your shop." }, 404, origin);
    }
    await env.DB.prepare(
      `UPDATE goodies_products
       SET name = ?, category = ?, description = ?, details = ?, package_size = ?,
           image_asset = ?, price = ?, original_price = ?, in_stock = ?, stock_qty = ?,
           badge = ?, updated_at = CURRENT_TIMESTAMP
       WHERE product_id = ? AND shop_id = ?`,
    ).bind(
      name, category, description, details, packageSize,
      imageAsset, price, originalPrice, inStock, stockQty,
      badge, existingId, ctx.shopId,
    ).run();
  } else {
    await env.DB.prepare(
      `INSERT INTO goodies_products (
         product_id, shop_id, name, category, description, details, package_size,
         image_asset, product_url, price, original_price, in_stock, stock_qty,
         badge, seller_name, seller_location, is_official_seller, sort_order
       ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, '', ?, ?, ?, ?, ?, ?, ?, 1, 50)`,
    ).bind(
      productId, ctx.shopId, name, category, description, details, packageSize,
      imageAsset, price, originalPrice, inStock, stockQty,
      badge, ctx.shopName, ctx.shopLocation,
    ).run();
  }

  if (submittedImages !== null) {
    const statements = [
      env.DB.prepare(
        "DELETE FROM goodies_product_images WHERE product_id = ?",
      ).bind(productId),
      ...submittedImages.map((image, index) => env.DB.prepare(
        `INSERT INTO goodies_product_images
         (product_id, image_index, mime_type, image_data)
         VALUES (?, ?, ?, ?)`,
      ).bind(productId, index, image.mimeType, image.data)),
    ];
    await env.DB.batch(statements);
  }

  return json({ id: productId, saved: true }, existingId ? 200 : 201, origin);
}

async function deleteSellerProduct(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const body = await request.json() as Record<string, unknown>;
  const productId = String(body.id ?? "").trim();
  if (!productId) return json({ error: "Product id is required." }, 400, origin);

  await env.DB.prepare(
    `DELETE FROM goodies_products WHERE product_id = ? AND shop_id = ?`,
  ).bind(productId, ctx.shopId).run();

  return json({ id: productId, deleted: true }, 200, origin);
}

async function updateSellerStock(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const body = await request.json() as Record<string, unknown>;
  const productId = String(body.id ?? "").trim();
  const stockQty = Math.max(0, Math.round(Number(body.stockQty ?? 0)));
  const inStock = body.inStock === false || stockQty === 0 ? 0 : 1;
  if (!productId) return json({ error: "Product id is required." }, 400, origin);

  await env.DB.prepare(
    `UPDATE goodies_products
     SET stock_qty = ?, in_stock = ?, updated_at = CURRENT_TIMESTAMP
     WHERE product_id = ? AND shop_id = ?`,
  ).bind(stockQty, inStock, productId, ctx.shopId).run();

  return json({ id: productId, stockQty, inStock: inStock === 1 }, 200, origin);
}

async function getSellerSales(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const [ordersResult, itemsResult] = await Promise.all([
    env.DB.prepare(
      `SELECT order_id, buyer_email, buyer_name, status, payment_status, total_amount,
              payment_method, delivery_address, tracking_number, created_at
       FROM goodies_orders
       WHERE shop_id = ?
       ORDER BY created_at DESC`,
    ).bind(ctx.shopId).all<{
      order_id: string;
      buyer_email: string;
      buyer_name: string;
      status: string;
      payment_status: string;
      total_amount: number;
      payment_method: string;
      delivery_address: string;
      tracking_number: string;
      created_at: string;
    }>(),
    env.DB.prepare(
      `SELECT order_id, SUM(quantity) AS item_count
       FROM goodies_order_items WHERE shop_id = ? GROUP BY order_id`,
    ).bind(ctx.shopId).all<{ order_id: string; item_count: number }>(),
  ]);

  const itemCounts = new Map(itemsResult.results.map((r) => [r.order_id, r.item_count]));
  const orders = ordersResult.results.map((o) => ({
    id: o.order_id,
    buyerEmail: o.buyer_email,
    buyerName: o.buyer_name,
    status: o.status,
    paymentStatus: o.payment_status,
    totalAmount: o.total_amount,
    paymentMethod: o.payment_method,
    deliveryAddress: o.delivery_address,
    trackingNumber: o.tracking_number,
    itemCount: itemCounts.get(o.order_id) ?? 1,
    createdAt: o.created_at,
  }));

  const revenueOrders = orders.filter((o) => o.status === "successful_delivery");
  const totalRevenue = revenueOrders.reduce((s, o) => s + o.totalAmount, 0);
  return json({
    summary: {
      totalRevenue: Number(totalRevenue.toFixed(2)),
      totalOrders: orders.length,
      processingCount: orders.filter((o) => o.status === "processing").length,
      deliveringCount: orders.filter((o) => ["ready_for_delivery", "out_for_delivery"].includes(o.status)).length,
      deliveredCount: orders.filter((o) => o.status === "successful_delivery").length,
    },
    orders,
  }, 200, origin);
}

async function updateSellerOrderStatus(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const body = await request.json() as Record<string, unknown>;
  const orderId = String(body.orderId ?? "").trim();
  const status = String(body.status ?? "").trim();
  const nextByCurrent: Record<string, string> = {
    processing: "confirmed",
    confirmed: "packed",
    packed: "shipped",
  };
  if (!orderId || !Object.values(nextByCurrent).includes(status)) {
    return json({ error: "Valid orderId and status are required." }, 400, origin);
  }

  const changed = await env.DB.prepare(
    `UPDATE goodies_orders SET status = ?, updated_at = CURRENT_TIMESTAMP
     WHERE order_id = ? AND shop_id = ? AND status = ?
       AND (payment_method = 'Cash on Delivery' OR payment_status = 'paid')`,
  ).bind(status, orderId, ctx.shopId, Object.keys(nextByCurrent).find((s) => nextByCurrent[s] === status) ?? "").run();
  if (!changed.meta.changes) return json({ error: "Order must be paid before the seller can confirm it, or it may already have advanced." }, 409, origin);
  return json({ orderId, status }, 200, origin);
}

async function listSellerMessages(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const [messagesResult, profilesResult] = await Promise.all([
    env.DB.prepare(
      `SELECT message_id, firebase_uid, sender_role, message_text, product_id, created_at
       FROM goodies_shop_messages
       WHERE shop_id = ?
       ORDER BY created_at ASC`,
    ).bind(ctx.shopId).all<{
      message_id: string;
      firebase_uid: string;
      sender_role: string;
      message_text: string;
      product_id: string | null;
      created_at: string;
    }>(),
    env.DB.prepare(
      `SELECT firebase_uid, display_name, email FROM user_profiles`,
    ).all<{ firebase_uid: string; display_name: string; email: string }>(),
  ]);

  const profileMap = new Map(profilesResult.results.map((p) => [p.firebase_uid, p]));
  const threadMap = new Map<string, {
    buyerUid: string;
    buyerName: string;
    buyerEmail: string;
    messages: Array<{
      id: string;
      senderRole: string;
      text: string;
      productId: string | null;
      createdAt: string;
    }>;
  }>();

  for (const m of messagesResult.results) {
    let thread = threadMap.get(m.firebase_uid);
    if (!thread) {
      const prof = profileMap.get(m.firebase_uid);
      thread = {
        buyerUid: m.firebase_uid,
        buyerName: prof?.display_name || "Pet Parent",
        buyerEmail: prof?.email || "",
        messages: [],
      };
      threadMap.set(m.firebase_uid, thread);
    }
    thread.messages.push({
      id: m.message_id,
      senderRole: m.sender_role,
      text: m.message_text,
      productId: m.product_id,
      createdAt: m.created_at,
    });
  }

  const threads = Array.from(threadMap.values()).sort((a, b) => {
    const newestA = a.messages[a.messages.length - 1]?.createdAt ?? "";
    const newestB = b.messages[b.messages.length - 1]?.createdAt ?? "";
    return newestB.localeCompare(newestA);
  });
  return json({ threads }, 200, origin);
}

async function replySellerMessage(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  const ctx = await resolveSellerContext(env, claims.sub!);
  if (!ctx) return json({ error: "Active seller access is required." }, 403, origin);

  const body = await request.json() as Record<string, unknown>;
  const buyerUid = String(body.buyerUid ?? "").trim();
  const text = String(body.text ?? "").trim().slice(0, 1000);
  if (!buyerUid || !text) {
    return json({ error: "buyerUid and message text are required." }, 400, origin);
  }

  const messageId = `msg_${Date.now()}_${crypto.randomUUID().slice(0, 8)}`;
  const now = new Date().toISOString();
  await env.DB.prepare(
    `INSERT INTO goodies_shop_messages (message_id, shop_id, firebase_uid, sender_role, message_text, created_at)
     VALUES (?, ?, ?, 'shop', ?, ?)`,
  ).bind(messageId, ctx.shopId, buyerUid, text, now).run();

  return json({
    message: {
      id: messageId,
      senderRole: "shop",
      text,
      createdAt: now,
    },
  }, 201, origin);
}

async function isAdminUser(env: Env, uid: string): Promise<boolean> {
  const row = await env.DB.prepare(
    `SELECT role FROM portal_accounts WHERE firebase_uid = ?`,
  ).bind(uid).first<{ role: string }>();
  return row?.role === "admin";
}

async function createGoodiesOrder(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return json({ error: "A JSON order body is required." }, 400, origin);
  }
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return json({ error: "Invalid order payload." }, 400, origin);
  }
  const payload = body as Record<string, unknown>;
  const orderId = String(payload.orderId ?? `DT-${Date.now()}`).trim();
  const sellerName = String(payload.sellerName ?? "Daily Tail Pet Haven").trim();
  const shopId = String(payload.shopId ?? "daily-tail-haven").trim() || "daily-tail-haven";
  const subtotal = Number(payload.subtotal ?? 0);
  const shippingFee = Number(payload.shippingFee ?? 0);
  const discount = Number(payload.discount ?? 0);
  const totalAmount = Number(payload.totalAmount ?? 0);
  const paymentMethod = String(payload.paymentMethod ?? "").trim();
  const deliveryAddress = String(payload.deliveryAddress ?? "").trim();
  const deliveryLatitude = Number(payload.deliveryLatitude);
  const deliveryLongitude = Number(payload.deliveryLongitude);
  const buyerName = String(payload.buyerName ?? claims.name ?? "").trim();
  const buyerPhone = String(payload.buyerPhone ?? "").trim().slice(0, 40);
  const deliveryInstructions = String(payload.deliveryInstructions ?? "").trim().slice(0, 1000);
  const trackingNumber = String(payload.trackingNumber ?? "").trim();
  const items = Array.isArray(payload.items) ? payload.items : [];
  if (typeof payload.deliveryLatitude !== "number" || typeof payload.deliveryLongitude !== "number" ||
      !Number.isFinite(deliveryLatitude) || !Number.isFinite(deliveryLongitude) ||
      deliveryLatitude < -90 || deliveryLatitude > 90 || deliveryLongitude < -180 || deliveryLongitude > 180) {
    return json({ error: "Pin a valid delivery location before placing the order." }, 400, origin);
  }

  await env.DB.prepare(
    `INSERT INTO goodies_orders (
       order_id, firebase_uid, buyer_email, buyer_name, buyer_phone, shop_id, seller_name,
       status, subtotal, shipping_fee, discount, total_amount, payment_method,
       delivery_address, delivery_instructions, tracking_number, delivery_latitude, delivery_longitude
     ) VALUES (?, ?, ?, ?, ?, ?, ?, 'processing', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(order_id) DO NOTHING`,
  ).bind(
    orderId,
    claims.sub!,
    (claims.email ?? "").trim(),
    buyerName,
    buyerPhone,
    shopId,
    sellerName,
    subtotal,
    shippingFee,
    discount,
    totalAmount,
    paymentMethod,
    deliveryAddress,
    deliveryInstructions,
    trackingNumber,
    deliveryLatitude,
    deliveryLongitude,
  ).run();

  for (let i = 0; i < items.length; i++) {
    const item = items[i] as Record<string, unknown>;
    const itemId = `${orderId}_item_${i + 1}`;
    await env.DB.prepare(
      `INSERT INTO goodies_order_items (
         item_id, order_id, product_id, shop_id, product_name, package_size, price, quantity
       ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
       ON CONFLICT(item_id) DO NOTHING`,
    ).bind(
      itemId,
      orderId,
      String(item.productId ?? ""),
      String(item.shopId ?? shopId),
      String(item.name ?? ""),
      String(item.packageSize ?? ""),
      Number(item.price ?? 0),
      Math.max(1, Number(item.quantity ?? 1)),
    ).run();
  }

  return json({ orderId, status: "processing" }, 201, origin);
}

async function submitSellerApplication(
  request: Request,
  env: Env,
  claims: FirebaseClaims | null,
  origin: string | null,
): Promise<Response> {
  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return json({ error: "A JSON application body is required." }, 400, origin);
  }
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return json({ error: "Invalid application payload." }, 400, origin);
  }
  const payload = body as Record<string, unknown>;
  const shopName = String(payload.shopName ?? "").trim().slice(0, 120);
  const ownerName = String(payload.ownerName ?? "").trim().slice(0, 120);
  const phone = String(payload.phone ?? "").trim().slice(0, 40);
  const email = String(payload.email ?? claims?.email ?? "").trim().slice(0, 120);
  const address = String(payload.address ?? "").trim().slice(0, 200);
  const category = String(payload.category ?? "").trim().slice(0, 80);
  const businessType = String(payload.businessType ?? "").trim().slice(0, 80);
  const payoutMethod = String(payload.payoutMethod ?? "").trim().slice(0, 60);

  if (!shopName || !ownerName) {
    return json({ error: "Shop name and owner name are required." }, 400, origin);
  }

  const applicationId = String(payload.applicationId ?? `app_${Date.now()}_${crypto.randomUUID().slice(0, 6)}`).trim();
  await env.DB.prepare(
    `INSERT INTO seller_applications (
       application_id, firebase_uid, shop_name, owner_name, phone, email, address,
       category, business_type, payout_method, status
     ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending')`,
  ).bind(
    applicationId,
    claims?.sub ?? "",
    shopName,
    ownerName,
    phone,
    email,
    address,
    category,
    businessType,
    payoutMethod,
  ).run();

  return json({ applicationId, status: "pending" }, 201, origin);
}

async function getAdminUsers(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) {
    return json({ error: "Admin access is required." }, 403, origin);
  }
  const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
  const [usersResult, petsCountResult, portalAccountsResult] = await Promise.all([
    env.DB.prepare(
      `SELECT firebase_uid, display_name, email, created_at, updated_at
       FROM user_profiles
       ORDER BY updated_at DESC
       LIMIT 200`,
    ).all<{ firebase_uid: string; display_name: string; email: string; created_at: string; updated_at: string }>(),
    env.DB.prepare(
      `SELECT firebase_uid, COUNT(*) AS pet_count FROM user_pets GROUP BY firebase_uid`,
    ).all<{ firebase_uid: string; pet_count: number }>(),
    env.DB.prepare(
      `SELECT firebase_uid, role, status FROM portal_accounts`,
    ).all<{ firebase_uid: string; role: string; status: string }>(),
  ]);

  const petsMap = new Map(petsCountResult.results.map((r) => [r.firebase_uid, r.pet_count]));
  const portalMap = new Map(portalAccountsResult.results.map((r) => [r.firebase_uid, r]));

  const users = usersResult.results.map((u) => {
    const p = portalMap.get(u.firebase_uid);
    const isMau = u.updated_at >= thirtyDaysAgo;
    return {
      uid: u.firebase_uid,
      displayName: u.display_name || "Pet Parent",
      email: u.email,
      petCount: petsMap.get(u.firebase_uid) ?? 0,
      portalRole: p?.role ?? "buyer",
      isMau,
      createdAt: u.created_at,
      updatedAt: u.updated_at,
    };
  });

  return json({
    summary: {
      totalUsers: users.length,
      monthlyActiveUsers: users.filter((u) => u.isMau).length,
      withPets: users.filter((u) => u.petCount > 0).length,
    },
    users,
  }, 200, origin);
}

async function getAdminDeliveryDrivers(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) return json({ error: "Admin access is required." }, 403, origin);
  const result = await env.DB.prepare(
    `SELECT d.firebase_uid AS uid,
            COALESCE(NULLIF(d.display_name, ''), NULLIF(p.display_name, ''), 'Delivery driver') AS displayName,
            d.email AS email,
            COALESCE(NULLIF(d.photo_data, ''), NULLIF(d.photo_url, ''), NULLIF(p.photo_url, ''), NULLIF(p.photo_data, ''), '') AS photoUrl,
            d.status AS status
     FROM delivery_drivers d
     LEFT JOIN user_profiles p ON p.firebase_uid = d.firebase_uid
     WHERE d.status = 'active'
     ORDER BY displayName COLLATE NOCASE, d.email COLLATE NOCASE`,
  ).all<{ uid: string; displayName: string; email: string; photoUrl: string; status: string }>();
  return json({ drivers: result.results }, 200, origin);
}

async function registerAdminDeliveryDriver(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) return json({ error: "Admin access is required." }, 403, origin);
  const body = await request.json() as Record<string, unknown>;
  const uid = String(body.uid ?? "").trim().slice(0, 128);
  const email = String(body.email ?? "").trim().toLowerCase().slice(0, 254);
  const displayName = String(body.displayName ?? "").trim().slice(0, 100);
  const photoUrl = String(body.photoUrl ?? "").trim().slice(0, 2000);
  const photoData = String(body.photoData ?? "").trim();
  if (!uid || !email.includes("@") || !displayName) {
    return json({ error: "Firebase UID, driver name, and a valid email are required." }, 400, origin);
  }
  if (photoUrl && !photoUrl.startsWith("https://")) {
    return json({ error: "Driver photo URL must use HTTPS." }, 400, origin);
  }
  if (photoData && (photoData.length > 700_000 || !/^data:image\/(?:jpeg|png|webp);base64,[A-Za-z0-9+/=]+$/.test(photoData))) {
    return json({ error: "Upload a JPEG, PNG, or WebP driver photo smaller than 500 KB." }, 400, origin);
  }
  if (photoData && photoUrl) return json({ error: "Choose either a photo URL or an uploaded photo, not both." }, 400, origin);
  await env.DB.prepare(
    `INSERT INTO delivery_drivers(firebase_uid,email,display_name,photo_url,photo_data,status,updated_at)
     VALUES(?,?,?,?,?, 'active', CURRENT_TIMESTAMP)
     ON CONFLICT(firebase_uid) DO UPDATE SET email=excluded.email,display_name=excluded.display_name,
       photo_url=excluded.photo_url,photo_data=excluded.photo_data,status='active',updated_at=CURRENT_TIMESTAMP`,
  ).bind(uid, email, displayName, photoUrl, photoData).run();
  return json({ uid, email, displayName, status: "active" }, 201, origin);
}

async function requireActiveDeliveryDriver(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response | null> {
  const driver = await env.DB.prepare(
    `SELECT firebase_uid FROM delivery_drivers WHERE firebase_uid = ? AND status = 'active'`,
  ).bind(claims.sub!).first<{ firebase_uid: string }>();
  return driver ? null : json({ error: "This Firebase account is not registered as an active delivery driver." }, 403, origin);
}

async function getAdminSellers(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) {
    return json({ error: "Admin access is required." }, 403, origin);
  }
  const [shopsResult, productsResult, reviewsResult, ordersResult, sellerAccountsResult] = await Promise.all([
    env.DB.prepare(
      `SELECT shop_id, name, location, description, is_official, badge FROM goodies_shops ORDER BY sort_order ASC, name ASC`,
    ).all<{ shop_id: string; name: string; location: string; description: string; is_official: number; badge: string }>(),
    env.DB.prepare(
      `SELECT product_id, shop_id, in_stock FROM goodies_products`,
    ).all<{ product_id: string; shop_id: string; in_stock: number }>(),
    env.DB.prepare(
      `SELECT product_id, rating FROM goodies_product_reviews`,
    ).all<{ product_id: string; rating: number }>(),
    env.DB.prepare(
      `SELECT shop_id, COUNT(*) AS order_count,
              COALESCE(SUM(CASE WHEN status = 'successful_delivery' THEN total_amount ELSE 0 END), 0) AS total_sales
       FROM goodies_orders GROUP BY shop_id`,
    ).all<{ shop_id: string; order_count: number; total_sales: number }>(),
    env.DB.prepare(
      `SELECT firebase_uid, email, display_name, shop_id, status, last_login_at
       FROM portal_accounts WHERE role = 'seller' ORDER BY last_login_at DESC`,
    ).all<{ firebase_uid: string; email: string; display_name: string; shop_id: string | null; status: string; last_login_at: string }>(),
  ]);

  const revByProduct = new Map<string, { count: number; sum: number }>();
  for (const r of reviewsResult.results) {
    const cur = revByProduct.get(r.product_id) ?? { count: 0, sum: 0 };
    cur.count += 1;
    cur.sum += r.rating;
    revByProduct.set(r.product_id, cur);
  }
  const orderByShop = new Map(ordersResult.results.map((o) => [o.shop_id, o]));

  const shops = shopsResult.results.map((s) => {
    const prods = productsResult.results.filter((p) => p.shop_id === s.shop_id);
    let reviewCount = 0;
    let ratingSum = 0;
    for (const p of prods) {
      const r = revByProduct.get(p.product_id);
      if (r) {
        reviewCount += r.count;
        ratingSum += r.sum;
      }
    }
    const ord = orderByShop.get(s.shop_id);
    return {
      id: s.shop_id,
      name: s.name,
      location: s.location,
      badge: s.badge,
      productCount: prods.length,
      inStockCount: prods.filter((p) => p.in_stock === 1).length,
      reviewCount,
      avgRating: reviewCount > 0 ? Number((ratingSum / reviewCount).toFixed(1)) : 0,
      orderCount: ord?.order_count ?? 0,
      totalSales: Number((ord?.total_sales ?? 0).toFixed(2)),
    };
  });

  const sellerAccounts = sellerAccountsResult.results.map((a) => ({
    uid: a.firebase_uid,
    email: a.email,
    displayName: a.display_name,
    shopId: a.shop_id,
    status: a.status,
    lastLoginAt: a.last_login_at,
  }));

  return json({ shops, sellerAccounts }, 200, origin);
}

async function updateSellerAccountStatus(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) {
    return json({ error: "Admin access is required." }, 403, origin);
  }
  const body = await request.json() as Record<string, unknown>;
  const uid = String(body.uid ?? "").trim();
  const status = body.status === "suspended" ? "suspended" : "active";
  const shopId = body.shopId === undefined ? undefined : (String(body.shopId ?? "").trim() || null);
  if (!uid) return json({ error: "Seller uid is required." }, 400, origin);

  if (shopId !== undefined) {
    await env.DB.prepare(
      `UPDATE portal_accounts SET status = ?, shop_id = ?, updated_at = ? WHERE firebase_uid = ? AND role = 'seller'`,
    ).bind(status, shopId, new Date().toISOString(), uid).run();
  } else {
    await env.DB.prepare(
      `UPDATE portal_accounts SET status = ?, updated_at = ? WHERE firebase_uid = ? AND role = 'seller'`,
    ).bind(status, new Date().toISOString(), uid).run();
  }
  return json({ uid, status }, 200, origin);
}

async function getAdminSales(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) {
    return json({ error: "Admin access is required." }, 403, origin);
  }
  const [ordersResult, itemsResult] = await Promise.all([
    env.DB.prepare(
      `SELECT order_id, buyer_email, buyer_name, shop_id, seller_name, status, payment_status,
              subtotal, shipping_fee, discount, total_amount, payment_method,
              delivery_address, tracking_number, created_at
       FROM goodies_orders
       ORDER BY created_at DESC
       LIMIT 200`,
    ).all<{
      order_id: string;
      buyer_email: string;
      buyer_name: string;
      shop_id: string;
      seller_name: string;
      status: string;
      payment_status: string;
      subtotal: number;
      shipping_fee: number;
      discount: number;
      total_amount: number;
      payment_method: string;
      delivery_address: string;
      tracking_number: string;
      created_at: string;
    }>(),
    env.DB.prepare(
      `SELECT order_id, SUM(quantity) AS item_count FROM goodies_order_items GROUP BY order_id`,
    ).all<{ order_id: string; item_count: number }>(),
  ]);

  const itemCounts = new Map(itemsResult.results.map((r) => [r.order_id, r.item_count]));
  const orders = ordersResult.results.map((o) => ({
    id: o.order_id,
    buyerEmail: o.buyer_email,
    buyerName: o.buyer_name,
    shopId: o.shop_id,
    sellerName: o.seller_name,
    status: o.status,
    paymentStatus: o.payment_status,
    totalAmount: o.total_amount,
    paymentMethod: o.payment_method,
    deliveryAddress: o.delivery_address,
    trackingNumber: o.tracking_number,
    itemCount: itemCounts.get(o.order_id) ?? 1,
    createdAt: o.created_at,
  }));

  const revenueOrders = orders.filter((o) => o.status === "successful_delivery");
  const totalRevenue = revenueOrders.reduce((s, o) => s + o.totalAmount, 0);
  return json({
    summary: {
      totalRevenue: Number(totalRevenue.toFixed(2)),
      totalOrders: orders.length,
      avgOrderValue: revenueOrders.length > 0 ? Number((totalRevenue / revenueOrders.length).toFixed(2)) : 0,
      processingCount: orders.filter((o) => o.status === "processing").length,
      deliveringCount: orders.filter((o) => ["ready_for_delivery", "out_for_delivery"].includes(o.status)).length,
      deliveredCount: orders.filter((o) => o.status === "successful_delivery").length,
    },
    orders,
  }, 200, origin);
}

async function updateOrderStatus(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) {
    return json({ error: "Admin access is required." }, 403, origin);
  }
  const body = await request.json() as Record<string, unknown>;
  const orderId = String(body.orderId ?? "").trim();
  const status = String(body.status ?? "").trim();
  if (!orderId || !["ready_for_delivery"].includes(status)) {
    return json({ error: "Valid orderId and status are required." }, 400, origin);
  }
  await env.DB.prepare(
    `UPDATE goodies_orders SET status = ?, updated_at = ? WHERE order_id = ? AND status = 'shipped'`,
  ).bind(status, new Date().toISOString(), orderId).run();
  return json({ orderId, status }, 200, origin);
}

async function cancelBuyerOrder(request: Request, env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const body = await request.json() as Record<string, unknown>;
  const orderId = String(body.orderId ?? "").trim();
  if (!orderId) return json({ error: "Order id is required." }, 400, origin);
  const result = await env.DB.prepare(
    `UPDATE goodies_orders SET status = 'cancelled', updated_at = CURRENT_TIMESTAMP
     WHERE order_id = ? AND firebase_uid = ? AND status IN ('processing','confirmed','packed')`,
  ).bind(orderId, claims.sub!).run();
  if (!result.meta.changes) return json({ error: "This order can no longer be cancelled." }, 409, origin);
  return json({ orderId, status: "cancelled" }, 200, origin);
}

async function createXenditSession(request: Request, env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  if (!env.XENDIT_SECRET_KEY) return json({ error: "Xendit sandbox is not configured on the server." }, 503, origin);
  if (!env.XENDIT_SECRET_KEY.startsWith("xnd_development_")) return json({ error: "Only an Xendit test-mode secret key is accepted here." }, 503, origin);
  const body = await request.json() as Record<string, unknown>;
  const orderId = String(body.orderId ?? "").trim();
  if (!orderId) return json({ error: "Order id is required." }, 400, origin);
  const order = await env.DB.prepare(
    `SELECT order_id, total_amount, buyer_email, buyer_name FROM goodies_orders WHERE order_id = ? AND firebase_uid = ? AND payment_status = 'pending'`,
  ).bind(orderId, claims.sub!).first<{ order_id: string; total_amount: number; buyer_email: string; buyer_name: string }>();
  if (!order) return json({ error: "Pending order was not found." }, 404, origin);
  const amount = Math.round(Number(order.total_amount) * 100) / 100;
  if (!(amount > 0)) return json({ error: "Order amount must be greater than zero." }, 400, origin);
  const requestBody = {
    reference_id: order.order_id,
    session_type: "PAY",
    allow_save_payment_method: "DISABLED",
    mode: "PAYMENT_LINK",
    amount,
    currency: "PHP",
    country: "PH",
    capture_method: "AUTOMATIC",
    description: `Daily Tail order ${order.order_id}`,
    customer: {
      type: "INDIVIDUAL",
      reference_id: `buyer${claims.sub!.replace(/[^a-zA-Z0-9]/g, "").slice(0, 35)}`,
      email: order.buyer_email,
      individual_detail: { given_names: (order.buyer_name || "Daily Tail customer").replace(/[^a-zA-Z0-9 ]/g, " ").replace(/\s+/g, " ").trim().slice(0, 100) || "Daily Tail customer" },
    },
    success_return_url: "https://daily-tail-profile-api.daily-tail-profile-api.workers.dev/payment-return?status=success",
    cancel_return_url: "https://daily-tail-profile-api.daily-tail-profile-api.workers.dev/payment-return?status=cancelled",
    items: [{ reference_id: order.order_id, type: "PHYSICAL_PRODUCT", name: `Daily Tail order ${order.order_id}`, net_unit_amount: amount, quantity: 1 }],
  };
  const response = await fetch("https://api.xendit.co/sessions", {
    method: "POST",
    headers: { Authorization: `Basic ${btoa(`${env.XENDIT_SECRET_KEY}:`)}`, "Content-Type": "application/json" },
    body: JSON.stringify(requestBody),
  });
  const session = await response.json() as Record<string, unknown>;
  if (!response.ok) return json({ error: "Xendit could not start checkout.", details: session }, 502, origin);
  const checkoutUrl = String(session.payment_link_url ?? "");
  if (!checkoutUrl.startsWith("https://")) return json({ error: "Xendit returned no secure checkout URL." }, 502, origin);
  await env.DB.prepare(`UPDATE goodies_orders SET xendit_session_id = ?, xendit_checkout_url = ?, payment_method = 'Xendit Sandbox', updated_at = CURRENT_TIMESTAMP WHERE order_id = ? AND firebase_uid = ?`)
    .bind(String(session.payment_session_id ?? ""), checkoutUrl, orderId, claims.sub!).run();
  return json({ orderId, checkoutUrl, sessionId: session.payment_session_id }, 200, origin);
}

async function handleXenditWebhook(request: Request, env: Env): Promise<Response> {
  if (!env.XENDIT_WEBHOOK_TOKEN || request.headers.get("x-callback-token") !== env.XENDIT_WEBHOOK_TOKEN) return json({ error: "Invalid webhook token." }, 401, null);
  const event = await request.json() as Record<string, any>;
  const data = event.data && typeof event.data === "object" ? event.data : event;
  const orderId = String(data.reference_id ?? "");
  const status = String(data.status ?? "").toUpperCase();
  if (!orderId) return json({ error: "Missing order reference." }, 400, null);
  if (["COMPLETED", "SUCCEEDED", "PAID"].includes(status)) {
    await env.DB.prepare(`UPDATE goodies_orders SET payment_status = 'paid', updated_at = CURRENT_TIMESTAMP WHERE order_id = ?`).bind(orderId).run();
  } else if (["FAILED", "EXPIRED", "CANCELED", "CANCELLED"].includes(status)) {
    await env.DB.prepare(`UPDATE goodies_orders SET payment_status = 'failed', updated_at = CURRENT_TIMESTAMP WHERE order_id = ? AND payment_status = 'pending'`).bind(orderId).run();
  }
  return json({ received: true }, 200, null);
}

async function assignDeliveryDriver(request: Request, env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) return json({ error: "Admin access is required." }, 403, origin);
  const body = await request.json() as Record<string, unknown>;
  const orderId = String(body.orderId ?? "").trim();
  const driverUid = String(body.driverUid ?? "").trim();
  const driverName = String(body.driverName ?? "Delivery rider").trim().slice(0, 100);
  if (!orderId || !driverUid) return json({ error: "Order and rider account are required." }, 400, origin);
  const activeDriver = await env.DB.prepare(`SELECT firebase_uid FROM delivery_drivers WHERE firebase_uid = ? AND status = 'active'`).bind(driverUid).first();
  if (!activeDriver) return json({ error: "Choose an active account from the delivery driver roster." }, 400, origin);
  const result = await env.DB.prepare(`UPDATE goodies_orders SET status = 'ready_for_delivery', delivery_driver_uid = ?, delivery_driver_name = ?, updated_at = CURRENT_TIMESTAMP WHERE order_id = ? AND status = 'shipped'`)
    .bind(driverUid, driverName, orderId).run();
  if (!result.meta.changes) return json({ error: "Only shipped orders can be assigned." }, 409, origin);
  return json({ orderId, status: "ready_for_delivery", driverUid }, 200, origin);
}

async function getDriverDeliveries(env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const rows = await env.DB.prepare(`SELECT order_id AS id, buyer_name AS buyerName, buyer_phone AS buyerPhone, delivery_address AS address, delivery_latitude AS latitude, delivery_longitude AS longitude, delivery_instructions AS instructions, payment_method AS paymentMethod, status, delivery_driver_name AS driverName, delivery_cancel_reason AS cancelReason, delivery_proof_url AS proof, created_at AS createdAt FROM goodies_orders WHERE delivery_driver_uid = ? ORDER BY created_at DESC LIMIT 300`).bind(claims.sub!).all<Record<string, any>>();
  const ids = rows.results.map((r) => r.id);
  const itemRows = ids.length ? await env.DB.prepare(`SELECT order_id AS orderId, product_id AS sku, product_name AS name, quantity FROM goodies_order_items WHERE order_id IN (${ids.map(() => "?").join(",")})`).bind(...ids).all<Record<string, any>>() : { results: [] as Record<string, any>[] };
  const items = new Map<string, any[]>();
  for (const item of itemRows.results) items.set(item.orderId, [...(items.get(item.orderId) ?? []), item]);
  return json({ deliveries: rows.results.map((r) => ({ ...r, items: items.get(r.id) ?? [] })) }, 200, origin);
}

async function startDriverShift(env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const result = await env.DB.prepare(`UPDATE goodies_orders SET status = 'out_for_delivery', updated_at = CURRENT_TIMESTAMP WHERE delivery_driver_uid = ? AND status = 'ready_for_delivery'`).bind(claims.sub!).run();
  return json({ started: true, ordersUpdated: result.meta.changes }, 200, origin);
}

async function startAssignedDelivery(request: Request, env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const body = await request.json() as Record<string, unknown>;
  const orderId = String(body.orderId ?? "").trim();
  if (!orderId) return json({ error: "Order id is required." }, 400, origin);
  const assignedOrder = await env.DB.prepare(
    `SELECT status FROM goodies_orders WHERE order_id = ? AND delivery_driver_uid = ?`,
  ).bind(orderId, claims.sub!).first<{ status: string }>();
  if (!assignedOrder) {
    return json({ error: "This order is not assigned to your rider account." }, 409, origin);
  }
  // Starting a shift already moves all assigned orders to out_for_delivery.
  // Treat tapping an individual order afterward as opening/continuing it.
  if (assignedOrder.status === "out_for_delivery") {
    return json({ orderId, status: "out_for_delivery", alreadyStarted: true }, 200, origin);
  }
  if (assignedOrder.status !== "ready_for_delivery") {
    return json({
      error: `This assigned order cannot start from its current status (${assignedOrder.status}).`,
      status: assignedOrder.status,
    }, 409, origin);
  }
  const result = await env.DB.prepare(`UPDATE goodies_orders SET status = 'out_for_delivery', updated_at = CURRENT_TIMESTAMP WHERE order_id = ? AND delivery_driver_uid = ? AND status = 'ready_for_delivery'`).bind(orderId, claims.sub!).run();
  if (!result.meta.changes) {
    // Another request (for example, Start shift) may have advanced it after
    // the read above. Re-read and accept that same valid state transition.
    const latest = await env.DB.prepare(
      `SELECT status FROM goodies_orders WHERE order_id = ? AND delivery_driver_uid = ?`,
    ).bind(orderId, claims.sub!).first<{ status: string }>();
    if (latest?.status === "out_for_delivery") {
      return json({ orderId, status: "out_for_delivery", alreadyStarted: true }, 200, origin);
    }
    return json({
      error: latest
        ? `This assigned order cannot start from its current status (${latest.status}).`
        : "This order is not assigned to your rider account.",
      ...(latest ? { status: latest.status } : {}),
    }, 409, origin);
  }
  return json({ orderId, status: "out_for_delivery" }, 200, origin);
}

async function finishDriverDelivery(request: Request, env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const body = await request.json() as Record<string, unknown>;
  const orderId = String(body.orderId ?? "").trim();
  const success = body.success === true;
  const reason = String(body.reason ?? "").trim().slice(0, 300);
  const proof = String(body.proofData ?? "");
  if (!orderId || (!success && !reason)) return json({ error: "A delivery outcome and failure reason are required." }, 400, origin);
  if (success && !proof.startsWith("data:image/")) return json({ error: "A delivery photo is required to confirm success." }, 400, origin);
  if (proof.length > 850_000) return json({ error: "Delivery proof must be smaller than 600 KB." }, 413, origin);
  const status = success ? "successful_delivery" : "unsuccessful_delivery";
  const result = await env.DB.prepare(`UPDATE goodies_orders SET status = ?, delivery_cancel_reason = ?, delivery_proof_url = ?, updated_at = CURRENT_TIMESTAMP WHERE order_id = ? AND delivery_driver_uid = ? AND status = 'out_for_delivery'`)
    .bind(status, success ? null : reason, success && proof ? proof : null, orderId, claims.sub!).run();
  if (!result.meta.changes) return json({ error: "This delivery is not currently assigned to you." }, 409, origin);
  return json({ orderId, status }, 200, origin);
}

async function getAdminApplications(
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) {
    return json({ error: "Admin access is required." }, 403, origin);
  }
  const { results } = await env.DB.prepare(
    `SELECT application_id, firebase_uid, shop_name, owner_name, phone, email, address,
            category, business_type, payout_method, status, approved_shop_id, reviewed_by,
            reviewed_at, created_at
     FROM seller_applications
     ORDER BY CASE status WHEN 'pending' THEN 0 WHEN 'approved' THEN 1 ELSE 2 END, created_at DESC`,
  ).all<{
    application_id: string;
    firebase_uid: string;
    shop_name: string;
    owner_name: string;
    phone: string;
    email: string;
    address: string;
    category: string;
    business_type: string;
    payout_method: string;
    status: string;
    approved_shop_id: string | null;
    reviewed_by: string | null;
    reviewed_at: string | null;
    created_at: string;
  }>();

  return json({
    applications: results.map((a) => ({
      id: a.application_id,
      uid: a.firebase_uid,
      shopName: a.shop_name,
      ownerName: a.owner_name,
      phone: a.phone,
      email: a.email,
      address: a.address,
      category: a.category,
      businessType: a.business_type,
      payoutMethod: a.payout_method,
      status: a.status,
      approvedShopId: a.approved_shop_id,
      reviewedBy: a.reviewed_by,
      reviewedAt: a.reviewed_at,
      createdAt: a.created_at,
    })),
  }, 200, origin);
}

async function decideSellerApplication(
  request: Request,
  env: Env,
  claims: FirebaseClaims,
  origin: string | null,
): Promise<Response> {
  if (!(await isAdminUser(env, claims.sub!))) {
    return json({ error: "Admin access is required." }, 403, origin);
  }
  const body = await request.json() as Record<string, unknown>;
  const applicationId = String(body.applicationId ?? "").trim();
  const decision = body.decision === "approved" ? "approved" : body.decision === "rejected" ? "rejected" : "";
  if (!applicationId || !decision) {
    return json({ error: "applicationId and decision (approved/rejected) are required." }, 400, origin);
  }

  const appRow = await env.DB.prepare(
    `SELECT application_id, firebase_uid, shop_name, owner_name, email, address, category, business_type
     FROM seller_applications WHERE application_id = ?`,
  ).bind(applicationId).first<{
    application_id: string;
    firebase_uid: string;
    shop_name: string;
    owner_name: string;
    email: string;
    address: string;
    category: string;
    business_type: string;
  }>();

  if (!appRow) {
    return json({ error: "Application not found." }, 404, origin);
  }

  const now = new Date().toISOString();
  let approvedShopId: string | null = null;

  if (decision === "approved") {
    const slug = appRow.shop_name
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-|-$/g, "")
      .slice(0, 28) || "shop";
    approvedShopId = `${slug}-${applicationId.slice(-4).toLowerCase()}`;

    await env.DB.prepare(
      `INSERT INTO goodies_shops (shop_id, name, location, description, is_official, badge, sort_order)
       VALUES (?, ?, ?, ?, 1, 'PARTNER SHOP', 10)
       ON CONFLICT(shop_id) DO UPDATE SET
         name = excluded.name,
         location = excluded.location,
         description = excluded.description,
         updated_at = CURRENT_TIMESTAMP`,
    ).bind(
      approvedShopId,
      appRow.shop_name,
      appRow.address || "Metro Manila, PH",
      `${appRow.category} · ${appRow.business_type}`,
    ).run();

    if (appRow.firebase_uid) {
      await env.DB.prepare(
        `INSERT INTO portal_accounts (firebase_uid, email, display_name, role, shop_id, status, last_login_at, updated_at)
         VALUES (?, ?, ?, 'seller', ?, 'active', ?, ?)
         ON CONFLICT(firebase_uid) DO UPDATE SET
           role = 'seller',
           shop_id = excluded.shop_id,
           status = 'active',
           updated_at = excluded.updated_at`,
      ).bind(
        appRow.firebase_uid,
        appRow.email,
        appRow.shop_name,
        approvedShopId,
        now,
        now,
      ).run();
    }
  }

  await env.DB.prepare(
    `UPDATE seller_applications
     SET status = ?, approved_shop_id = ?, reviewed_by = ?, reviewed_at = ?
     WHERE application_id = ?`,
  ).bind(decision, approvedShopId, claims.email ?? claims.sub!, now, applicationId).run();

  return json({
    applicationId,
    status: decision,
    approvedShopId,
  }, 200, origin);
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
  const hasAddresses = Array.isArray(data.addresses);
  const addresses = hasAddresses ? data.addresses.slice(0, 50) : [];
  const legacyOrders = Array.isArray(data.orders) ? data.orders.slice(0, 40) : [];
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
  for (const [index, address] of addresses.entries()) {
    statements.push(env.DB.prepare(`
      INSERT INTO user_saved_addresses(firebase_uid,address_id,recipient_name,phone_number,street_address,city,postal_code,delivery_notes,label,is_default,latitude,longitude)
      VALUES(?,?,?,?,?,?,?,?,?,?,?,?)
      ON CONFLICT(firebase_uid,address_id) DO UPDATE SET
        recipient_name=excluded.recipient_name,phone_number=excluded.phone_number,
        street_address=excluded.street_address,city=excluded.city,postal_code=excluded.postal_code,
        delivery_notes=excluded.delivery_notes,label=excluded.label,is_default=excluded.is_default,
        latitude=excluded.latitude,longitude=excluded.longitude,
        updated_at=CURRENT_TIMESTAMP
    `).bind(uid, String(address.id ?? `address-${index}`), String(address.recipientName ?? "").slice(0, 100),
      String(address.phoneNumber ?? "").slice(0, 30), String(address.streetAddress ?? "").slice(0, 300),
      String(address.city ?? "").slice(0, 120), String(address.postalCode ?? "").slice(0, 20),
      String(address.deliveryNotes ?? "").slice(0, 500), String(address.label ?? "Home").slice(0, 40),
      address.isDefault === true ? 1 : 0,
      typeof address.latitude === "number" && Number.isFinite(address.latitude) && Math.abs(address.latitude) <= 90 ? address.latitude : null,
      typeof address.longitude === "number" && Number.isFinite(address.longitude) && Math.abs(address.longitude) <= 180 ? address.longitude : null));
  }
  for (const raw of legacyOrders) {
    if (!raw || typeof raw !== "object") continue;
    const order = raw as Record<string, any>;
    const orderId = String(order.id ?? "").trim();
    if (!orderId) continue;
    const allowed = new Set(["processing", "confirmed", "packed", "shipped", "ready_for_delivery", "out_for_delivery", "successful_delivery", "unsuccessful_delivery", "cancelled"]);
    const status = allowed.has(String(order.status)) ? String(order.status) : "processing";
    const shopId = String(order.shopId ?? "daily-tail-haven").slice(0, 120);
    statements.push(env.DB.prepare(`INSERT INTO goodies_orders(order_id,firebase_uid,buyer_email,buyer_name,buyer_phone,shop_id,seller_name,status,subtotal,shipping_fee,discount,total_amount,payment_method,delivery_address,delivery_instructions,tracking_number,delivery_latitude,delivery_longitude,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT(order_id) DO NOTHING`)
      .bind(orderId, uid, String(claims.email ?? ""), String(order.buyerName ?? ""), String(order.buyerPhone ?? ""), shopId, String(order.sellerName ?? "Goodies seller"), status, Number(order.subtotal ?? 0), Number(order.shippingFee ?? 0), Number(order.discount ?? 0), Number(order.totalAmount ?? 0), String(order.paymentMethod ?? ""), String(order.deliveryAddress ?? ""), String(order.deliveryInstructions ?? ""), String(order.trackingNumber ?? ""), Number.isFinite(Number(order.deliveryLatitude)) ? Number(order.deliveryLatitude) : null, Number.isFinite(Number(order.deliveryLongitude)) ? Number(order.deliveryLongitude) : null, String(order.createdAt ?? new Date().toISOString())));
    const items = Array.isArray(order.items) ? order.items.slice(0, 20) : [];
    for (const [index, rawItem] of items.entries()) {
      if (!rawItem || typeof rawItem !== "object") continue;
      const item = rawItem as Record<string, any>;
      statements.push(env.DB.prepare(`INSERT INTO goodies_order_items(item_id,order_id,product_id,shop_id,product_name,package_size,price,quantity) VALUES(?,?,?,?,?,?,?,?) ON CONFLICT(item_id) DO NOTHING`)
        .bind(`${orderId}_item_${index + 1}`, orderId, String(item.productId ?? ""), String(item.shopId ?? shopId), String(item.name ?? ""), String(item.packageSize ?? ""), Number(item.price ?? 0), Math.max(1, Number(item.quantity ?? 1))));
    }
  }
  if (hasAddresses) statements.push(addresses.length === 0
    ? env.DB.prepare("DELETE FROM user_saved_addresses WHERE firebase_uid = ?").bind(uid)
    : env.DB.prepare(`DELETE FROM user_saved_addresses WHERE firebase_uid = ? AND address_id NOT IN (${addresses.map(() => "?").join(",")})`)
      .bind(uid, ...addresses.map((a: any, i: number) => String(a.id ?? `address-${i}`))));
  const prefs = data.settings ?? {};
  statements.push(env.DB.prepare(`
    INSERT INTO user_reminder_preferences(firebase_uid,appointments,activities,birthdays,trusted_vet_name,trusted_vet_phone,default_reminder_mode,default_alert_volume,default_alert_sound,seller_message_notifications)
    VALUES(?,?,?,?,?,?,?,?,?,?) ON CONFLICT(firebase_uid) DO UPDATE SET
      appointments=excluded.appointments, activities=excluded.activities, birthdays=excluded.birthdays,
      trusted_vet_name=excluded.trusted_vet_name,trusted_vet_phone=excluded.trusted_vet_phone,
      default_reminder_mode=excluded.default_reminder_mode,default_alert_volume=excluded.default_alert_volume,
      default_alert_sound=excluded.default_alert_sound,
      seller_message_notifications=excluded.seller_message_notifications,
      updated_at=CURRENT_TIMESTAMP
  `).bind(uid, prefs.appointments === false ? 0 : 1, prefs.activities === false ? 0 : 1, prefs.birthdays === false ? 0 : 1,
    String(prefs.trustedVetName ?? ""), String(prefs.trustedVetPhone ?? ""),
    prefs.defaultReminderMode === "notification" ? "notification" : "alarm",
    ["quiet", "normal", "loud"].includes(String(prefs.defaultAlertVolume)) ? String(prefs.defaultAlertVolume) : "normal",
    typeof prefs.defaultAlertSound === "string" ? prefs.defaultAlertSound.slice(0, 100) : "default",
    prefs.sellerMessageNotifications === false ? 0 : 1));
  await env.DB.batch(statements);
  return json({ ok: true }, 200, origin);
}

async function loadUserData(env: Env, claims: FirebaseClaims, origin: string | null): Promise<Response> {
  const uid = claims.sub!;
  const [pets, reminders, events, settings, addresses, orders] = await Promise.all([
    env.DB.prepare("SELECT pet_id AS id,name,type,breed,birthday,age_years AS ageYears,profile_photo AS photo,cover_photo AS cover,bio,avatar,weight_kg AS weightKg FROM user_pets WHERE firebase_uid = ? ORDER BY rowid").bind(uid).all(),
    env.DB.prepare("SELECT reminder_id AS id,kind,title,pet_name AS pet,due_at AS due,repeat_days AS repeatDays,repeat_minutes AS repeatMinutes,reminder_mode AS reminderMode,sound_name AS soundName,volume_level AS volumeLevel,alarm,notes,last_done AS lastDone FROM user_reminders WHERE firebase_uid = ? ORDER BY due_at").bind(uid).all(),
    env.DB.prepare("SELECT event_id AS id,event_date AS date,title,kind,event_time AS time,pet_name AS pet FROM user_calendar_events WHERE firebase_uid = ? ORDER BY event_date").bind(uid).all(),
    env.DB.prepare("SELECT appointments,activities,birthdays,trusted_vet_name AS trustedVetName,trusted_vet_phone AS trustedVetPhone,default_reminder_mode AS defaultReminderMode,default_alert_volume AS defaultAlertVolume,default_alert_sound AS defaultAlertSound,seller_message_notifications AS sellerMessageNotifications FROM user_reminder_preferences WHERE firebase_uid = ?").bind(uid).first(),
    env.DB.prepare("SELECT address_id AS id,recipient_name AS recipientName,phone_number AS phoneNumber,street_address AS streetAddress,city,postal_code AS postalCode,delivery_notes AS deliveryNotes,label,is_default AS isDefault,latitude,longitude FROM user_saved_addresses WHERE firebase_uid = ? ORDER BY is_default DESC, created_at ASC").bind(uid).all(),
    env.DB.prepare("SELECT order_id AS id,buyer_name AS buyerName,buyer_email AS buyerEmail,buyer_phone AS buyerPhone,shop_id AS shopId,seller_name AS sellerName,status,subtotal,shipping_fee AS shippingFee,discount,total_amount AS totalAmount,payment_method AS paymentMethod,payment_status AS paymentStatus,delivery_address AS deliveryAddress,delivery_latitude AS deliveryLatitude,delivery_longitude AS deliveryLongitude,delivery_instructions AS deliveryInstructions,tracking_number AS trackingNumber,delivery_driver_uid AS deliveryDriverUid,delivery_driver_name AS deliveryDriverName,delivery_cancel_reason AS deliveryCancelReason,delivery_proof_url AS deliveryProofUrl,created_at AS createdAt FROM goodies_orders WHERE firebase_uid = ? ORDER BY created_at DESC LIMIT 300").bind(uid).all(),
  ]);
  const orderRows = orders.results as Array<Record<string, any>>;
  const orderItems = orderRows.length
    ? await env.DB.prepare(`SELECT order_id AS orderId,product_id AS productId,shop_id AS shopId,product_name AS name,package_size AS packageSize,price,quantity FROM goodies_order_items WHERE order_id IN (${orderRows.map(() => "?").join(",")})`).bind(...orderRows.map((o) => o.id)).all()
    : { results: [] as Array<Record<string, any>> };
  const itemsByOrder = new Map<string, Array<Record<string, any>>>();
  for (const item of orderItems.results as Array<Record<string, any>>) {
    const list = itemsByOrder.get(String(item.orderId)) ?? [];
    list.push(item);
    itemsByOrder.set(String(item.orderId), list);
  }
  return json({ pets: pets.results, reminders: reminders.results, events: events.results,
    settings: settings ? { ...settings, sellerMessageNotifications: (settings as any).sellerMessageNotifications === 1 } : null,
    addresses: addresses.results.map((a: any) => ({ ...a, isDefault: a.isDefault === 1 })),
    orders: orderRows.map((o) => ({ ...o, items: itemsByOrder.get(String(o.id)) ?? [] })) }, 200, origin);
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname === "/payment-return" && request.method === "GET") {
      return new Response("<!doctype html><html><meta name='viewport' content='width=device-width,initial-scale=1'><title>Daily Tail payment</title><body style='font:16px system-ui;max-width:520px;margin:15vh auto;padding:24px;color:#263544'><h1>Payment submitted</h1><p>Return to Daily Tail and refresh My Orders to see the latest payment and delivery status.</p></body></html>", { headers: { "Content-Type": "text/html; charset=utf-8" } });
    }
    if (url.pathname === "/api/goodies/payments/xendit-webhook" && request.method === "POST") {
      try { return await handleXenditWebhook(request, env); }
      catch { return json({ error: "Invalid payment webhook." }, 400, null); }
    }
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
    if (url.pathname === "/api/activity-places" && request.method === "GET") {
      try {
        return await customActivityPlaces(url, env, origin);
      } catch (_) {
        return json({ error: "Custom activity places are temporarily unavailable." }, 503, origin);
      }
    }
    if (url.pathname === "/api/vet-registry" && request.method === "GET") {
      try {
        return await baiVetRegistry(env, origin);
      } catch (_) {
        return json({ error: "The BAI clinic registry is temporarily unavailable." }, 503, origin);
      }
    }
    if ((url.pathname === "/api/goodies/products" || url.pathname === "/api/goodies/shops") && request.method === "GET") {
      try {
        return await listGoodiesProducts(env, origin);
      } catch (_) {
        return json({ error: "Goodies products are temporarily unavailable." }, 503, origin);
      }
    }
    if (url.pathname === "/api/goodies/reviews" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await createGoodiesReview(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not save your product review." }, 500, origin);
      }
    }
    if (url.pathname === "/api/goodies/messages" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await listGoodiesMessages(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load shop messages." }, 500, origin);
      }
    }
    if (url.pathname === "/api/goodies/messages" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await sendGoodiesMessage(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not send message." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/login" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await recordPortalLogin(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not record portal login." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/me" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getPortalAccount(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load portal account." }, 500, origin);
      }
    }
    if (url.pathname === "/api/goodies/orders" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await createGoodiesOrder(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not save order." }, 500, origin);
      }
    }
    if (url.pathname === "/api/goodies/orders/cancel" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await cancelBuyerOrder(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not cancel order." }, 500, origin);
      }
    }
    if (url.pathname === "/api/goodies/payments/session" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try { return await createXenditSession(request, env, claims, origin); }
      catch { return json({ error: "Could not start Xendit checkout." }, 500, origin); }
    }
    if (url.pathname === "/api/goodies/seller-applications/status" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        const result = await env.DB.prepare(
          `SELECT application_id, shop_name, owner_name, category, payout_method, status, approved_shop_id
           FROM seller_applications WHERE firebase_uid = ? ORDER BY created_at DESC LIMIT 1`,
        ).bind(claims.sub).first<Record<string, unknown>>();
        if (!result) return json({ application: null }, 200, origin);
        return json({ application: {
          applicationId: result.application_id,
          shopName: result.shop_name,
          ownerName: result.owner_name,
          category: result.category,
          payoutMethod: result.payout_method,
          status: result.status,
          approvedShopId: result.approved_shop_id,
        } }, 200, origin);
      } catch {
        return json({ error: "Could not load seller application status." }, 500, origin);
      }
    }
    if (url.pathname === "/api/goodies/seller-applications" && request.method === "POST") {
      const claims = await authenticate(request, env);
      try {
        return await submitSellerApplication(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not submit seller application." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/overview" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getAdminOverview(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load admin overview." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/users" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getAdminUsers(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load users." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/sellers" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getAdminSellers(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load sellers." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/sellers/account-status" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await updateSellerAccountStatus(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not update seller status." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/sales" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getAdminSales(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load sales & orders." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/orders/status" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await updateOrderStatus(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not update order status." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/orders/assign-driver" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try { return await assignDeliveryDriver(request, env, claims, origin); }
      catch { return json({ error: "Could not assign delivery rider." }, 500, origin); }
    }
    if (url.pathname === "/api/portal/admin/delivery-drivers" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try { return await getAdminDeliveryDrivers(env, claims, origin); }
      catch { return json({ error: "Could not load delivery drivers. Apply the latest database migration first." }, 500, origin); }
    }
    if (url.pathname === "/api/portal/admin/delivery-drivers" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try { return await registerAdminDeliveryDriver(request, env, claims, origin); }
      catch { return json({ error: "Could not register delivery driver." }, 500, origin); }
    }
    if (url.pathname === "/api/delivery/assigned" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        const denial = await requireActiveDeliveryDriver(env, claims, origin);
        return denial ?? await getDriverDeliveries(env, claims, origin);
      }
      catch { return json({ error: "Could not load assigned deliveries." }, 500, origin); }
    }
    if (url.pathname === "/api/delivery/start-shift" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        const denial = await requireActiveDeliveryDriver(env, claims, origin);
        return denial ?? await startDriverShift(env, claims, origin);
      }
      catch { return json({ error: "Could not start shift." }, 500, origin); }
    }
    if (url.pathname === "/api/delivery/start" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        const denial = await requireActiveDeliveryDriver(env, claims, origin);
        return denial ?? await startAssignedDelivery(request, env, claims, origin);
      }
      catch { return json({ error: "Could not start this delivery." }, 500, origin); }
    }
    if (url.pathname === "/api/delivery/finish" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        const denial = await requireActiveDeliveryDriver(env, claims, origin);
        return denial ?? await finishDriverDelivery(request, env, claims, origin);
      }
      catch { return json({ error: "Could not save delivery outcome." }, 500, origin); }
    }
    if (url.pathname === "/api/portal/admin/applications" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getAdminApplications(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load seller applications." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/admin/applications/decision" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await decideSellerApplication(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not process seller application." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/overview" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getSellerOverview(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load seller overview." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/products" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await listSellerProducts(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load seller products." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/products/save" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await saveSellerProduct(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not save product." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/products/delete" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await deleteSellerProduct(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not delete product." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/stock" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await updateSellerStock(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not update stock." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/sales" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await getSellerSales(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load seller sales." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/orders/status" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await updateSellerOrderStatus(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not update order status." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/messages" && request.method === "GET") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await listSellerMessages(env, claims, origin);
      } catch (_) {
        return json({ error: "Could not load buyer messages." }, 500, origin);
      }
    }
    if (url.pathname === "/api/portal/seller/messages/reply" && request.method === "POST") {
      const claims = await authenticate(request, env);
      if (!claims) return json({ error: "Sign in is required." }, 401, origin);
      try {
        return await replySellerMessage(request, env, claims, origin);
      } catch (_) {
        return json({ error: "Could not send reply." }, 500, origin);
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
