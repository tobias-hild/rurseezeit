---
name: board
description: Überblick auf einer Seite: Board-Stand, laufende Läufe, Kosten, Wochenverbrauch. Nur lesend, aus gh api (REST) und lokalen Dateien; Werte, die nicht verfügbar sind, werden als „nicht belegt“ gekennzeichnet.
---

# /board: Überblick

## Ziel
Dem Menschen in unter einer Seite zeigen, wo das Projekt steht und was es kostet.

## Quellen (lesend)
- Issues und Pull Requests: `gh api` (REST), nach Label und Status gezählt. Ist die Board-Spalte über REST nicht lesbar (Einschränkungen der Umgebung: Projektprofil (`.factory/projekt.md`, Abschnitt „Umgebung und Backlog“)), gilt sie als „nicht belegt“; stattdessen Zählung nach offenen/geschlossenen Issues und den Flags/Prioritäten-Labels aus der Backlog-Konvention des Projekts (Pfad im Projektprofil; Namen vorher mit `gh label list` kopieren).
- Laufende Läufe und Kosten: Protokolldateien des Adapters (`laeufe.jsonl` und Ordner je Lauf unter dem Arbeitsordner des Adapters; Pfad laut `playbook/adapter/agent-run`). Gibt es keine, steht dort „keine Läufe“.
- Wochenverbrauch des Abos: Wert aus einer lokalen Datei, falls der Adapter oder die Statuszeile ihn schreibt; sonst „nicht belegt“. Kosten bei API-Zugang: Summe aus dem Protokoll der Läufe mit Rechenweg.
- `git status -sb`, Branch, letzte Commits.

## Ausgabeformat
1. Kopfzeile: Datum, Branch, `git status -sb` (eine Zeile).
2. Zähler: offene Issues je Priorität, wartende Entscheidungen, wartende Prüfungen, offene Pull Requests.
3. Läufe: Rolle · Issue (mit Titel) · Dauer · Kosten · Ergebnis; Summe mit Rechenweg.
4. Verbrauch: Woche (Wert oder „nicht belegt“), Tageskosten API.
5. Auffälligkeiten (höchstens 3): blockierte Issues, ungewöhnlich teure Läufe, alte Prüfungen.
Jede Zahl: „gemessen“, „laut Protokoll“ oder „nicht belegt“.

## Nie
Etwas ändern: kein Label, keine Spalte, kein Kommentar, kein Push. Keine Nutzerdaten, Adressen oder Schlüssel ausgeben.
