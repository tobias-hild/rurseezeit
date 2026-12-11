# AGENTS.md

Projektteil der Regeln für jeden Agenten. Die allgemeinen Regeln stehen in `regeln/AGENTS.basis.md`; lies sie zuerst, sie gelten zusammen mit diesem Teil. Die Regeldatei des Harness im Repo-Wurzelordner bindet beide Dateien ein (siehe `playbook/adapter/README.md`). Ablauf des Workflow-Systems: `playbook/playbook.md`, Befehle in `skills/`, Projektprofil `.factory/projekt.md`.

Diese Datei enthält nur, was für dieses Projekt gilt. Eine Regel steht entweder hier oder im allgemeinen Teil, nie in beiden. Stand 2026-12-11: Kickoff abgeschlossen; noch mit OFFEN markierte Punkte stehen im Projektprofil.

## Projekt
Rurseezeit: Website einer Bootsvermietung mit Segelschule. Stack: Astro, Tailwind CSS v4 (Token-Vertrag), Cloudflare (Workers Builds, R2), GitHub. Profil: `.factory/projekt.md`.

Befehle: `pnpm test`, `pnpm build` (Platzhalter, bis das Astro-Gerüst steht; Paketmanager und Node-Version OFFEN), Entwicklung und Lint OFFEN. Tests: Vitest (Zod-Schema, Redirect-Prüfung, Formular-Logik) und axe für A11Y zuerst; Playwright bei Bedarf. Frontend-Arbeit folgt verbindlich `~/Dev/wordpress-exit/_templates/A11Y.md`. Texte auf Deutsch.

## Architektur in Kürze
Statische Astro-Seite mit Inhalten aus dem CMS (Pages CMS und Rigel CMS wechselbar, Zod-Schema als einzige Schemaquelle), je Kunde eine `tokens.css`, Bausteine als Astro-Komponenten, Formular-Endpunkt als Worker. Das Gerüst steht noch nicht (OFFEN). Seiten und Bausteine: `.factory/projekt.md`. Der Repo-Ordner `site/` enthält nur Repo-Inhalt; Konzepte, Recherche, Vorschau, Assets und Vorfallunterlagen liegen im Überordner außerhalb von Git und werden nicht ins Repo kopiert.

## Go-Gates (Rurseezeit)
- **Rollen und Zweige:** Der Agent baut, der Eigentümer des Projekts entscheidet und merged die Arbeits-Branches des Agenten. Hauptzweig ist `main`; für den Agenten ist `main` gesperrt (Schutz-Hooks und Git-Hook, `.factory/factory.conf`).
- **Kunde schreibt Inhalte direkt auf `main`:** Der Kunde pflegt Inhalte (Kurstermine, Kapazitätsstatus, Slides, Redirects) über das CMS und schreibt dabei, wie in früheren Projekten, direkt auf `main`. Das ist gewollt und keine Regelverletzung. Die Sperre in diesem Projekt bindet nur den Agenten und lokale Werkzeuge. Auf GitHub gibt es keinen Branchschutz (gemessen 2026-12-11: „Branch not protected“, Rulesets leer; für private Repos im kostenlosen Plan laut Fehlermeldung nicht verfügbar). Folgen: Vor jeder Arbeit und vor jedem Push `git fetch` und den Stand von `main` beachten; Arbeits-Branches vor dem Draft-PR auf `main` aktualisieren. Schutz gegen fehlerhafte Inhalte sind die Prüfungen im Build (ein roter Build liefert nicht aus).
- **Zurückrollen:** Ein fehlerhafter Stand wird per Revert-Commit zurückgenommen oder in Cloudflare durch erneutes Ausspielen eines früheren Deployments. Nie Force-Push, nie `main` zurücksetzen.
- Push nur auf Arbeitsbranches, Draft-PR, Bericht als Kommentar am Issue. Der erste Push von `main` ist Sache des Eigentümers.
- Nach dem Merge aktualisiert der Eigentümer den Hauptzweig, danach `scripts/nach-merge.sh <Testzahl> --pfade-aus-pr <Nr>`.
- Ausgelieferte Pfade laut `.factory/factory.conf`: `src/`, `public/`, `astro.config.mjs`, `wrangler.jsonc`. Berührt ein Diff keinen davon, sagt der Bericht „keine Auslieferung nötig“ und nennt den Grund. Inhaltsänderungen des Kunden liegen unter `content/`; ob dieser Ordner ausgeliefert wird, entscheidet sich mit dem Astro-Gerüst (OFFEN).
- Aktive Sperren: Schutz-Hooks und Git-Hook laut `.factory/hooks/README.md`; Stand mit `scripts/preflight.sh`.

### Das Go-Kennzeichen `RURSEEZEIT_GO`
Name aus `go_variable` in `.factory/factory.conf`. Der Eigentümer setzt es beim Start, nur für einen Auftrag mit ausdrücklichem Go. Gesperrt ohne Go sind `wrangler deploy` (`sperre_deploy`) und der Dateiname `.dev.vars` (`sperre_geheimnisse`; das trifft auch die Vorlage mit Endung `.example`, dann mit dem Edit-Werkzeug arbeiten oder den Namen umschreiben). `sperre_produktion` ist leer.

## Preflight und STOPP (Rurseezeit)
`scripts/preflight.sh`. Scratch-Ordner: Variable `RURSEEZEIT_SCRATCH`, sonst `~/Dev/wordpress-exit/clients/rurseezeit/scratch` (Überordner, außerhalb von Git).

## Sicherheit (Rurseezeit)
- Vertrauliche Projektunterlagen (Überordner: Kontext, Vorfall, Konzepte, Recherche) nicht ins Repo kopieren und nicht in Issues oder Commits zitieren.
- Keine Kontaktpersonen, Preise oder Budgets im Repo.
- **Das Repo muss weitergabefähig sein:** Es soll jederzeit an einen anderen Dienstleister übergeben werden können. Darin stehen deshalb keine Namen von Personen, Kunden oder anderen Projekten, keine Preise und Budgets, keine Kommunikation (Mails, Chatverläufe, Telefonnotizen) und keine Kontaktdaten. Rollen heißen „Kunde“, „Eigentümer“, „bisheriger Betreuer“. Gilt auch für Commit-Nachrichten, PR-Texte und Issues. Vertrauliches liegt im Überordner.

## Zahlen (Rurseezeit)
Angaben des Eigentümers heißen „laut Eigentümer“. Verweise auf Issues: `rurseezeit#N`.

## Backlog (Rurseezeit)
Konvention: `playbook/backlog-konvention.md`. Repo für `gh`: `tobias-hild/rurseezeit`.

## Code (Rurseezeit)
- Barrierefreiheit nach `~/Dev/wordpress-exit/_templates/A11Y.md` (Standard WCAG 2.2 AA laut Dokument).
- Formulare: Selbstbau (Form-Kit), zunächst nur Mail an den Kunden, keine Gesundheitsfragen online. Analytics: Umami, self-hosted. Einwilligungen: OFFEN. Vor Go-Live offen: AVV Umami, Mailweg (Cloudflare Email Sending oder Resend als Rückfall, dann mit AVV und Datenschutztext), Entscheidungen siehe `.factory/projekt.md`.

## Berichtsgerüst (Rurseezeit)
Vorlage: `playbook/vorlagen/pull_request_template.md`.

## Wo liegt was (Rurseezeit)
`.factory/projekt.md` (Profil), `.factory/factory.conf`, `.factory/risiko-pfade.txt`, `playbook/playbook.md`.
