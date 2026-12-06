# Groundset Warteliste

Öffentliche Warteliste-Seite (Link in der Bio der Social-Media-Profile).
Siehe [[Warteliste]] im Vault (`Umsetzung/Warteliste.md`).

- `public/` Seite, Impressum, Datenschutz, Bilder (echte App-Screenshots), Schriften lokal.
- `src/worker.js` liefert die Seite aus, `POST /api/eintragen` speichert in KV `WARTELISTE`.
- Veröffentlichen: `npx wrangler deploy` in diesem Ordner.
- Liste ansehen: `npx wrangler kv key list --binding WARTELISTE`.
- Link mit Herkunft: `...?von=instagram` wird bei der Eintragung mitgespeichert.
