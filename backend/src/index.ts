// Groundset coach: receives the app's texts, asks Claude and returns the
// answer. The Anthropic key lives only here as a Worker secret, never in
// the app.
import Anthropic from "@anthropic-ai/sdk";
import {
  COACH_STYLE,
  checkInPrompt,
  feedPrompt,
  onboardingPrompt,
  wertePrompt,
  musterPrompt,
  type BisherMuster,
  fokusPrompt,
  stichpunktePrompt,
  durchgezogenPrompt,
  warumPrompt,
  wochePrompt,
  tagesformPrompt,
  vorschlagPrompt,
  stagnationPrompt,
  balancePrompt,
  formPrompt,
  verlaufPrompt,
  zusammenhangPrompt,
  heisshungerPrompt,
  tellerPrompt,
  fotoArtPrompt,
  kuehlschrankPrompt,
  rettungPrompt,
  gewichtPrompt,
  morgenPrompt,
  energiePrompt,
  schlafMusterPrompt,
  tagesablaufPrompt,
  steinSchrittPrompt,
  danachPrompt,
  ausredePrompt,
  sorgenPrompt,
  kopfFreiPrompt,
  leitsatzPrompt,
  briefPrompt,
  businessPrompt,
  persoenlichPrompt,
  schnellPrompt,
  type LetzterFokus,
  type CheckIn,
  type Profile,
} from "./prompts";

export interface Env {
  ANTHROPIC_API_KEY: string;
  /// Shared with the app; keeps random callers from spending the credit.
  APP_TOKEN: string;
  /// Beta feedback, one key per message (fb:<time>:<random>).
  FEEDBACK?: KVNamespace;
  /// Requests per device (IP) per minute, see wrangler.toml.
  COACH_LIMIT?: { limit(o: { key: string }): Promise<{ success: boolean }> };
}

// Chosen with Phillip on 2026-10-14: cheapest model for the test phase.
const MODEL = "claude-haiku-5-5";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "content-type, x-app-token",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", ...CORS },
  });

async function ask(env: Env, prompt: string, bilder: string[] = []): Promise<string> {
  const client = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY });
  const response = await client.messages.create({
    model: MODEL,
    max_tokens: 4000,
    system: COACH_STYLE,
    messages: [
      {
        role: "user",
        content: bilder.length
          ? [
              ...bilder.map((data) => ({
                type: "image" as const,
                source: { type: "base64" as const, media_type: "image/jpeg" as const, data },
              })),
              { type: "text" as const, text: prompt },
            ]
          : prompt,
      },
    ],
  });
  if (response.stop_reason === "refusal") return "";
  return response.content
    .flatMap((b) => (b.type === "text" ? [b.text] : []))
    .join("")
    .trim();
}

const AREAS = ["training", "ernaehrung", "schlaf", "produktiv", "persoenlich", "mindset"] as const;

/// Keeps only well-formed scores 1-10 and short reasons from the model's JSON.
export function parseWerte(raw: string): Record<string, { wert: number; grund: string }> {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  if (start < 0 || end <= start) return {};
  let data: Record<string, unknown>;
  try {
    data = JSON.parse(raw.slice(start, end + 1));
  } catch {
    return {};
  }
  const out: Record<string, { wert: number; grund: string }> = {};
  for (const a of AREAS) {
    const v = data[a] as { wert?: unknown; grund?: unknown } | undefined;
    const wert = Math.round(Number(v?.wert));
    if (!Number.isFinite(wert) || wert < 1 || wert > 10) continue;
    out[a] = { wert, grund: typeof v?.grund === "string" ? v.grund.trim().slice(0, 300) : "" };
  }
  return out;
}

const LABELS = ["Training", "Ernährung", "Schlaf", "Mindset"];

/// One pattern with text and step, or null when the model saw nothing clear.
export function parseMuster(
  raw: string,
): { text: string; kurz: string; schritt: string; von: string; nach: string } | null {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  if (start < 0 || end <= start) return null;
  try {
    const m = (JSON.parse(raw.slice(start, end + 1)) as { muster?: unknown }).muster as
      | Record<string, unknown>
      | null
      | undefined;
    if (!m) return null;
    const text = typeof m.text === "string" ? m.text.trim().slice(0, 300) : "";
    const schritt = typeof m.schritt === "string" ? m.schritt.trim().slice(0, 300) : "";
    const kurz = typeof m.kurz === "string" ? m.kurz.trim().slice(0, 120) : "";
    if (!text || !schritt) return null;
    const area = (v: unknown) => (typeof v === "string" && LABELS.includes(v.trim()) ? v.trim() : "");
    return { text, kurz, schritt, von: area(m.von), nach: area(m.nach) };
  } catch {
    return null;
  }
}

type FokusVorschlag = { text: string; warum: string; behalten: boolean };

/// Up to 3 suggestions; with an old focus exactly one keeps its text.
export function parseFokus(
  raw: string,
  letzter: string,
): { rueckblick: string | null; bremse: string | null; vorschlaege: FokusVorschlag[] } {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  let data: Record<string, unknown> = {};
  if (start >= 0 && end > start) {
    try {
      data = JSON.parse(raw.slice(start, end + 1));
    } catch {
      data = {};
    }
  }
  const str = (v: unknown, max: number) =>
    typeof v === "string" ? v.trim().slice(0, max) : "";
  const satz = (s: string) => (s && !/[.!?]$/.test(s) ? `${s}.` : s);
  const list = Array.isArray(data.vorschlaege) ? data.vorschlaege : [];
  let out: FokusVorschlag[] = [];
  for (const v of list) {
    const o = (v ?? {}) as Record<string, unknown>;
    const text = str(o.text, 120).replace(/\.$/, "");
    if (!text) continue;
    out.push({ text, warum: satz(str(o.warum, 200)), behalten: o.behalten === true });
  }
  if (letzter) {
    const keep = out.find((v) => v.behalten) ?? out.find((v) => v.text === letzter);
    out = out
      .filter((v) => v !== keep && v.text !== letzter)
      .map((v) => ({ ...v, behalten: false }));
    // Reality Check: the one change first, then keeping the old focus.
    out = [...out.slice(0, 1), { text: letzter, warum: keep?.warum ?? "", behalten: true }, ...out.slice(1)];
  } else {
    out = out.map((v) => ({ ...v, behalten: false }));
  }
  const rueckblick = letzter ? satz(str(data.rueckblick, 300)) : "";
  const bremse = letzter ? satz(str(data.bremse, 400)) : "";
  return { rueckblick: rueckblick || null, bremse: bremse || null, vorschlaege: out.slice(0, 3) };
}

/// 2 to 4 short points, or an empty list.
export function parsePunkte(raw: string): string[] {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  if (start < 0 || end <= start) return [];
  try {
    const list = (JSON.parse(raw.slice(start, end + 1)) as { punkte?: unknown }).punkte;
    if (!Array.isArray(list)) return [];
    return list
      .filter((p): p is string => typeof p === "string" && p.trim() !== "")
      .map((p) => p.trim().replace(/^[-•*]\s*/, "").slice(0, 160))
      .slice(0, 4);
  } catch {
    return [];
  }
}

/// The coach's sentence for "Dein Warum", or null on a normal day.
export function parseText(raw: string): string | null {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  if (start < 0 || end <= start) return null;
  try {
    const t = (JSON.parse(raw.slice(start, end + 1)) as { text?: unknown }).text;
    return typeof t === "string" && t.trim() ? t.trim().slice(0, 420) : null;
  } catch {
    return null;
  }
}

export function parseSatz(raw: string): string | null {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  if (start < 0 || end <= start) return null;
  try {
    const s = (JSON.parse(raw.slice(start, end + 1)) as { satz?: unknown }).satz;
    return typeof s === "string" && s.trim() ? s.trim().slice(0, 220) : null;
  } catch {
    return null;
  }
}

/// One short entry, or null.
export function parseEintrag(raw: string): string | null {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  if (start < 0 || end <= start) return null;
  try {
    const e = (JSON.parse(raw.slice(start, end + 1)) as { eintrag?: unknown }).eintrag;
    return typeof e === "string" && e.trim() ? e.trim().slice(0, 200) : null;
  } catch {
    return null;
  }
}

/// The first JSON object in the model's answer, or {}.
export function parseObjekt(raw: string): Record<string, unknown> {
  const start = raw.indexOf("{");
  const end = raw.lastIndexOf("}");
  if (start < 0 || end <= start) return {};
  try {
    const d = JSON.parse(raw.slice(start, end + 1));
    return d && typeof d === "object" ? (d as Record<string, unknown>) : {};
  } catch {
    return {};
  }
}

const text = (v: unknown, max = 400): string | null =>
  typeof v === "string" && v.trim() ? v.trim().slice(0, max) : null;
/// Cut at a word, never in the middle of one.
const kurz = (v: unknown, max: number): string | null => {
  const t = text(v, 1000);
  if (!t || t.length <= max) return t;
  const cut = t.slice(0, max);
  return cut.slice(0, cut.lastIndexOf(" ") > 0 ? cut.lastIndexOf(" ") : max).replace(/[,;:.\s]+$/, "");
};
const zahl = (v: unknown): number | null =>
  typeof v === "number" && Number.isFinite(v) && v >= 0 && v < 1000 ? v : null;

/// Training logging: one route, the part in "art" (vault Umsetzung/Training eintragen.md).
function gericht(v: unknown): Record<string, unknown> | null {
  const g = (v ?? {}) as Record<string, unknown>;
  const name = text(g.name, 80);
  if (!name) return null;
  const gruppen = ["Eiweiß", "Gemüse", "Obst", "Kühlregal", "Vorrat", "Sonstiges"];
  const zutaten = (Array.isArray(g.zutaten) ? g.zutaten : [])
    .map((z) => {
      const x = (z ?? {}) as Record<string, unknown>;
      const n = text(x.name, 60);
      if (!n) return null;
      const gr = String(x.gruppe ?? "");
      return { name: n, menge: zahl(x.menge), einheit: text(x.einheit, 12) ?? "", gruppe: gruppen.includes(gr) ? gr : "Sonstiges" };
    })
    .filter(Boolean)
    .slice(0, 10);
  const schritte = (Array.isArray(g.schritte) ? g.schritte : []).map((s) => text(s, 200)).filter(Boolean).slice(0, 6);
  const art = ["Frühstück", "Hauptmahlzeit", "Snack"].includes(String(g.art)) ? String(g.art) : "Hauptmahlzeit";
  return { name, art, dauer: zahl(g.dauer), gegen: kurz(g.gegen, 60), warum: text(g.warum, 300), zutaten, schritte };
}

export async function ernaehrung(env: Env, body: Record<string, unknown>, profile: Profile): Promise<unknown> {
  const recent = Array.isArray(body.recent) ? (body.recent as CheckIn[]) : [];
  const bild = (v: unknown) => (typeof v === "string" && v.length > 100 && v.length < 600000 ? [v] : []);
  switch (body.art) {
    case "zusammenhang":
      return {
        satz: text(
          parseObjekt(await ask(env, zusammenhangPrompt(profile, recent, String(body.heisshunger ?? ""), String(body.schlaf ?? "")))).satz,
          300,
        ),
      };
    case "heisshunger":
      return {
        schritt: text(
          parseObjekt(
            await ask(env, heisshungerPrompt(profile, String(body.grund ?? ""), String(body.uhrzeit ?? ""), String(body.kontext ?? ""))),
          ).schritt,
          400,
        ),
      };
    case "teller": {
      const b = bild(body.bild);
      if (!b.length) return null;
      const d = parseObjekt(await ask(env, tellerPrompt(profile, String(body.mahlzeit ?? "")), b));
      const stufe = (v: unknown) => Math.max(0, Math.min(3, Math.round(zahl(v) ?? 0)));
      return {
        eiweiss: stufe(d.eiweiss),
        gemuese: stufe(d.gemuese),
        groesse: stufe(d.groesse),
        eiweiss_text: text(d.eiweiss_text, 200),
        gemuese_text: text(d.gemuese_text, 200),
        groesse_text: text(d.groesse_text, 200),
        tipp: text(d.tipp, 300),
      };
    }
    case "foto_art": {
      const b = bild(body.bild);
      if (!b.length) return null;
      const d = parseObjekt(await ask(env, fotoArtPrompt(), b));
      return { art: d.art === "teller" || d.art === "kuehlschrank" ? d.art : null };
    }
    case "kuehlschrank": {
      const zutaten = Array.isArray(body.zutaten) ? body.zutaten.map((z) => text(z, 60)).filter(Boolean).join(", ") : "";
      const b = zutaten ? [] : bild(body.bild);
      if (!zutaten && !b.length) return null;
      const d = parseObjekt(await ask(env, kuehlschrankPrompt(profile, String(body.kontext ?? ""), zutaten), b));
      const gesehen = zutaten
        ? (body.zutaten as unknown[]).map((z) => text(z, 60)).filter(Boolean)
        : (Array.isArray(d.zutaten) ? d.zutaten : []).map((z) => text(z, 60)).filter(Boolean).slice(0, 10);
      return { zutaten: gesehen, gericht: gericht(d.gericht) };
    }
    case "rettung": {
      const anzahl = Math.max(1, Math.min(3, zahl(body.anzahl) ?? 3));
      const d = parseObjekt(await ask(env, rettungPrompt(profile, String(body.muster ?? ""), String(body.vorhanden ?? ""), anzahl)));
      return { gerichte: (Array.isArray(d.gerichte) ? d.gerichte : []).map(gericht).filter(Boolean).slice(0, anzahl) };
    }
    case "gewicht": {
      const kcal = zahl(body.kcal) ?? 0;
      const d = parseObjekt(
        await ask(env, gewichtPrompt(profile, String(body.verlauf ?? ""), kcal, String(body.grund ?? ""), String(body.kontext ?? ""))),
      );
      const roh = typeof d.kcal_neu === "number" && Number.isFinite(d.kcal_neu) ? d.kcal_neu : null;
      // A small number is the change, not the new target.
      let neu = roh === null ? null : Math.abs(roh) <= 600 ? kcal + roh : roh;
      if (neu !== null && kcal > 0) neu = Math.round(Math.max(kcal - 300, Math.min(kcal + 300, neu)) / 50) * 50;
      return { sicht: text(d.sicht, 600), vorschlag: text(d.vorschlag, 300), kcal_neu: neu };
    }
    default:
      return null;
  }
}

/// Mindset: one route, the part in "art" (vault Umsetzung/Mindset komplett.md).
export async function mindset(env: Env, body: Record<string, unknown>, profile: Profile): Promise<unknown> {
  const kontext = String(body.kontext ?? "");
  switch (body.art) {
    case "schritt": {
      const titel = String(body.titel ?? "").trim();
      if (!titel) return null;
      const eigener = typeof body.eigener === "string" && body.eigener.trim() ? body.eigener.trim() : null;
      const d = parseObjekt(await ask(env, steinSchrittPrompt(profile, titel, eigener, kontext)));
      return { schritt: text(d.schritt, 200), satz: text(d.satz, 300), passt: eigener !== null && d.passt === true };
    }
    case "danach": {
      const titel = String(body.titel ?? "").trim();
      if (!titel) return null;
      const d = parseObjekt(await ask(env, danachPrompt(profile, titel, kontext)));
      const punkte = (Array.isArray(d.punkte) ? d.punkte : []).map((x) => text(x, 120)).filter(Boolean).slice(0, 3);
      return { punkte };
    }
    case "ausrede": {
      const ausrede = String(body.ausrede ?? "").trim();
      if (!ausrede) return null;
      return { plan: text(parseObjekt(await ask(env, ausredePrompt(profile, ausrede, kontext))).plan, 400) };
    }
    case "sorgen": {
      const t = String(body.text ?? "").trim();
      if (!t) return null;
      const d = parseObjekt(await ask(env, sorgenPrompt(profile, t, kontext)));
      const sorgen = (Array.isArray(d.sorgen) ? d.sorgen : [])
        .map((x) => {
          const o = (x ?? {}) as Record<string, unknown>;
          const sorge = text(o.sorge, 200);
          const aendern = text(o.aendern, 300);
          return sorge && aendern ? { sorge, aendern, nicht: text(o.nicht, 300) ?? "" } : null;
        })
        .filter(Boolean)
        .slice(0, 4);
      return { sorgen, satz: text(d.satz, 300) };
    }
    case "kopffrei": {
      const t = String(body.text ?? "").trim();
      if (!t) return null;
      const d = parseObjekt(await ask(env, kopfFreiPrompt(profile, t, kontext)));
      const krise = d.krise === true;
      return {
        liegt: text(d.liegt, 200),
        nicht: text(d.nicht, 200),
        abstand: text(d.abstand, 300),
        schritt: krise ? null : text(d.schritt, 120),
        krise,
      };
    }
    case "leitsatz": {
      const antworten = (Array.isArray(body.antworten) ? body.antworten : [])
        .map((x) => {
          const o = (x ?? {}) as Record<string, unknown>;
          return { frage: String(o.frage ?? ""), antwort: String(o.antwort ?? "") };
        })
        .filter((x) => x.antwort.trim())
        .slice(0, 20);
      if (!antworten.length) return null;
      return { leitsatz: text(parseObjekt(await ask(env, leitsatzPrompt(profile, antworten))).leitsatz, 240) };
    }
    case "brief": {
      const b = String(body.brief ?? "").trim();
      if (!b) return null;
      const d = parseObjekt(await ask(env, briefPrompt(profile, b, String(body.geschrieben ?? ""), kontext)));
      return { satz: text(d.satz, 500) };
    }
    default:
      return null;
  }
}

/// Business & Beruf: one route, the part in "art".
export async function business(env: Env, body: Record<string, unknown>, profile: Profile): Promise<unknown> {
  const art = String(body.art ?? "");
  const prompt = businessPrompt(profile, art, body);
  if (prompt === null) return null;
  const d = parseObjekt(await ask(env, prompt));
  const tipps = (v: unknown, n: number) =>
    (Array.isArray(v) ? v : [])
      .map((x) => {
        const o = (x ?? {}) as Record<string, unknown>;
        const titel = text(o.titel, 120);
        return titel ? { titel, text: text(o.text, 300) ?? "" } : null;
      })
      .filter(Boolean)
      .slice(0, n);
  const liste = (v: unknown, n: number, max = 160) =>
    (Array.isArray(v) ? v : []).map((x) => text(x, max)).filter(Boolean).slice(0, n);
  switch (art) {
    case "hebel":
      return { hebel: text(d.hebel, 160), punkte: liste(d.punkte, 5), tipps: tipps(d.tipps, 3) };
    case "tipps":
      return { tipps: tipps(d.tipps, 3) };
    case "euro": {
      const preis = typeof d.preis === "number" && d.preis > 0 ? Math.round(d.preis) : null;
      return { angebot: text(d.angebot, 200), preis };
    }
    case "lohnt":
      return { antwort: text(d.antwort, 500) };
    case "sparen":
      return { tipps: tipps(d.tipps, 3), satz: text(d.satz, 300) };
    case "stunde":
      return { satz: text(d.satz, 400) };
    case "ausarbeiten":
      return { ziel: text(d.ziel, 200), schritte: liste(d.schritte, 8) };
    case "pruefen":
      return { fragen: liste(d.fragen, 5) };
    case "urteil": {
      const reife = typeof d.reife === "number" ? Math.max(0, Math.min(100, Math.round(d.reife))) : null;
      return { reife, satz: text(d.satz, 400) };
    }
    case "gespraech":
      return {
        schritte: tipps(d.schritte, 5),
        einwaende: (Array.isArray(d.einwaende) ? d.einwaende : [])
          .map((x) => {
            const o = (x ?? {}) as Record<string, unknown>;
            const sagt = text(o.sagt, 160);
            const antwort = text(o.antwort, 300);
            return sagt && antwort ? { sagt, antwort } : null;
          })
          .filter(Boolean)
          .slice(0, 3),
      };
    case "meilensteine":
      return { vorschlaege: liste(d.vorschlaege, 3, 80) };
    case "skill":
      return { stufen: tipps(d.stufen, 7) };
    default:
      return null;
  }
}

/// Persönlichkeit: one route, the part in "art". Look, Stil, Haltung and
/// Frisur may carry a photo.
export async function persoenlich(env: Env, body: Record<string, unknown>, profile: Profile): Promise<unknown> {
  const art = String(body.art ?? "");
  const bild = typeof body.bild === "string" && body.bild.length > 100 ? body.bild : null;
  if (["look", "stil", "haltung"].includes(art) && !bild) return null;
  const prompt = persoenlichPrompt(profile, art, body);
  if (prompt === null) return null;
  const d = parseObjekt(await ask(env, prompt, bild ? [bild] : []));
  const tipps = (v: unknown, n: number) =>
    (Array.isArray(v) ? v : [])
      .map((x) => {
        const o = (x ?? {}) as Record<string, unknown>;
        const titel = text(o.titel, 120);
        return titel ? { titel, text: text(o.text, 300) ?? "" } : null;
      })
      .filter(Boolean)
      .slice(0, n);
  const quiz = (v: unknown) => {
    const o = (v ?? {}) as Record<string, unknown>;
    const frage = text(o.frage, 200);
    const antworten = (Array.isArray(o.antworten) ? o.antworten : []).map((x) => text(x, 120)).filter(Boolean).slice(0, 4);
    const richtig = typeof o.richtig === "number" ? Math.round(o.richtig) : -1;
    return frage && antworten.length >= 2 && richtig >= 0 && richtig < antworten.length ? { frage, antworten, richtig } : null;
  };
  switch (art) {
    case "look":
      return { titel: text(d.titel, 80), hebel: tipps(d.hebel, 3) };
    case "stil":
      return {
        titel: text(d.titel, 80),
        passt: text(d.passt, 300),
        aendern: text(d.aendern, 300),
        farben: (Array.isArray(d.farben) ? d.farben : []).filter((f) => typeof f === "string" && /^#[0-9a-fA-F]{6}$/.test(f)).slice(0, 6),
      };
    case "haltung":
      return { befund: text(d.befund, 200), uebungen: tipps(d.uebungen, 3) };
    case "haut":
      return { phasen: tipps(d.phasen, 4) };
    case "frisur": {
      const wochen = typeof d.wochen === "number" ? Math.max(2, Math.min(12, Math.round(d.wochen))) : 4;
      return { empfehlung: text(d.empfehlung, 120), friseur: text(d.friseur, 500), styling: text(d.styling, 300), wochen };
    }
    case "kurs":
      return { lektionen: (Array.isArray(d.lektionen) ? d.lektionen : []).map((x) => text(x, 80)).filter(Boolean).slice(0, 12) };
    case "lektion": {
      const q = quiz(d);
      return q ? { text: text(d.text, 700), ...q } : null;
    }
    case "quiz":
      return { fragen: (Array.isArray(d.fragen) ? d.fragen : []).map(quiz).filter(Boolean).slice(0, 3) };
    case "umsetzen":
      return { schritt: text(d.schritt, 200) };
    default:
      return null;
  }
}

/// Schlaf & Energie: one route, the part in "art".
export async function schlaf(env: Env, body: Record<string, unknown>, profile: Profile): Promise<unknown> {
  const kontext = String(body.kontext ?? "");
  switch (body.art) {
    case "morgen":
      return { satz: text(parseObjekt(await ask(env, morgenPrompt(profile, kontext))).satz, 400) };
    case "energie":
      return { satz: text(parseObjekt(await ask(env, energiePrompt(profile, kontext))).satz, 400) };
    case "muster": {
      const d = parseObjekt(await ask(env, schlafMusterPrompt(profile, kontext)));
      const muster = (Array.isArray(d.muster) ? d.muster : [])
        .map((m) => {
          const x = (m ?? {}) as Record<string, unknown>;
          const t = text(x.text, 200);
          return t ? { text: t, gut: x.gut === true, beleg: kurz(x.beleg, 30) } : null;
        })
        .filter(Boolean)
        .slice(0, 5);
      const b = (d.beste_zeit ?? null) as Record<string, unknown> | null;
      const typ = b ? kurz(b.typ, 30) : null;
      const bt = b ? text(b.text, 300) : null;
      return { muster, beste_zeit: typ && bt ? { typ, text: bt } : null };
    }
    case "tag": {
      const d = parseObjekt(await ask(env, tagesablaufPrompt(profile, kontext)));
      const punkte = (Array.isArray(d.punkte) ? d.punkte : [])
        .map((p) => {
          const x = (p ?? {}) as Record<string, unknown>;
          const zeit = typeof x.zeit === "string" && /^\d{1,2}:\d{2}$/.test(x.zeit.trim()) ? x.zeit.trim() : null;
          const was = kurz(x.was, 80);
          return zeit && was ? { zeit, was, warum: text(x.warum, 200), neu: x.neu === true } : null;
        })
        .filter(Boolean)
        .slice(0, 14);
      return { satz: text(d.satz, 300), punkte };
    }
    default:
      return null;
  }
}

export async function training(env: Env, body: Record<string, unknown>, profile: Profile): Promise<unknown> {
  const recent = Array.isArray(body.recent) ? (body.recent as CheckIn[]) : [];
  switch (body.art) {
    case "tagesform": {
      const d = parseObjekt(
        await ask(env, tagesformPrompt(profile, (body.today ?? null) as CheckIn | null, recent, String(body.einheit ?? ""))),
      );
      const a = d.anpassung as Record<string, unknown> | null | undefined;
      const anpassung =
        a && text(a.uebung, 80) && text(a.grund, 200) && (zahl(a.saetze) !== null || zahl(a.wdh) !== null)
          ? { uebung: text(a.uebung, 80), saetze: zahl(a.saetze), wdh: zahl(a.wdh), grund: text(a.grund, 200) }
          : null;
      return { satz: text(d.satz, 300), anpassung };
    }
    case "vorschlag": {
      const d = parseObjekt(
        await ask(env, vorschlagPrompt(profile, String(body.uebung ?? ""), String(body.heute ?? ""), String(body.vorschlag ?? ""))),
      );
      return { antwort: text(d.antwort, 300), ok: d.ok !== false, wert: zahl(d.wert), wdh: zahl(d.wdh) };
    }
    case "stagnation": {
      const d = parseObjekt(
        await ask(
          env,
          stagnationPrompt(
            profile,
            String(body.uebung ?? ""),
            String(body.plan ?? ""),
            String(body.verlauf ?? ""),
            String(body.grund ?? ""),
            String(body.tag ?? ""),
            recent,
          ),
        ),
      );
      const a = d.aenderung as Record<string, unknown> | null | undefined;
      return {
        sicht: text(d.sicht, 600),
        vorschlag: text(d.vorschlag, 300),
        aenderung: a
          ? { saetze: zahl(a.saetze), wdh_von: zahl(a.wdh_von), wdh_bis: zahl(a.wdh_bis), wert: zahl(a.wert), zuerst: a.zuerst === true }
          : null,
      };
    }
    case "balance":
      return { satz: text(parseObjekt(await ask(env, balancePrompt(profile, String(body.woche ?? "")))).satz, 300) };
    case "form": {
      const bilder = (Array.isArray(body.bilder) ? body.bilder : [])
        .filter((b): b is string => typeof b === "string" && b.length > 100 && b.length < 400000)
        .slice(0, 4);
      if (!bilder.length) return { gut: [], besser: [], vergleich: null };
      const d = parseObjekt(
        await ask(env, formPrompt(String(body.uebung ?? ""), String(body.satz ?? ""), text(body.frueher, 800)), bilder),
      );
      const liste = (v: unknown) => (Array.isArray(v) ? v : []);
      return {
        gut: liste(d.gut).map((g) => text(g, 200)).filter(Boolean).slice(0, 3),
        besser: liste(d.besser)
          .map((b) => {
            const x = (b ?? {}) as Record<string, unknown>;
            const bild = zahl(x.bild);
            return { text: text(x.text, 300), bild: bild && bild >= 1 && bild <= 4 ? Math.round(bild) : null };
          })
          .filter((b) => b.text)
          .slice(0, 3),
        vergleich: text(d.vergleich, 300),
      };
    }
    case "verlauf":
      return {
        satz: text(
          parseObjekt(await ask(env, verlaufPrompt(profile, String(body.uebung ?? ""), String(body.verlauf ?? ""), recent))).satz,
          300,
        ),
      };
    default:
      return null;
  }
}

const SCHNELL_ARTEN = ["mahlzeit", "training", "termin", "gewicht", "schlaf", "supplement", "durchgezogen", "notiz"];
const SCHNELL_BEREICHE = ["training", "ernaehrung", "schlaf", "mindset", "produktiv", "persoenlich"];

/// Keeps only well-formed Schnell-Eintrag entries (max 8).
export function parseSchnell(raw: string): { satz: string | null; eintraege: Record<string, unknown>[] } {
  const d = parseObjekt(raw);
  const liste = Array.isArray(d.eintraege) ? d.eintraege : [];
  const eintraege = liste
    .map((v) => {
      const e = (v ?? {}) as Record<string, unknown>;
      const art = String(e.art ?? "");
      const titel = kurz(e.titel, 80);
      if (!SCHNELL_ARTEN.includes(art) || !titel) return null;
      const out: Record<string, unknown> = { art, titel, detail: kurz(e.detail, 120) ?? "" };
      if (e.unsicher === true && text(e.frage, 120)) {
        out.unsicher = true;
        out.frage = text(e.frage, 120);
      }
      switch (art) {
        case "mahlzeit":
          out.mahlzeit = ["fruehstueck", "mittag", "abend", "snack"].includes(String(e.mahlzeit)) ? e.mahlzeit : "snack";
          break;
        case "training":
          out.uebung = text(e.uebung, 80) ?? "";
          out.kg = zahl(e.kg);
          out.wdh = zahl(e.wdh);
          out.saetze = Math.min(Math.max(Math.round(zahl(e.saetze) ?? 1), 1), 10);
          out.fertig = e.fertig === true;
          if (!out.uebung && !out.fertig) return null;
          break;
        case "termin": {
          const t = text(e.text, 80);
          if (!t) return null;
          out.text = t;
          out.tag = Math.min(Math.max(Math.round(zahl(e.tag) ?? 0), 0), 6);
          out.zeit = typeof e.zeit === "string" && /^([01]\d|2[0-3]):[0-5]\d$/.test(e.zeit) ? e.zeit : null;
          break;
        }
        case "gewicht": {
          const kg = zahl(e.kg);
          if (kg === null || kg < 25 || kg > 350) return null;
          out.kg = kg;
          break;
        }
        case "schlaf": {
          const h = zahl(e.stunden);
          if (h === null || h <= 0 || h > 16) return null;
          out.stunden = h;
          break;
        }
        case "supplement":
          out.name = text(e.name, 60);
          if (!out.name) return null;
          break;
        case "durchgezogen":
          out.text = text(e.text, 160) ?? titel;
          break;
        case "notiz":
          out.bereich = SCHNELL_BEREICHE.includes(String(e.bereich)) ? e.bereich : "mindset";
          break;
      }
      return out;
    })
    .filter((e): e is Record<string, unknown> => e !== null)
    .slice(0, 8);
  return { satz: kurz(d.satz, 160), eintraege };
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === "OPTIONS") return new Response(null, { headers: CORS });
    if (request.method !== "POST") return json({ error: "method" }, 405);
    if (!env.APP_TOKEN || request.headers.get("x-app-token") !== env.APP_TOKEN) {
      return json({ error: "unauthorized" }, 401);
    }
    if (env.COACH_LIMIT) {
      const key = request.headers.get("cf-connecting-ip") ?? "unbekannt";
      const { success } = await env.COACH_LIMIT.limit({ key });
      if (!success) return json({ error: "zu viele Anfragen" }, 429);
    }

    let body: Record<string, unknown>;
    try {
      body = (await request.json()) as Record<string, unknown>;
    } catch {
      return json({ error: "bad json" }, 400);
    }
    const profile = (body.profile ?? {}) as Profile;

    if (new URL(request.url).pathname === "/feedback") {
      const text = typeof body.text === "string" ? body.text.trim().slice(0, 4000) : "";
      if (!text || !env.FEEDBACK) return json({ error: "empty" }, 400);
      const eintrag = {
        zeit: new Date().toISOString(),
        text,
        name: typeof body.name === "string" ? body.name.slice(0, 60) : "",
        geraet: typeof body.geraet === "string" ? body.geraet.slice(0, 30) : "",
        build: typeof body.build === "number" ? body.build : 0,
      };
      await env.FEEDBACK.put(`fb:${eintrag.zeit}:${crypto.randomUUID().slice(0, 8)}`, JSON.stringify(eintrag));
      return json({ ok: true });
    }

    let prompt: string;
    switch (new URL(request.url).pathname) {
      case "/onboarding":
        prompt = onboardingPrompt(profile);
        break;
      case "/checkin":
        prompt = checkInPrompt(
          profile,
          (body.today ?? {}) as CheckIn,
          Array.isArray(body.recent) ? (body.recent as CheckIn[]) : [],
        );
        break;
      case "/werte": {
        const today = (body.today ?? {}) as CheckIn;
        const recent = Array.isArray(body.recent) ? (body.recent as CheckIn[]) : [];
        try {
          return json({ werte: parseWerte(await ask(env, wertePrompt(profile, today, recent))) });
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/muster": {
        const checkins = Array.isArray(body.checkins) ? (body.checkins as CheckIn[]) : [];
        const bisher = Array.isArray(body.bisher) ? (body.bisher as BisherMuster[]) : [];
        if (checkins.length < 5) return json({ muster: null });
        try {
          return json({ muster: parseMuster(await ask(env, musterPrompt(profile, checkins, bisher))) });
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/fokus": {
        const checkins = Array.isArray(body.checkins) ? (body.checkins as CheckIn[]) : [];
        const muster = Array.isArray(body.muster)
          ? (body.muster as unknown[]).filter((m): m is string => typeof m === "string")
          : [];
        const l = (body.letzter ?? null) as LetzterFokus | null;
        const letzter = l && typeof l.text === "string" && l.text.trim() ? l : null;
        try {
          const raw = await ask(env, fokusPrompt(profile, checkins, muster, letzter));
          const res = parseFokus(raw, letzter ? String(letzter.text).trim().slice(0, 120) : "");
          if (res.vorschlaege.length < 2) return json({ error: "coach unavailable" }, 502);
          return json(res);
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/stichpunkte": {
        const text = typeof body.text === "string" ? body.text.trim() : "";
        if (!text) return json({ punkte: [] });
        try {
          const punkte = parsePunkte(await ask(env, stichpunktePrompt(text)));
          if (punkte.length < 2) return json({ error: "coach unavailable" }, 502);
          return json({ punkte });
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/durchgezogen": {
        const today = (body.today ?? {}) as CheckIn;
        const f = (body.fokus ?? null) as { text?: string; geschafft?: boolean } | null;
        const bisher = Array.isArray(body.bisher)
          ? (body.bisher as unknown[]).filter((t): t is string => typeof t === "string")
          : [];
        try {
          return json({ eintrag: parseEintrag(await ask(env, durchgezogenPrompt(profile, today, f, bisher))) });
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/warum": {
        const today = (body.today ?? {}) as CheckIn;
        const recent = Array.isArray(body.recent) ? (body.recent as CheckIn[]) : [];
        if (!String(profile.motivation ?? "").trim()) return json({ satz: null });
        try {
          return json({ satz: parseSatz(await ask(env, warumPrompt(profile, today, recent))) });
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/woche": {
        const woche = Array.isArray(body.woche) ? (body.woche as CheckIn[]) : [];
        const muster = typeof body.muster === "string" ? body.muster : "";
        try {
          return json({ text: parseText(await ask(env, wochePrompt(profile, woche, muster, body.erste === true))) });
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/mindset": {
        try {
          const res = await mindset(env, body, profile);
          return res === null ? json({ error: "not found" }, 404) : json(res);
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/business": {
        try {
          const res = await business(env, body, profile);
          return res === null ? json({ error: "not found" }, 404) : json(res);
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/persoenlich": {
        try {
          const res = await persoenlich(env, body, profile);
          return res === null ? json({ error: "not found" }, 404) : json(res);
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/schlaf": {
        try {
          const res = await schlaf(env, body, profile);
          return res === null ? json({ error: "not found" }, 404) : json(res);
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/ernaehrung": {
        try {
          const res = await ernaehrung(env, body, profile);
          return res === null ? json({ error: "not found" }, 404) : json(res);
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/training": {
        try {
          const res = await training(env, body, profile);
          return res === null ? json({ error: "not found" }, 404) : json(res);
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/schnell": {
        const t = typeof body.text === "string" ? body.text.trim() : "";
        if (!t) return json({ satz: null, eintraege: [] });
        try {
          return json(parseSchnell(await ask(env, schnellPrompt(profile, t, String(body.kontext ?? "")))));
        } catch (e) {
          console.error(e);
          return json({ error: "coach unavailable" }, 502);
        }
      }
      case "/feed":
        prompt = feedPrompt(
          profile,
          String(body.bereich ?? ""),
          String(body.text ?? ""),
          String(body.context ?? ""),
        );
        break;
      default:
        return json({ error: "not found" }, 404);
    }

    try {
      return json({ text: await ask(env, prompt) });
    } catch (e) {
      console.error(e);
      return json({ error: "coach unavailable" }, 502);
    }
  },
};
