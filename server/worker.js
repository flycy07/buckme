// BuckMe server: static app + account with email and password + the user's data
// in D1. No third-party login: the account is ours, the session is a random
// token in an HttpOnly cookie, and the password never leaves this Worker in
// clear (PBKDF2-SHA256 with a per-user salt).
const PKPASS_TYPE = 'application/vnd.apple.pkpass';
const SESSION_COOKIE = 'buckme_session';
const SESSION_DAYS = 180;
const ITERATIONS = 100000;

const json = (body, status = 200, extraHeaders = {}) =>
  new Response(JSON.stringify(body), {
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': 'private, no-store',
      ...extraHeaders,
    },
  });

const enc = new TextEncoder();

const toB64 = (bytes) => {
  let s = '';
  for (const b of new Uint8Array(bytes)) s += String.fromCharCode(b);
  return btoa(s);
};

const fromB64 = (value) => Uint8Array.from(atob(value), (c) => c.charCodeAt(0));

const randomBytes = (length) => crypto.getRandomValues(new Uint8Array(length));

const randomToken = (length = 32) =>
  [...randomBytes(length)].map((b) => b.toString(16).padStart(2, '0')).join('');

const normalizeEmail = (value) => (typeof value === 'string' ? value.trim().toLowerCase() : '');

const looksLikeEmail = (email) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email);

async function hashPassword(password, saltB64) {
  const key = await crypto.subtle.importKey('raw', enc.encode(password), 'PBKDF2', false, ['deriveBits']);
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt: fromB64(saltB64), iterations: ITERATIONS, hash: 'SHA-256' },
    key,
    256,
  );
  return toB64(bits);
}

async function sha256(value) {
  return toB64(await crypto.subtle.digest('SHA-256', enc.encode(value)));
}

/** Same work for every password check, so a wrong email is not faster. */
const DUMMY_SALT = 'AAAAAAAAAAAAAAAAAAAAAA==';

function cookies(request) {
  const header = request.headers.get('cookie') ?? '';
  const out = {};
  for (const part of header.split(';')) {
    const index = part.indexOf('=');
    if (index < 0) continue;
    out[part.slice(0, index).trim()] = part.slice(index + 1).trim();
  }
  return out;
}

function sessionCookie(token, maxAge = SESSION_DAYS * 24 * 60 * 60) {
  return `${SESSION_COOKIE}=${token}; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=${maxAge}`;
}

let schemaReady = false;

async function ensureSchema(db) {
  if (schemaReady) return;
  const statements = [
    `CREATE TABLE IF NOT EXISTS accounts (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL UNIQUE,
      pass_hash TEXT NOT NULL,
      salt TEXT NOT NULL,
      recovery_hash TEXT NOT NULL,
      recovery_salt TEXT NOT NULL,
      created_at INTEGER NOT NULL
    )`,
    `CREATE TABLE IF NOT EXISTS sessions (
      token_hash TEXT PRIMARY KEY,
      account_id TEXT NOT NULL,
      expires_at INTEGER NOT NULL
    )`,
    `CREATE TABLE IF NOT EXISTS user_state (
      sub TEXT PRIMARY KEY,
      data TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    )`,
    `CREATE TABLE IF NOT EXISTS login_codes (
      email TEXT PRIMARY KEY,
      code_hash TEXT NOT NULL,
      expires_at INTEGER NOT NULL,
      sent_at INTEGER NOT NULL,
      attempts INTEGER NOT NULL
    )`,
  ];
  for (const statement of statements) await db.prepare(statement).run();
  schemaReady = true;
}

async function currentAccount(request, env) {
  const token = cookies(request)[SESSION_COOKIE];
  if (!token) return null;
  const tokenHash = await sha256(token);
  const row = await env.DB.prepare(
    'SELECT a.id, a.email, s.expires_at FROM sessions s JOIN accounts a ON a.id = s.account_id WHERE s.token_hash = ?',
  )
    .bind(tokenHash)
    .first();
  if (!row) return null;
  if (row.expires_at < Date.now()) {
    await env.DB.prepare('DELETE FROM sessions WHERE token_hash = ?').bind(tokenHash).run();
    return null;
  }
  return { id: row.id, email: row.email };
}

async function startSession(env, accountId) {
  const token = randomToken(32);
  const expiresAt = Date.now() + SESSION_DAYS * 24 * 60 * 60 * 1000;
  await env.DB.prepare('INSERT INTO sessions (token_hash, account_id, expires_at) VALUES (?, ?, ?)')
    .bind(await sha256(token), accountId, expiresAt)
    .run();
  return token;
}

const newRecoveryCode = () => randomToken(6).toUpperCase().match(/.{4}/g).join('-');

/** Six digits, easy to copy from an email on the phone. */
const newLoginCode = () => String(crypto.getRandomValues(new Uint32Array(1))[0] % 900000 + 100000);

/// Sends one plain email through Brevo. Without the key the app says so
/// instead of pretending the message left.
async function sendMail(env, { to, subject, text }) {
  const key = env.BREVO_API_KEY;
  const from = env.MAIL_FROM;
  if (!key || !from) return { ok: false, reason: 'unconfigured' };
  try {
    const response = await fetch('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: { 'api-key': key, 'content-type': 'application/json', accept: 'application/json' },
      body: JSON.stringify({
        sender: { email: from, name: env.MAIL_FROM_NAME || 'BuckMe' },
        to: [{ email: to }],
        subject,
        textContent: text,
      }),
    });
    return { ok: response.ok, reason: response.ok ? null : `provider ${response.status}` };
  } catch (_) {
    return { ok: false, reason: 'network' };
  }
}

async function readJson(request) {
  const body = await request.json().catch(() => null);
  return body && typeof body === 'object' ? body : null;
}

/** Writes must come from the site itself. */
const sameOrigin = (request, env) => request.headers.get('origin') === env.APP_ORIGIN;

async function api(request, env, url) {
  const method = request.method;
  const path = url.pathname;

  if (path === '/api/signup' && method === 'POST') {
    if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
    const body = await readJson(request);
    const email = normalizeEmail(body?.email);
    const password = typeof body?.password === 'string' ? body.password : '';
    if (!looksLikeEmail(email)) return json({ error: 'Scrivi un\u2019email valida' }, 400);
    if (password.length < 8) return json({ error: 'La password deve avere almeno 8 caratteri' }, 400);

    const existing = await env.DB.prepare('SELECT id FROM accounts WHERE email = ?').bind(email).first();
    if (existing) return json({ error: 'Questa email ha già un account: accedi' }, 409);

    const id = randomToken(8);
    const salt = toB64(randomBytes(16));
    const recoverySalt = toB64(randomBytes(16));
    const recoveryCode = newRecoveryCode();
    await env.DB.prepare(
      'INSERT INTO accounts (id, email, pass_hash, salt, recovery_hash, recovery_salt, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
    )
      .bind(
        id,
        email,
        await hashPassword(password, salt),
        salt,
        await hashPassword(recoveryCode, recoverySalt),
        recoverySalt,
        Date.now(),
      )
      .run();

    const token = await startSession(env, id);
    return json({ user: { email }, recoveryCode }, 201, { 'set-cookie': sessionCookie(token) });
  }

  if (path === '/api/signin' && method === 'POST') {
    if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
    const body = await readJson(request);
    const email = normalizeEmail(body?.email);
    const password = typeof body?.password === 'string' ? body.password : '';
    const account = await env.DB.prepare('SELECT id, email, pass_hash, salt FROM accounts WHERE email = ?')
      .bind(email)
      .first();
    const hash = await hashPassword(password, account ? account.salt : DUMMY_SALT);
    if (!account || hash !== account.pass_hash) {
      return json({ error: 'Email o password non giusti' }, 401);
    }
    const token = await startSession(env, account.id);
    return json({ user: { email: account.email } }, 200, { 'set-cookie': sessionCookie(token) });
  }

  if (path === '/api/signout' && method === 'POST') {
    if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
    const token = cookies(request)[SESSION_COOKIE];
    if (token) {
      await env.DB.prepare('DELETE FROM sessions WHERE token_hash = ?').bind(await sha256(token)).run();
    }
    return json({ ok: true }, 200, { 'set-cookie': sessionCookie('', 0) });
  }

  if (path === '/api/recover' && method === 'POST') {
    if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
    const body = await readJson(request);
    const email = normalizeEmail(body?.email);
    const code = typeof body?.recoveryCode === 'string' ? body.recoveryCode.trim().toUpperCase() : '';
    const password = typeof body?.password === 'string' ? body.password : '';
    if (password.length < 8) return json({ error: 'La password deve avere almeno 8 caratteri' }, 400);
    const account = await env.DB.prepare(
      'SELECT id, email, recovery_hash, recovery_salt FROM accounts WHERE email = ?',
    )
      .bind(email)
      .first();
    const hash = await hashPassword(code, account ? account.recovery_salt : DUMMY_SALT);
    if (!account || hash !== account.recovery_hash) {
      return json({ error: 'Email o codice di recupero non giusti' }, 401);
    }
    const salt = toB64(randomBytes(16));
    const recoverySalt = toB64(randomBytes(16));
    const recoveryCode = newRecoveryCode();
    await env.DB.prepare(
      'UPDATE accounts SET pass_hash = ?, salt = ?, recovery_hash = ?, recovery_salt = ? WHERE id = ?',
    )
      .bind(
        await hashPassword(password, salt),
        salt,
        await hashPassword(recoveryCode, recoverySalt),
        recoverySalt,
        account.id,
      )
      .run();
    const token = await startSession(env, account.id);
    return json({ user: { email: account.email }, recoveryCode }, 200, {
      'set-cookie': sessionCookie(token),
    });
  }

  if (path === '/api/code' && method === 'POST') {
    if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
    const body = await readJson(request);
    const email = normalizeEmail(body?.email);
    if (!looksLikeEmail(email)) return json({ error: 'Scrivi un\u2019email valida' }, 400);

    const now = Date.now();
    const previous = await env.DB.prepare('SELECT sent_at FROM login_codes WHERE email = ?')
      .bind(email)
      .first();
    if (previous && now - previous.sent_at < 60000) {
      return json({ error: 'Aspetta un minuto prima di chiedere un altro codice' }, 429);
    }

    const code = newLoginCode();
    await env.DB.prepare(
      'INSERT INTO login_codes (email, code_hash, expires_at, sent_at, attempts) VALUES (?, ?, ?, ?, 0) ' +
        'ON CONFLICT(email) DO UPDATE SET code_hash = excluded.code_hash, expires_at = excluded.expires_at, ' +
        'sent_at = excluded.sent_at, attempts = 0',
    )
      .bind(email, await sha256(`${email}:${code}`), now + 10 * 60 * 1000, now)
      .run();

    const mail = await sendMail(env, {
      to: email,
      subject: 'Il tuo codice BuckMe',
      text:
        `Il tuo codice per entrare in BuckMe \u00e8 ${code}.\n\n` +
        'Vale per 10 minuti. Se non hai chiesto tu il codice, ignora questo messaggio.\n',
    });
    if (!mail.ok) {
      return json(
        {
          error:
            mail.reason === 'unconfigured'
              ? 'Le email non sono ancora configurate: per ora entra con la password'
              : 'Non riesco a mandare l\u2019email, riprova tra poco',
        },
        503,
      );
    }
    return json({ ok: true });
  }

  if (path === '/api/code-verify' && method === 'POST') {
    if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
    const body = await readJson(request);
    const email = normalizeEmail(body?.email);
    const code = typeof body?.code === 'string' ? body.code.replace(/\s/g, '') : '';
    const row = await env.DB.prepare(
      'SELECT code_hash, expires_at, attempts FROM login_codes WHERE email = ?',
    )
      .bind(email)
      .first();
    if (!row || row.expires_at < Date.now() || row.attempts >= 5) {
      return json({ error: 'Codice scaduto: chiedine un altro' }, 401);
    }
    await env.DB.prepare('UPDATE login_codes SET attempts = attempts + 1 WHERE email = ?')
      .bind(email)
      .run();
    if ((await sha256(`${email}:${code}`)) !== row.code_hash) {
      return json({ error: 'Codice non giusto' }, 401);
    }

    await env.DB.prepare('DELETE FROM login_codes WHERE email = ?').bind(email).run();

    let account = await env.DB.prepare('SELECT id, email FROM accounts WHERE email = ?')
      .bind(email)
      .first();
    if (!account) {
      const id = randomToken(8);
      const salt = toB64(randomBytes(16));
      const recoverySalt = toB64(randomBytes(16));
      await env.DB.prepare(
        'INSERT INTO accounts (id, email, pass_hash, salt, recovery_hash, recovery_salt, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      )
        .bind(
          id,
          email,
          await hashPassword(randomToken(24), salt),
          salt,
          await hashPassword(randomToken(24), recoverySalt),
          recoverySalt,
          Date.now(),
        )
        .run();
      account = { id, email };
    }

    const token = await startSession(env, account.id);
    return json({ user: { email: account.email } }, 200, { 'set-cookie': sessionCookie(token) });
  }

  if (path === '/api/loan-email' && method === 'POST') {
    if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
    const account = await currentAccount(request, env);
    if (!account) return json({ error: 'signin' }, 401);
    const body = await readJson(request);
    const to = normalizeEmail(body?.to);
    const person = typeof body?.person === 'string' ? body.person.trim() : '';
    const amount = Number(body?.amount) || 0;
    const link = typeof body?.link === 'string' ? body.link.trim() : '';
    const note = typeof body?.note === 'string' ? body.note.trim() : '';
    if (!looksLikeEmail(to)) return json({ error: 'Scrivi l\u2019email giusta di chi riceve' }, 400);
    if (!link.startsWith('https://')) return json({ error: 'Link del prestito non valido' }, 400);

    const euro = new Intl.NumberFormat('it-IT').format(amount);
    const text =
      `Ciao${person ? ` ${person}` : ''},\n\n` +
      `${account.email} ti ha prestato ${euro} \u20ac su BuckMe.\n` +
      (note ? `Nota: ${note}\n` : '') +
      `\nQui trovi il prestito: ${link}\n\n` +
      'Se hai BuckMe lo vedi nel tuo profilo come somma da restituire, altrimenti ' +
      'lo apri in sola lettura.\n';

    const mail = await sendMail(env, {
      to,
      subject: `Ricevuta di prestito BuckMe: ${euro} \u20ac`,
      text,
    });
    if (!mail.ok) {
      return json(
        {
          error:
            mail.reason === 'unconfigured'
              ? 'Le email non sono ancora configurate: usa il link o la condivisione del telefono'
              : 'Non riesco a mandare l\u2019email, riprova tra poco',
        },
        503,
      );
    }
    return json({ ok: true });
  }

  if (path === '/api/state') {
    const account = await currentAccount(request, env);
    if (!account) return json({ error: 'signin' }, 401);

    if (method === 'GET') {
      const row = await env.DB.prepare('SELECT data, updated_at FROM user_state WHERE sub = ?')
        .bind(account.id)
        .first();
      let state = null;
      if (row) {
        try {
          state = JSON.parse(row.data);
        } catch (_) {
          state = null;
        }
      }
      return json({ user: { email: account.email }, state, updatedAt: row ? row.updated_at : 0 });
    }

    if (method === 'PUT') {
      if (!sameOrigin(request, env)) return new Response(null, { status: 403 });
      const body = await readJson(request);
      if (!body || typeof body.state !== 'object' || body.state === null) {
        return json({ error: 'bad request' }, 400);
      }
      const now = Date.now();
      await env.DB.prepare(
        'INSERT INTO user_state (sub, data, updated_at) VALUES (?, ?, ?) ' +
          'ON CONFLICT(sub) DO UPDATE SET data = excluded.data, updated_at = excluded.updated_at',
      )
        .bind(account.id, JSON.stringify(body.state), now)
        .run();
      return json({ ok: true, updatedAt: now });
    }

    return new Response(null, { status: 405 });
  }

  return null;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname.startsWith('/api/')) {
      await ensureSchema(env.DB);
      const answer = await api(request, env, url);
      return answer ?? new Response(null, { status: 404 });
    }

    const response = await env.ASSETS.fetch(request);
    const isShell = url.pathname === '/' || url.pathname.endsWith('.html');
    const isPass = url.pathname.toLowerCase().endsWith('.pkpass');
    if (!isShell && !isPass) return response;
    const headers = new Headers(response.headers);
    if (isPass) {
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
  },
};
