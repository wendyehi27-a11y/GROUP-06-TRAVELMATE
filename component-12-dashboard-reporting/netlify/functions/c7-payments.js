const C7_BASE = 'https://n8n-test.bc-compute.cloud/webhook/c7';

const routes = {
  'list-payments': { method: 'GET', path: '/payments' },
  'list-unverified': { method: 'GET', path: '/payments', query: { unverified: 'true' } },
  'booking-payments': { method: 'GET', path: '/payments', queryKey: 'booking_ref' },
  'bookings-not-ready': { method: 'GET', path: '/bookings-not-ready' },
  'record-payment': { method: 'POST', path: '/record-payment' },
  'verify-payment': { method: 'POST', path: '/verify-payment', staff: true },
  'update-payment': { method: 'POST', path: '/update-payment' },
  'record-refund': { method: 'POST', path: '/record-refund', staff: true, admin: true },
};

const reply = (statusCode, body) => ({
  statusCode,
  headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
  body: JSON.stringify(body),
});

exports.handler = async event => {
  if (event.httpMethod !== 'POST') return reply(405, { ok: false, error: 'METHOD_NOT_ALLOWED', message: 'Use POST.' });
  const apiKey = process.env.C7_API_KEY;
  const supabaseUrl = process.env.SUPABASE_URL;
  const publishableKey = process.env.SUPABASE_PUBLISHABLE_KEY;
  if (!apiKey || !supabaseUrl || !publishableKey) {
    return reply(503, { ok: false, error: 'PAYMENT_SERVICE_NOT_CONFIGURED', message: 'Payment tools are not configured yet. Ask the dashboard owner to finish the secure setup.' });
  }

  const authorization = event.headers.authorization || event.headers.Authorization || '';
  const token = authorization.startsWith('Bearer ') ? authorization.slice(7) : '';
  if (!token) return reply(401, { ok: false, error: 'SIGN_IN_REQUIRED', message: 'Sign in with an active staff account to continue.' });

  try {
    const authResponse = await fetch(`${supabaseUrl.replace(/\/$/, '')}/auth/v1/user`, {
      headers: { apikey: publishableKey, authorization: `Bearer ${token}` },
    });
    if (!authResponse.ok) return reply(401, { ok: false, error: 'INVALID_SESSION', message: 'Your session has expired. Sign in again.' });
    const user = await authResponse.json();
    const staffUrl = new URL(`${supabaseUrl.replace(/\/$/, '')}/rest/v1/staff`);
    staffUrl.search = new URLSearchParams({ select: 'id,role,is_active', email: `eq.${user.email}`, is_active: 'eq.true', limit: '1' }).toString();
    const staffResponse = await fetch(staffUrl, { headers: { apikey: publishableKey, authorization: `Bearer ${token}` } });
    if (!staffResponse.ok) return reply(403, { ok: false, error: 'STAFF_LOOKUP_FAILED', message: 'The signed-in account could not be checked against the active staff list.' });
    const staffRows = await staffResponse.json();
    const staff = Array.isArray(staffRows) ? staffRows[0] : null;
    if (!staff) return reply(403, { ok: false, error: 'ACTIVE_STAFF_REQUIRED', message: 'An active staff record is required to use payment tools.' });

    let request;
    try { request = JSON.parse(event.body || '{}'); } catch { return reply(400, { ok: false, error: 'INVALID_JSON', message: 'The request body is not valid JSON.' }); }
    const route = routes[request.action];
    if (!route) return reply(400, { ok: false, error: 'UNKNOWN_ACTION', message: 'This payment action is not available.' });
    if (route.admin && staff.role !== 'Admin') return reply(403, { ok: false, error: 'ADMIN_REQUIRED', message: 'Only an admin can record a refund.' });

    const payload = request.payload && typeof request.payload === 'object' ? { ...request.payload } : {};
    if (route.staff) payload.staff_id = staff.id;
    const upstreamUrl = new URL(`${C7_BASE}${route.path}`);
    if (route.query) for (const [key, value] of Object.entries(route.query)) upstreamUrl.searchParams.set(key, value);
    if (route.queryKey && payload.booking_ref) upstreamUrl.searchParams.set(route.queryKey, payload.booking_ref);
    if (route.method === 'GET' && request.action === 'list-payments' && payload.status) upstreamUrl.searchParams.set('status', payload.status);
    const upstream = await fetch(upstreamUrl, {
      method: route.method,
      headers: { 'x-travelmate-key': apiKey, ...(route.method === 'POST' ? { 'content-type': 'application/json' } : {}) },
      ...(route.method === 'POST' ? { body: JSON.stringify(payload) } : {}),
    });
    const raw = await upstream.text();
    let data;
    try { data = JSON.parse(raw); } catch { data = { ok: false, error: 'INVALID_UPSTREAM_RESPONSE', message: 'Component 7 returned an unreadable response.' }; }
    return reply(upstream.status, data);
  } catch (error) {
    return reply(502, { ok: false, error: 'PAYMENT_SERVICE_UNAVAILABLE', message: 'Could not reach the payment service. Try again later.' });
  }
};
