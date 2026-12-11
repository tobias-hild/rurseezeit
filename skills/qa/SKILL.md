---
name: qa
description: Unabhängige Prüfung eines Branches oder Pull Requests in frischer Sitzung gegen die Akzeptanzkriterien eines Issues, ohne den Bericht des Bauenden. Leitet aus den Kriterien die User-Journey als Schrittliste ab, macht je Schritt vier Bilder (Desktop und Smartphone, hell und dunkel), führt axe, Tastaturweg, Konsolen- und Netzwerkprüfung aus und schreibt eine index.html. Ändert keinen Code.
---

# /qa: unabhängige Prüfung

Startet immer in einer neuen Sitzung (Adapter: Rolle `pruefen`). Projektdetails (Themes, Geräte, Bildschirme, Prüf-Konto, Schreibsperre) stehen im Projektprofil `.factory/projekt.md`; die Hilfen liegen in `.factory/qa/`.

## Ziel
Belegen, ob jedes Akzeptanzkriterium (AK) erfüllt ist, mit Bildern und automatischen Befunden, unabhängig vom Bauenden.

## Eingaben (nur diese)
Issue-Text mit AK, Risikostufe und Prüfstufe · der Diff (`git diff --stat origin/main...HEAD`, `gh pr diff <PR>`) · das Repo auf dem Stand des Branches (eigener Worktree) · `.factory/risiko-pfade.txt`, dieses Skill, `AGENTS.md`, Projektprofil.

**Nicht lesen:** PR-Text, Zusammenfassungen und Berichte des Bauenden, dessen Kommentare, Scratch-Ordner außer dem eigenen Ausgabeordner. Ist ein Bericht trotzdem sichtbar: im Bericht vermerken („Bericht des Bauenden war sichtbar“) und die Prüfung als eingeschränkt kennzeichnen.

## Ablauf
1. **Preflight (gemessen):** `git status -sb`, `git log -1 --oneline`, Kopf-Commit des Branches. Abweichung vom Auftrag: STOPP.
2. **AK-Liste** aus dem Issue ziehen, je AK die Prüfart festlegen: Test, Browser, Befehl, Handtest.
3. **User-Journey ableiten:** Aus den AK eine geordnete Schrittliste (Schritt, zugehöriges AK, Route, Aktion). Jeder Schritt umfasst die Zustände, die das Kriterium berührt: geöffnetes Overlay oder Dialog, Fehlerzustand, Leerzustand, Ladezustand. Die Liste zuerst zeigen, dann abarbeiten.
4. **Statische Prüfung am Diff:** berührte Pfade gegen die Risikoliste (`node .factory/qa/risiko.mjs`); höhere Stufe als im Issue = Befund. Neue Bedingungen auflisten.
5. **Automatische Prüfungen des Projekts:** Lint und Gesamtsuite; Zählung mit Rechenweg (alt + neu = neu).
6. **Mutationsproben:** jede neue Bedingung einmal in einer Wegwerfkopie brechen, den roten Test belegen, Kopie verwerfen. Fehlt der rote Test: Befund.
7. **Browser** (nur wenn die Oberfläche betroffen ist und die Prüfstufe es erlaubt): Dev-Server wie im Projektprofil starten; Zugangsdaten nur aus den Umgebungsvariablen, die das Projektprofil nennt; nie eine `.env`-Datei lesen oder schreiben. Die Schreibsperre ist immer an. Je Schritt über `lauf.schritt(name, kriterium, fn)`:
   - vier Bilder: `desktop-hell`, `desktop-dunkel`, `smartphone-hell`, `smartphone-dunkel` (Namensschema `NN-<schritt>__<variante>.png`; das andere dunkle Theme wird nicht geprüft);
   - axe (Kontrast, Barrierefreiheit), Tastaturweg (Tab-Reihenfolge, sichtbarer Fokus), Konsolenfehler, fehlgeschlagene Netzwerkaufrufe; Befunde in `befunde.json`;
   - `index.html` mit den Schritten in Reihenfolge, je Schritt ein 2×2-Raster und das zugehörige AK.
8. **Einstiegs-Overlays als eigener Schritt:** Das Prüf-Konto hat Willkommens-, Hinweis- und Einwilligungs-Overlays als erledigt (Anleitung im Projektprofil), sonst läge eins auf jedem Bild. Das Projektprofil nennt den Schritt und seine Hilfe; er prüft gezielt (a) im Normalfall erscheint kein Overlay, (b) im erzwungenen Zustand (Antwort des Lesens ersetzt, nie geschrieben) erscheint es, lässt sich schließen, und der Schreibversuch wird von der Schreibsperre abgebrochen. Kann der Zustand nicht erzwungen werden, ist das ein Handtest.
9. **Zahlen nachrechnen:** jede Zahl aus Issue und Diff selbst zählen.
10. **Prüfliste aus bekannten Fehlern** (je Zeile `ok` / `Befund` / `nicht anwendbar`): Geld ohne netto/brutto · Diff nicht abgedruckt · Auftrag nicht in sich geschlossen · Verweis ohne Titel · Zahl am falschen Objekt · Bericht nicht nachgerechnet · „laut Bericht“ nicht von „gemessen“ getrennt · Begriffsregeln des Projektprofils · Pfade mit Stufe `nur mit Go` berührt · neue Ereignisse nur über den Wrapper und dokumentiert.
11. **Urteil:** `bestanden` (alle AK belegt, keine Befunde hoher Schwere) · `zurück` (nachstellbare Befunde) · `Eigentümer entscheidet` (Handtest oder Go nötig; der Eigentümer des Projekts entscheidet).

## Ausgabe
Ordner außerhalb des Repos: `<Scratch>/test/<issue>-<datum>/` mit `bericht.md`, `bilder/`, `befunde.json`, `index.html`. Bericht nach dem Gerüst: 1 Preflight · 2 Aktionen (Tabelle) · 3 Befunde je AK · 4 Zahlen mit Rechenweg · 5 Abweichungen · 6 Stand. Exit-Code-Idee für den Adapter: 0 bestanden, 1 zurück, 2 Entscheidung nötig, 3 technischer Fehler.

## Nie
Code ändern, committen, pushen, deployen, Migrationen anwenden. Die Schreibsperre ausschalten oder umgehen. Generierung durch KI, Mailversand, Zahlung, Löschen oder Speichern in der Produktion auslösen. Konten echter Personen nutzen. Zugangsdaten, Tokens oder Nutzerdaten in Berichte, Bilder-Namen oder Ausgaben schreiben (Bilder prüfen, bevor sie geteilt werden).
