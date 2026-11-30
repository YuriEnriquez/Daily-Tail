const API_BASE = (
  import.meta.env.VITE_API_BASE_URL ||
  'https://daily-tail-profile-api.daily-tail-profile-api.workers.dev'
).replace(/\/$/, '');

async function authedJson(user, path, options = {}) {
  const token = await user.getIdToken();
  const res = await fetch(`${API_BASE}${path}`, {
    ...options,
    headers: {
      Authorization: `Bearer ${token}`,
      ...(options.body ? { 'Content-Type': 'application/json' } : {}),
      ...(options.headers || {}),
    },
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(data.error || 'Request failed.');
  }
  return data;
}

export async function recordPortalLogin(user, { role, displayName }) {
  return authedJson(user, '/api/portal/login', {
    method: 'POST',
    body: JSON.stringify({
      role,
      displayName: displayName || user.displayName || '',
    }),
  });
}

export async function fetchPortalMe(user) {
  const data = await authedJson(user, '/api/portal/me');
  return data.account;
}

export async function fetchAdminOverview(user) {
  return authedJson(user, '/api/portal/admin/overview');
}

export async function fetchAdminUsers(user) {
  return authedJson(user, '/api/portal/admin/users');
}

export async function fetchAdminDeliveryDrivers(user) {
  return authedJson(user, '/api/portal/admin/delivery-drivers');
}

export async function registerAdminDeliveryDriver(user, { uid, email, displayName, photoUrl, photoData }) {
  return authedJson(user, '/api/portal/admin/delivery-drivers', {
    method: 'POST',
    body: JSON.stringify({ uid, email, displayName, photoUrl, photoData }),
  });
}

export async function fetchAdminSellers(user) {
  return authedJson(user, '/api/portal/admin/sellers');
}

export async function updateSellerAccountStatus(user, { uid, status, shopId }) {
  return authedJson(user, '/api/portal/admin/sellers/account-status', {
    method: 'POST',
    body: JSON.stringify({ uid, status, shopId }),
  });
}

export async function fetchAdminSales(user) {
  return authedJson(user, '/api/portal/admin/sales');
}

export async function updateAdminOrderStatus(user, { orderId, status }) {
  return authedJson(user, '/api/portal/admin/orders/status', {
    method: 'POST',
    body: JSON.stringify({ orderId, status }),
  });
}

export async function assignDeliveryDriver(user, { orderId, driverUid, driverName }) {
  return authedJson(user, '/api/portal/admin/orders/assign-driver', {
    method: 'POST',
    body: JSON.stringify({ orderId, driverUid, driverName }),
  });
}

export async function fetchAdminApplications(user) {
  return authedJson(user, '/api/portal/admin/applications');
}

export async function decideSellerApplication(user, { applicationId, decision }) {
  return authedJson(user, '/api/portal/admin/applications/decision', {
    method: 'POST',
    body: JSON.stringify({ applicationId, decision }),
  });
}

export async function fetchSellerOverview(user) {
  return authedJson(user, '/api/portal/seller/overview');
}

export async function fetchSellerProducts(user) {
  return authedJson(user, '/api/portal/seller/products');
}

export async function saveSellerProduct(user, product) {
  return authedJson(user, '/api/portal/seller/products/save', {
    method: 'POST',
    body: JSON.stringify(product),
  });
}

export async function deleteSellerProduct(user, id) {
  return authedJson(user, '/api/portal/seller/products/delete', {
    method: 'POST',
    body: JSON.stringify({ id }),
  });
}

export async function updateSellerStock(user, { id, stockQty, inStock }) {
  return authedJson(user, '/api/portal/seller/stock', {
    method: 'POST',
    body: JSON.stringify({ id, stockQty, inStock }),
  });
}

export async function fetchSellerSales(user) {
  return authedJson(user, '/api/portal/seller/sales');
}

export async function updateSellerOrderStatus(user, { orderId, status }) {
  return authedJson(user, '/api/portal/seller/orders/status', {
    method: 'POST',
    body: JSON.stringify({ orderId, status }),
  });
}

export async function fetchSellerMessages(user) {
  return authedJson(user, '/api/portal/seller/messages');
}

export async function replySellerMessage(user, { buyerUid, text }) {
  return authedJson(user, '/api/portal/seller/messages/reply', {
    method: 'POST',
    body: JSON.stringify({ buyerUid, text }),
  });
}
