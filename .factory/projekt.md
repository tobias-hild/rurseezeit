# Projektprofil: Rurseezeit

Stand: 2026-12-11. Entwurf aus /kickoff. Nur Weitergabefähiges: keine Namen von Personen oder Kunden, keine Preise, keine Kommunikation, keine Kontaktdaten (Regel in `AGENTS.md`).

## Name und Zweck
Rurseezeit: Website (Typ website) einer Bootsvermietung mit Segelschule am Rursee. Zweck: Auftritt mit Angebot, Kurstermine mit Kapazitätsstatus, Anfragen per Formular, Gutscheine. Ablösung einer bestehenden WordPress-Seite ohne Verlust von Rankings. Zielgruppe: Urlaubs- und Freizeitgäste der Region, Segelschüler, Dauerlieger. Umfang: 13 Seitentypen (siehe Kernbildschirme). Die alte Seite ist nicht Teil dieses Projekts.

## Vertrauliche Projektunterlagen (nicht im Repo)
- Projektkontext: `KONTEXT-rurseezeit-projekt.md` im Überordner (`~/Dev/wordpress-exit/clients/rurseezeit/`, außerhalb von Git). Nicht ins Repo kopieren. Der Rückverweis steht in der lokalen, nicht versionierten Regeldatei des Harness.
- Gemeinsamer A11Y-Standard: `~/Dev/wordpress-exit/_templates/A11Y.md`. Bei Frontend-Arbeit verbindlich. Nicht kopieren.

## Stack
- Astro (statisch), Tailwind CSS v4 über einem Token-Vertrag (eine `tokens.css` je Kunde, gleiche Variablennamen). Interaktive Teile zuerst mit nativem HTML (`details`, `dialog`); keine UI-Komponentenbibliothek (kein shadcn).
- Cloudflare: Workers Builds, R2 für Bilder. GitHub, Repo privat.
- CMS: Pages CMS und Rigel CMS, beide testbar und wechselbar (Content-Vertrag in Git, Zod-Schema als einzige Schemaquelle, eigene Datenzugriffsschicht). Kein visueller Editor mit Monatskosten.
- Formulare: Selbstbau (Form-Kit: Kontakt, Kurs, Anfrage, Warteliste, Aufbautraining), zunächst nur Mail an den Kunden, keine Gesundheitsfragen online. Mailweg: Cloudflare Email Sending, Rückfall Resend (vorher AVV und Datenschutztext). Offen: Sicherung der Anfragen in D1.
- Analytics: Umami, self-hosted, cookielos. AVV zwischen Eigentümer und Kunde vor Go-Live.
- Nicht entschieden: Paketmanager, Node-Version, Lint (Paketmanager `pnpm` ist Platzhalter).

## Entscheidungen, Stand 2026-12-11
- Livegang: nach den Feiertagen, Termin offen (kein Livegang vor Weihnachten).
- DNS: Zone in Cloudflare, Nameserver-Wechsel erst beim Livegang; Registrar und Mail bleiben beim bisherigen Betreuer. Zone vorher vollständig nachbauen, Mail-Einträge „DNS only“. Besitz von Zone und Konto: offen.
- Cloudflare zunächst im Konto des Eigentümers, nur Preview-URLs bis zur Freigabe, danach Umzug ins Konto des Kunden (neu deployen, Variablen setzen, R2 kopieren).
- Kunde schreibt Inhalte über das CMS direkt auf `main`. Kein Branchschutz auf GitHub (gemessen). Schutz: roter Build liefert nicht aus; Rollback per Revert-Commit oder früheres Deployment.
- NL-Version vorerst raus. Stripe nicht geplant. Buchung über einen externen Anbieter bleibt beim Kunden.
- Pegelstände (WVER) als Widget: vor Produktivbetrieb schriftliche Genehmigung nötig (Quelle untersagt Weitergabe ohne Genehmigung).

## Sprache und Ton
- Deutsch, Anrede „Sie“ durchgängig (wie die bestehende Seite, gemessen), ruhig und einladend. Rechtstexte in Rechtssprache.
- Texte des Kunden möglichst übernehmen und straffen, offensichtliche Tippfehler korrigieren und melden.
- Keine Gedankenstriche, keine Emojis. Neu geschriebene Texte laufen durch `humanizer-de` (belegtreu). Texte des Kunden nicht.
- Nur Aussagen, die belegt sind (zum Beispiel „amtlich anerkannt“ erst nach Prüfung).

## Interview-Dimensionen (zusätzlich zu den Kern-Dimensionen von /story)
- P1 SEO und Redirects: Alt-URLs, Titel und Beschreibung, Canonical, Sitemap.
- P2 Barrierefreiheit: Tastaturweg, Fokus, Kontrast, Bewegungsreduktion nach A11Y.md.
- P3 Pflege im CMS: welche Felder der Kunde pflegt (und welche nie), Zod-Vertrag.
- P4 Datenschutz: welche Daten fließen, an wen, mit welcher Einwilligung, welche Drittanbieter.
- P5 Text und Ton: Sie-Anrede, keine Gedankenstriche, keine Emojis, Übernahme aus dem Bestandstext.
- P6 Zeitsteuerung und Saison: Inhalte mit `von` und `bis`, Saisonpause, Kapazitätsstatus.
- P7 Bilder und Leistung: Format, Größe, Lazy-Loading, Alt-Text, R2, Core Web Vitals.
- P8 Wiederverwendung im Kit: generisch (Kit, nur Tokens und Inhalte) oder kundenspezifisch (bleibt im Projekt).

## Kernbildschirme, Themes, Viewports
Entwurf, vom Kunden zu bestätigen. 13 Typen: Start (Slider mit `von`/`bis`, Pegel-Teaser) · Bootsverleih · Segelschule (eine Seite aus Modulen: Schein-Finder, Segeln, Motor, Aufbautraining, Kurstermine mit Kapazitätsstatus) · Teilnehmerbereich (`noindex`, nicht in der Sitemap) · Service · Kranservice · Liegeplätze · Webcam, Wetter und Pegelstände (URL bleibt) · Gutschein · Kontakt · Mikroseite mit QR-Code (Zweck offen) · Rechtstexte (Impressum, Datenschutz, AGB, Widerrufsbelehrung) · 404.
Bausteine seitenübergreifend: Slider, Kapazitätsstatus-Badge, Terminübersicht, Pegel-Widget, Form-Kit.
Theme: nur hell (kein Dunkelmodus). Viewports: Smartphone 390 px, Desktop 1440 px.

## Risikopfade
Quelle: `.factory/risiko-pfade.txt`. Nur mit Go: die Sperren (`.factory/hooks/**`, `.factory/git-hooks/**`, `.factory/factory.conf`, `.factory/risiko-pfade.txt`), `.github/workflows/**`, `wrangler.jsonc`, `src/pages/api/**`, `redirect-seo.config.json`. Alles übrige: mit Prüfung. Offen: ob Inhaltsdateien des Kunden unter `content/**` (außer Redirects) als „frei“ gelten.

## Preflight und Deploy
- Preflight: `scripts/preflight.sh`.
- Deploy: Workers Builds baut bei Push auf `main`, ein roter Build liefert nicht aus. Kein manuelles `wrangler deploy` (gesperrt). Preview-Builds aus, Watch Paths schließen Regel- und Prozessdateien aus. Entwickelt wird lokal; Freigabe an den Kunden durch Merge nach `main`.
- Prüfpunkte der Build-Ausgabe (`dist/`): Sitemap, Redirects ohne Ketten und Schleifen, Teilnehmerbereich `noindex` und nicht in der Sitemap, Canonicals, UTF-8 mit `charset`, keine Gedankenstriche und Emojis im Seitentext. Skript folgt mit dem Gerüst.
- Rollback: früheres Deployment in Cloudflare oder Revert-Commit. Wer deployt: der Push auf `main` (Eigentümer-Merge oder CMS-Speichern).
- Ausgelieferte Pfade: `src/`, `public/`, `astro.config.mjs`, `wrangler.jsonc` (`.factory/factory.conf`).

## Umgebung und Backlog
Remote: `https://github.com/tobias-hild/rurseezeit.git`. Tracker: GitHub Issues mit Board. Backlog-Konvention: `playbook/backlog-konvention.md`. Entscheider: der Eigentümer. Chat-Übergaben liegen auf dem geschützten Zweig `uebergaben` (nur Claude Code schreibt, per Fast-Forward-Push).

Backlog-Schema (Stand 2026-12-11):
- **Board:** GitHub-Projekt „RurseeZeit Backlog“ (Nummer 3, Eigentümer-Konto). Spalten (Feld „Status“): `Backlog`, `Ready`, `In progress`, `In review`, `Done`. „Bereit“ im Sinne von `/ready` heißt Spalte `Ready`, kein Label.
- **Priorität:** Die Reihenfolge in der Spalte `Ready` ist die Priorität. Es gibt keine Prioritäts-Labels.
- **Typ-Labels:** `bug`, `enhancement`, `documentation`, `accessibility`. Die übrigen Standardlabels von GitHub bleiben unbenutzt.
- **Entscheidungs-Flags (für `/inbox`):** `zu-entscheiden` (wartet auf den Eigentümer) und `zu-pruefen` (wartet auf Prüfung). Außerdem `epic` für Vorhaben, die in Teil-Issues geschnitten sind.
- **Wer ändert:** Labels und Board ändert nur der Eigentümer oder der Agent auf ausdrückliches Go im Chat. Skills setzen nichts von sich aus.

## Prüf-Konto, Schreibsperre, Testumgebung
- Prüfumgebung: lokal (`astro dev` oder `wrangler dev`) plus Preview-URL im Konto des Eigentümers. Kein Prüf-Konto, keine Produktion bis zum Umzug ins Konto des Kunden.
- Tests: Vitest (Zod-Schema, Redirect-Prüfung, Formular-Logik) und axe zuerst, Playwright bei Bedarf.
- Schreibsperre: kein Schreiben auf Cloudflare. Gesperrt ohne Go: `wrangler deploy`; vorgeschlagen für `sperre_produktion`: `wrangler r2 object`, `wrangler d1 execute`, `wrangler secret`.
- Nie getestet: echte Mails an den Kunden, echte Analytics-Daten, echte Zahlungen.
