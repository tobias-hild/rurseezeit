# Playbook (allgemein, projektunabhängig)

Version 0.2 (Stufe 0). Diese Datei und alles unter `playbook/` und `skills/` enthält nichts Projektspezifisches; es zieht später in ein eigenes Template-Repo um (Umzug = Kopieren). Prüfung: `scripts/pruefe-generisch.sh` (Positivliste: `playbook/manifest.txt`, Wortlisten: `playbook/generisch-woerter.txt` und die Projektliste), Liste: `playbook/pruefliste-generisch.md`.

## Drei Ebenen
1. **Allgemein:** `playbook/` und `skills/`.
2. **Projektprofil:** `.factory/projekt.md` (Stack, Kernbildschirme, Themes, Viewports, Risikopfade, zusätzliche Interview-Dimensionen, Testkonto-Verweis, Deploy-Ablauf, Schreibsperre-Liste). Dazu `.factory/risiko-pfade.txt`.
3. **Neues Projekt:** `/kickoff` erzeugt das Profil aus einem Interview und der Repo-Analyse.

Regeln für Agenten: allgemein `regeln/AGENTS.basis.md`, projektspezifisch `AGENTS.md` im Projekt (Vorlage: `playbook/vorlagen/AGENTS.vorlage.md`). Die Datei des jeweiligen Harness (siehe `playbook/adapter/README.md`) bindet beide ein und ergänzt wenige Eigenheiten.

## Befehle
| Befehl | Zweck |
|---|---|
| /kickoff | Projekt starten, Profil erzeugen |
| /story | Interview, daraus ein Issue mit Akzeptanzkriterien |
| /ready | Story für die Bearbeitung freigeben |
| /qa | unabhängige Prüfung gegen die Akzeptanzkriterien |
| /inbox | Listen „Zu entscheiden“ und „Zu prüfen“ |
| /board | Überblick: Board, Läufe, Kosten, Wochenverbrauch |
| /epic | Epic mit Teil-Issues anlegen (Entwurf) |
| /defect, /spike | reserviert, Stufe 1 |

## Rollen (jede in eigener Sitzung)
| Rolle | Darf lesen | Darf schreiben | Ausgabe |
|---|---|---|---|
| story | Repo, Issues, Doku | nur Entwurf außerhalb des Repos | Issue-Entwurf |
| bauen | Issue, Repo | Arbeitsbranch (Worktree), lokale Commits | Branch, Bericht nach Gerüst |
| prüfen (/qa) | Akzeptanzkriterien, Diff, Repo | nur Prüfordner außerhalb des Repos | Bilder, Befunde, `index.html`, Bericht |
| entscheiden (/inbox) | Issues, PRs, Berichte | Kommentare nach Bestätigung | Listen, Kommentar |

## Ablauf eines Auftrags
Idee → `/story` (Entwurf) → Go → Issue angelegt → `/ready` (Bestätigung) → Bau (lokale Commits, Tests, Mutationsproben) → `/qa` (frische Sitzung) → `/inbox` (Entscheidung) → Merge durch den Menschen → **Nach dem Merge** (unten) → Deploy durch den Menschen.

## Nach dem Merge
Auf dem Hauptzweig, nur Lesen und Bauen, kein Deploy, kein Push: `scripts/nach-merge.sh <Testzahl-vor-Merge> <erwartete-Pfade-Datei>`. Das Skript führt aus: `git status -sb`; die Gesamtsuite mit Zählung gegen den Vergleichswert (Befehl und Muster aus `.factory/factory.conf`); den Build (Befehl aus `.factory/factory.conf`); die Prüfungen des Projekts, falls `.factory/nach-merge-projekt.sh` existiert (zum Beispiel Vorbedingungen für den Build und die Prüfung der Build-Ausgabe nach dem Deploy-Schritt im Projektprofil); `git diff --stat` des Merges gegen die Liste erwarteter Pfade (Abweichung = Warnung); den Auslieferungs-Hinweis nach `ausgeliefert_pfade`. Ein leerer Schlüssel in der Konfiguration heißt „nicht konfiguriert“ und steht so im Bericht. Deploys gibt es nur vom Hauptzweig nach dem Merge, nie von einem Arbeitszweig. Berührt der Merge keinen ausgelieferten Pfad, braucht er keine Auslieferung; der Bericht sagt das ausdrücklich.

## Risikostufen
`frei` / `mit Prüfung` / `nur mit Go`, abgeleitet aus den geänderten Pfaden (`.factory/risiko-pfade.txt`, höchste Stufe gewinnt, Datei ohne Regel = `mit Prüfung`). Auswertung: `.factory/qa/risiko.mjs`.

## Prüf-Testumgebung
Lokaler Dev-Server gegen die Produktion mit einem Prüf-Konto, nur lesend, ohne Generierung und Mailversand, gesichert durch eine technische Schreibsperre (`.factory/qa/schreibsperre.mjs`). Zugangsdaten nur aus Umgebungsvariablen, die der Mensch im Terminal setzt; kein Agent und kein Skript liest oder schreibt eine `.env`-Datei.

## Harness-neutral (Adapter)
Skills im offenen Agent-Skills-Format (`SKILL.md` mit `name` und `description`). Alles, was nur für einen einzelnen Harness gilt (Befehlsnamen, Flags, Ordner für Regeln und Skills, Kosten, Berechtigungen, Quellen), steht in `playbook/adapter/` (`README.md` und die Module je Harness), aufgerufen vom Rumpf `playbook/adapter/agent-run`. Ausführung zuerst auf dem Laptop des Menschen. Verknüpfung der Skills: `playbook/adapter/link-skills.sh`.

## Verbesserungs-Schleife
Nach jedem Auftrag 0 bis 3 Lernpunkte mit Beleg als Vorschlag (PR, nicht direkt). Wiederkehrende Befunde werden zu einer neuen Prüfzeile (Version hochzählen). Änderungen am Playbook gelten als `mit Prüfung`.
