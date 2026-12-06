// Groundset Warteliste: liefert die Seite aus und speichert Eintragungen
// in KV (WARTELISTE). Schlüssel = E-Mail in Kleinbuchstaben, damit
// niemand doppelt auf der Liste steht. Siehe vault Umsetzung/Warteliste.md.
const MAIL = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,24}$/;

const antwort = (status, daten) =>
  new Response(JSON.stringify(daten), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
  });

async function eintragen(request, env) {
  if (request.method !== 'POST') return antwort(405, { ok: false });
  const herkunft = request.headers.get('origin');
  if (herkunft && new URL(herkunft).host !== new URL(request.url).host) return antwort(403, { ok: false });
  let daten;
  try {
    daten = await request.json();
  } catch {
    return antwort(400, { ok: false });
  }
  const email = String(daten?.email ?? '').trim().toLowerCase();
  if (!MAIL.test(email) || daten?.zustimmung !== true) return antwort(400, { ok: false });
  const quelle = String(daten?.quelle ?? '').replace(/[^a-z0-9_-]/gi, '').slice(0, 30);
  const key = 'mail:' + email;
  if (!(await env.WARTELISTE.get(key))) {
    await env.WARTELISTE.put(key, JSON.stringify({ zeit: new Date().toISOString(), zustimmung: true, quelle }));
  }
  return antwort(200, { ok: true });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === '/api/eintragen') return eintragen(request, env);
    if (url.pathname === '/impressum') url.pathname = '/impressum.html';
    if (url.pathname === '/datenschutz') url.pathname = '/datenschutz.html';
    return env.ASSETS.fetch(new Request(url, request));
  },
};
