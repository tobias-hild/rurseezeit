# Projektprofil: Rurseezeit

Stand: 2026-12-11. Erstanlage bei der Installation von Factory 0.1.0. Nur was feststeht; alles andere ist als offen markiert und wird in `/kickoff` geklärt.

## Name und Zweck
Rurseezeit: Webseite (Typ website). Geplant: GitHub plus Cloudflare plus Astro. Zweck, Zielgruppe, Umfang: offen, wird in /kickoff geklärt.

## Vertrauliche Projektunterlagen (nicht im Repo)
- Projektkontext: `KONTEXT-rurseezeit-projekt.md` im Überordner (`~/Dev/wordpress-exit/clients/rurseezeit/`, außerhalb von Git). Nicht ins Repo kopieren. Der Rückverweis steht in der lokalen, nicht versionierten Regeldatei des Harness.
- Gemeinsamer A11Y-Standard: `~/Dev/wordpress-exit/_templates/A11Y.md`. Bei Frontend-Arbeit verbindlich. Nicht kopieren.

## Stack
Geplant: Astro, GitHub, Cloudflare. Nicht entschieden: Paketmanager, Node-Version, Testwerkzeuge, Build- und Deploy-Weg. Offen, wird in /kickoff geklärt.

## Entscheidungen, Stand 2026-12-11 (ersetzt den älteren Stand aus dem Projektkontext)
- Der Showcase lag auf einem VPS; das Hosting ist jetzt Cloudflare (Workers Builds, R2). Der VPS entfällt für die Seite.
- Analytics: Umami, cookielos, self-hosted. AVV zwischen Eigentümer und Kunde vor Go-Live.
- Formulare: Selbstbau (Form-Kit), zunächst nur Mail an den Kunden. Tally entfällt vorerst. Keine Gesundheitsfragen online; die Art.-9-Frage stellt sich damit nur, falls das später geändert wird. AVV mit einem Formular-Anbieter entfällt.
- Weiter offen: Cloudflare-Konto (Besitz, Umzug zum Kunden), Livegang-Termin, Analytics-Einwilligung.

## Sprache und Ton
Offen, wird in /kickoff geklärt.

## Interview-Dimensionen (zusätzlich)
Offen, wird in /kickoff geklärt. Gesetzt ist: Frontend-Arbeit folgt dem A11Y-Standard (Pfad oben).

## Kernbildschirme, Themes, Viewports
Offen, wird in /kickoff geklärt.

## Risikopfade
Quelle: `.factory/risiko-pfade.txt`. Nur mit Go: die Sperren (`.factory/hooks/**`, `.factory/git-hooks/**`, `.factory/factory.conf`, `.factory/risiko-pfade.txt`) und `.github/workflows/**`. Alles übrige: mit Prüfung.

## Preflight und Deploy
Preflight: `scripts/preflight.sh`. Deploy: offen, wird in /kickoff geklärt (Cloudflare geplant). Bis dahin ist `ausgeliefert_pfade` leer.

## Umgebung und Backlog
Remote: `https://github.com/tobias-hild/rurseezeit.git`. Backlog-Konvention: `playbook/backlog-konvention.md`. Weiteres offen, wird in /kickoff geklärt.

Chat-Übergaben liegen auf dem geschützten Zweig `uebergaben` (nur Claude Code schreibt, per Fast-Forward-Push).

## Prüf-Konto, Schreibsperre, Testumgebung
Offen, wird in /kickoff geklärt.
