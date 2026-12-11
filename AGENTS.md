# AGENTS.md

Projektteil der Regeln für jeden Agenten. Die allgemeinen Regeln stehen in `regeln/AGENTS.basis.md`; lies sie zuerst, sie gelten zusammen mit diesem Teil. Die Regeldatei des Harness im Repo-Wurzelordner bindet beide Dateien ein (siehe `playbook/adapter/README.md`). Ablauf des Workflow-Systems: `playbook/playbook.md`, Befehle in `skills/`, Projektprofil `.factory/projekt.md`.

Diese Datei enthält nur, was für dieses Projekt gilt. Eine Regel steht entweder hier oder im allgemeinen Teil, nie in beiden. Stand 2026-12-11: Erstanlage; mit OFFEN markierte Punkte werden in /kickoff geklärt.

## Projekt
Rurseezeit: Webseite. Geplant: GitHub plus Cloudflare plus Astro. Profil: `.factory/projekt.md`.

Befehle: OFFEN (Entwicklung, Test, Lint, Build). Frontend-Arbeit folgt verbindlich `~/Dev/wordpress-exit/_templates/A11Y.md`. Texte auf Deutsch.

## Architektur in Kürze
OFFEN, wird in /kickoff geklärt. Der Repo-Ordner `site/` enthält nur Repo-Inhalt; Konzepte, Recherche, Vorschau, Assets und Vorfallunterlagen liegen im Überordner außerhalb von Git und werden nicht ins Repo kopiert.

## Go-Gates (Rurseezeit)
- **Rollen und Zweige:** Der Agent baut, der Eigentümer des Projekts entscheidet und merged. Hauptzweig ist `main`; geschützt ist `main` (`.factory/factory.conf`).
- Push nur auf Arbeitsbranches, Draft-PR, Bericht als Kommentar am Issue. Der erste Push von `main` ist Sache des Eigentümers.
- Nach dem Merge aktualisiert der Eigentümer den Hauptzweig, danach `scripts/nach-merge.sh`.
- Ausgelieferte Pfade: OFFEN (`ausgeliefert_pfade` leer). Solange sie leer sind, sagt der Bericht bei jedem Merge, dass keine Auslieferung konfiguriert ist.
- Aktive Sperren: Schutz-Hooks und Git-Hook laut `.factory/hooks/README.md`; Stand mit `scripts/preflight.sh`.

### Das Go-Kennzeichen `RURSEEZEIT_GO`
Name aus `go_variable` in `.factory/factory.conf`. Der Eigentümer setzt es beim Start, nur für einen Auftrag mit ausdrücklichem Go. Sperrmuster sind noch leer (OFFEN), das Kennzeichen hat bis dahin keine Wirkung außer der Anzeige.

## Preflight und STOPP (Rurseezeit)
`scripts/preflight.sh`. Scratch-Ordner: Variable `RURSEEZEIT_SCRATCH`, sonst `~/Dev/wordpress-exit/clients/rurseezeit/scratch` (Überordner, außerhalb von Git).

## Sicherheit (Rurseezeit)
- Vertrauliche Projektunterlagen (Überordner: Kontext, Vorfall, Konzepte, Recherche) nicht ins Repo kopieren und nicht in Issues oder Commits zitieren.
- Keine Kontaktpersonen, Preise oder Budgets im Repo.

## Zahlen (Rurseezeit)
Angaben des Eigentümers heißen „laut Eigentümer“. Verweise auf Issues: `rurseezeit#N`.

## Backlog (Rurseezeit)
Konvention: `playbook/backlog-konvention.md`. Repo für `gh`: `tobias-hild/rurseezeit`.

## Code (Rurseezeit)
- Barrierefreiheit nach `~/Dev/wordpress-exit/_templates/A11Y.md` (Standard WCAG 2.2 AA laut Dokument).
- Analytics, Formular, Einwilligungen: OFFEN. Vor Go-Live offen: Art.-9-DSGVO-Frage und AVV (siehe `.factory/projekt.md`).

## Berichtsgerüst (Rurseezeit)
Vorlage: `playbook/vorlagen/pull_request_template.md`.

## Wo liegt was (Rurseezeit)
`.factory/projekt.md` (Profil), `.factory/factory.conf`, `.factory/risiko-pfade.txt`, `playbook/playbook.md`.
