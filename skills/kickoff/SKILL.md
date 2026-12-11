---
name: kickoff
description: Startet ein Projekt im Workflow-System: Repo-Analyse und Interview, daraus entsteht das Projektprofil (.factory/projekt.md) samt Risikopfaden. Legt für ein neues Projekt AGENTS.md, die Skill-Verknüpfungen und die Prüfhilfen an, nach Bestätigung.
---

# /kickoff: Projekt starten

## Ziel
Für ein neues (oder bisher unbetreutes) Projekt die Ebene 2, das Projektprofil, erzeugen. Das allgemeine Playbook (`playbook/`, `skills/`) bleibt unverändert; nur Projektspezifisches kommt ins Profil.

## Ablauf
1. **Preflight lesend:** `git status -sb`, `git log -1 --oneline`, vorhandene Dateien (`AGENTS.md`, die Regeldatei des Harness, `.factory/`) auflisten. Ist schon ein Profil da: STOPP und fragen, ob es ergänzt oder ersetzt werden soll.
2. **Repo-Analyse (nur lesen):** Paketdateien und Konfiguration für den Stack; Befehle für Entwicklung, Test, Lint, Build; Routen oder Bildschirme (Kernbildschirme, höchstens 20); Themes und Speicherort der Theme-Einstellung; Tests und deren Menge; Deploy-Konfiguration; Hosting und Backend aus den Abhängigkeiten. Alles als „belegt (Datei)“ oder „Annahme“ notieren.
3. **Interview** (eine Frage pro Runde, mit Empfehlung, ohne Obergrenze), nur zu dem, was die Analyse nicht klärt:
   - Name, Zweck, Zielgruppe; Sprache und Ton, Begriffsregeln, verbotene Aussagen.
   - Risikopfade: welche Pfade sind `nur mit Go`, welche `mit Prüfung`, welche `frei`?
   - Zusätzliche Interview-Dimensionen des Projekts (P1…Pn): was fragt `/story` hier zusätzlich zu den Kern-Dimensionen?
   - Prüfumgebung: lokal oder gegen ein echtes System, Prüf-Konto (nur Namen der Umgebungsvariablen), erlaubte lesende Aufrufe der Schreibsperre, Dinge, die nie getestet werden.
   - Themes, Geräte und Größen für `/qa`.
   - Deploy-Ablauf, Rollback-Ziel, Prüfpunkte der Build-Ausgabe, wer deployt; Entscheider im Projekt, Backlog-Konvention, Einschränkungen der Umgebung (Abschnitt „Umgebung und Backlog“).
4. **Entwurf des Profils** nach dem Muster eines vorhandenen `.factory/projekt.md` (Abschnitte: Name und Zweck, Stack, Sprache und Ton, Interview-Dimensionen, Kernbildschirme, Themes, Viewports, Preflight und Deploy, Umgebung und Backlog, Prüf-Konto, Schreibsperre, Testumgebung) und eine Risikoliste `.factory/risiko-pfade.txt` (erste passende Regel gilt, höchste Stufe gewinnt, Datei ohne Regel = `mit Prüfung`). Entwurf zeigen, Lücken ausdrücklich nennen.
5. **Nach ausdrücklichem Ja:** Dateien anlegen (`.factory/projekt.md`, `.factory/risiko-pfade.txt`, `.factory/factory.conf` mit den Schlüsseln aus `.factory/hooks/README.md`, `AGENTS.md` aus `playbook/vorlagen/AGENTS.vorlage.md` (nur der Projektteil; der allgemeine Teil `regeln/AGENTS.basis.md` bleibt, wo er ist), die Regeldatei des Harness mit `@regeln/AGENTS.basis.md` und `@AGENTS.md`, `.factory/generisch-woerter.txt` für `scripts/pruefe-generisch.sh`), dann `playbook/adapter/link-skills.sh --dry-run` zeigen; das Skript selbst führt der Mensch aus.
6. Bericht nach dem Gerüst (Preflight, Aktionen, Änderungen, Zahlen, Abweichungen, Stand).

## Nie
Ohne Ja Dateien schreiben; `.env*` lesen; Zugangsdaten abfragen oder speichern (nur Namen der Umgebungsvariablen); das allgemeine Playbook für ein Projekt verbiegen; pushen oder deployen.
