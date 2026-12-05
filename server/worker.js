// BuckMe server: static app + account session + the user's data in D1.
//
// Sign in with Freebuff (email, Google, GitHub or Apple through the person's
// Freebuff account) is handled by @freebuff/auth; no secret is involved.
// Everything personal is keyed by the session's `sub`, never by a client id.
import { createFreebuffAuth, isSameOriginRequest } from '@freebuff/auth';

const PKPASS_TYPE = 'application/vnd.apple.pkpass';

let auth;
let app;

const json = (body, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'private, no-store' },
  });

async function ensureSchema(db) {
  await db
    .prepare(
      'CREATE TABLE IF NOT EXISTS user_state (sub TEXT PRIMARY KEY, data TEXT NOT NULL, updated_at INTEGER NOT NULL)',
    )
    .run();
}

function setup(env) {
  // One instance per isolate: it caches discovery and the signing keys.
  auth ??= createFreebuffAuth({
    clientId: env.FREEBUFF_CLIENT_ID,
    issuer: env.FREEBUFF_ISSUER,
    baseUrl: env.APP_ORIGIN,
  });
  const signedIn = auth;

  app ??= signedIn.wrap(async (request, env) => {
    const url = new URL(request.url);

    if (url.pathname === '/api/state') {
      const user = await signedIn.getUser(request);
      if (!user) return json({ error: 'signin' }, 401);
      await ensureSchema(env.DB);

      if (request.method === 'GET') {
        const row = await env.DB.prepare('SELECT data, updated_at FROM user_state WHERE sub = ?')
          .bind(user.sub)
          .first();
        let state = null;
        if (row) {
          try {
            state = JSON.parse(row.data);
          } catch (_) {
            state = null;
          }
        }
        return json({
          user: { email: user.email ?? '', name: user.name ?? '' },
          state,
          updatedAt: row ? row.updated_at : 0,
        });
      }

      if (request.method === 'PUT') {
        if (!isSameOriginRequest(request, env.APP_ORIGIN)) return new Response(null, { status: 403 });
        const body = await request.json().catch(() => null);
        if (!body || typeof body.state !== 'object' || body.state === null) {
          return json({ error: 'bad request' }, 400);
        }
        const now = Date.now();
        await env.DB.prepare(
          'INSERT INTO user_state (sub, data, updated_at) VALUES (?, ?, ?) ' +
            'ON CONFLICT(sub) DO UPDATE SET data = excluded.data, updated_at = excluded.updated_at',
        )
          .bind(user.sub, JSON.stringify(body.state), now)
          .run();
        return json({ ok: true, updatedAt: now });
      }

      return new Response(null, { status: 405 });
    }

    // Everything else is the compiled app (and the Wallet pass).
    const response = await env.ASSETS.fetch(request);
    const isShell = url.pathname === '/' || url.pathname.endsWith('.html');
    const isPass = url.pathname.toLowerCase().endsWith('.pkpass');
    if (!isShell && !isPass) return response;
    const headers = new Headers(response.headers);
    if (isPass) {
      // Safari only offers "Add to Wallet" when the pass comes with this type.
      headers.set('content-type', PKPASS_TYPE);
      headers.set('cache-control', 'no-cache');
    } else {
      headers.set('cache-control', 'no-cache, must-revalidate');
    }
    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers,
    });
  });

  return app;
}

export default {
  fetch(request, env) {
    return setup(env)(request, env);
  },
};
