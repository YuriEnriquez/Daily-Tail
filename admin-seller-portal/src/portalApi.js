const API_BASE = (
  import.meta.env.VITE_API_BASE_URL ||
  'https://daily-tail-profile-api.daily-tail-profile-api.workers.dev'
).replace(/\/$/, '');

export async function recordPortalLogin(user, { role, displayName }) {
  const token = await user.getIdToken();
  const res = await fetch(`${API_BASE}/api/portal/login`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      role,
      displayName: displayName || user.displayName || '',
    }),
  });

  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(data.error || 'Could not sync account login.');
  }
  return data;
}

export async function fetchPortalMe(user) {
  const token = await user.getIdToken();
  const res = await fetch(`${API_BASE}/api/portal/me`, {
    headers: {
      Authorization: `Bearer ${token}`,
    },
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(data.error || 'Could not load portal account.');
  }
  return data.account;
}
