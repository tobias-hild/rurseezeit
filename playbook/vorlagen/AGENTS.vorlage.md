# AGENTS.md

Projektteil der Regeln für jeden Agenten. Die allgemeinen Regeln stehen in `regeln/AGENTS.basis.md`; lies sie zuerst, sie gelten zusammen mit diesem Teil. Die Regeldatei des Harness bindet beide Dateien ein (siehe `playbook/adapter/README.md`). Ausführliche Regeln des Projekts: <Pfade eintragen>. Ablauf des Workflow-Systems: `playbook/playbook.md`, Befehle in `skills/`, Projektprofil `.factory/projekt.md`.

Diese Datei enthält nur, was für dieses Projekt gilt. Eine Regel steht entweder hier oder im allgemeinen Teil, nie in beiden. Konkrete Namen, Pfade und Befehle, die der allgemeine Teil nur als Verweis nennt, werden hier festgelegt.

## Projekt
<Name, Zweck, Stack in zwei Sätzen. Verweis auf Stack, Kernbildschirme, Themes und Prüf-Konto im Projektprofil `.factory/projekt.md`.>

Befehle: <Entwicklung, Test, Lint, Build>. <Pfadalias, Sprach- und Stil-Vorgaben, die bewusst gelten.>

## Architektur in Kürze
- <Ordner und ihre Aufgabe, erzeugte Dateien, die nie von Hand geändert werden.>
- <Backend, Authentifizierung und Rollen.>
- <Styling, Themes, Schriften.>
- <Zustände und Statusmodelle des Fachgebiets.>

## Go-Gates (<Projektname>)
- **Rollen und Zweige:** Der Agent ist <Werkzeug>, der Eigentümer des Projekts ist <Name>. Hauptzweig ist `<hauptzweig>`; geschützt sind <geschuetzte_zweige> (`.factory/factory.conf`).
- <Push-Weg: Protokoll, Anmeldung, wer `fetch` und `pull` ausführt.>
- <Weitere Zweige mit eigener Regel, zum Beispiel ein Übergaben-Zweig.>
- <Nach dem Merge: wer den Hauptzweig aktualisiert, dann `scripts/nach-merge.sh`.>
- <Ausgelieferte Pfade (`ausgeliefert_pfade`) und der Satz, den der Bericht sagt, wenn ein Merge sie nicht berührt.>
- <Technische Sperren, die in diesem Projekt aktiv sind (Hooks, Git-Hook), Stand mit Messung.>

### Das Go-Kennzeichen `<GO_VARIABLE>`
<Name der Variable (`go_variable` in `.factory/factory.conf`), wie der Eigentümer sie beim Start setzt, wo sie wirkt.>

## Preflight und STOPP (<Projektname>)
<Zusätzliche lesende Befehle für den Preflight (Backend-Stand), Scratch-Ordner (`scratch_variable`, `scratch_standard`).>

## Sicherheit (<Projektname>)
- <Befehle, die nie ausgeführt werden (zum Beispiel das Auslesen von Secrets des Backends).>

## Zahlen (<Projektname>)
<Benennung der Herkunft „laut Eigentümer“ (Name), Schreibweise von Verweisen auf Issues (`<repo>#N`).>

## Backlog (<Projektname>)
<Pfad der Backlog-Konvention, Repo-Name für `gh -R`, Einschränkungen der Umgebung.>

## Code (<Projektname>)
- <Sichtbare Texte: Ansprache, Begriffe, verbotene Aussagen.>
- <Analytics, Ereignislisten und andere Projektregeln für Code.>

## Berichtsgerüst (<Projektname>)
Vorlage: <Pfad der Pull-Request-Vorlage des Projekts, Ausgangspunkt `playbook/vorlagen/pull_request_template.md`>.

## Wo liegt was (<Projektname>)
<Weitere Pfade des Projekts: Lernpunkte, Arbeitsweise, Architektur-Doku.>
