---
name: story
description: Ausführliches Interview, das aus einer Idee ein Issue mit nummerierten, testbaren Akzeptanzkriterien, Risikostufe und „Nicht Teil dieses Auftrags“ macht. Erst ein schneller Durchgang „betrifft / betrifft nicht“ über alle Dimensionen, dann nur die betroffenen im Detail, ohne Obergrenze der Fragen. Schreibt nur einen Entwurf; Anlegen erst nach Go.
---

# /story: Idee zu Issue

## Ziel
Aus einer Idee (ein Satz oder ein bestehendes Issue) ein Issue machen, das ohne Rückfrage und ohne Chat verständlich ist, mit nummerierten, testbaren Akzeptanzkriterien (AK), Risikostufe und klarer Abgrenzung. Das Interview endet erst, wenn jede Dimension „geklärt“ oder „ausgeschlossen“ ist.

## Regeln
- Eine Frage pro Runde, immer mit Empfehlung („Ich würde A nehmen, weil …“). Antwort per Buchstabe oder Satz.
- Erst im Repo lesen, dann fragen. Was Code, Doku, Issues oder Datenbanktypen beantworten, wird nicht gefragt, sondern als „belegt“ mit Datei:Zeile notiert.
- „Belegt“ gilt nur mit Datei:Zeile aus eigener Lektüre in dieser Sitzung. Aussagen aus Inventuren, Übergaben, früheren Issues oder Chats gelten als „unverifiziert“, bis die Datei gelesen ist.
- Keine Obergrenze der Fragen.
- Ausschluss einer Dimension nur, wenn der Mensch ihn ausdrücklich sagt („Dimension X ausschließen: <Grund>“). Der Grund steht im Issue. Der Agent darf einen Ausschluss vorschlagen, nie selbst setzen.
- Verweise auf Issues immer als `<repo>#N „Titel“`. Unbekanntes heißt „unverifiziert“ oder „Annahme“. Zahlen mit Rechenweg und Herkunft.
- Keine Secrets, Adressen, Nutzerkennungen im Issue.

## Ablauf
1. **Preflight lesend:** `git status -sb`, `git log -1 --oneline`. Weicht der Stand von dem ab, was der Mensch nennt: STOPP und berichten.
2. **Vorrecherche:** offene Issues nach Dubletten durchsuchen, betroffene Dateien finden, Lernpunkte-Datei des Projekts nach Stichworten durchsuchen, Risikoliste (`.factory/risiko-pfade.txt`) gegen die vermuteten Dateien halten, Projektprofil (`.factory/projekt.md`) lesen: es liefert die zusätzlichen Dimensionen P1…Pn.
3. **Schneller Durchgang:** Tabelle aller Dimensionen (Kern K1–K20 plus Profil P1…Pn) in einer Nachricht. Je Dimension schlägt der Agent „betrifft“ oder „betrifft nicht“ vor, mit einem Halbsatz Begründung aus dem Repo. Der Mensch korrigiert. „Betrifft nicht“ ohne Ausschluss-Wort des Menschen bleibt ein Vorschlag und wird im Issue als „nicht betroffen (Annahme, bestätigt am <Datum>)“ geführt, wenn der Mensch zugestimmt hat.
4. **Detail-Interview** nur für die betroffenen Dimensionen, in der Reihenfolge Ziel → Fachlogik → Zustände und Fehler → Rest. Pro Dimension 1 bis n Fragen. Nach jeder Antwort eine Zeile Stand („Stand: 9 von 31 geklärt, 2 ausgeschlossen“).
   **Umbau oder Refactoring:** Der Vorher-Bericht gehört ins Interview, vor die Akzeptanzkriterien, nicht erst in den Bau. Nur lesend: alle betroffenen Dateien vollständig lesen, Varianten zählen (mit Befehl und Zählweise: Vorkommen oder Zeilen), Auffälligkeiten nennen. Er steht im Issue unter „Vorher-Bericht“ und die AK stützen sich darauf.
5. **Zwischenzusammenfassung** nach jedem Block (3 Sätze) zur Bestätigung.
6. **Ergebnis** im Format unten schreiben, den Lint (unten) selbst ausführen und den Entwurf zeigen. Ablage: Entwurfsdatei außerhalb des Repos (Ordner nennt das Projektprofil, sonst Home-Ordner `scratch/`). Anlegen des Issues nur nach ausdrücklichem Go.

## Kern-Dimensionen (für jedes Projekt)
Stand je Dimension: `offen` / `geklärt (Quelle)` / `ausgeschlossen (Grund)` / `nicht betroffen (bestätigt)`.

| Nr | Dimension | Leitfragen |
|---|---|---|
| K1 | Funktion und Fachlogik | Was soll nach dem Auftrag anders sein? Eingaben, Ausgaben, Sonderfälle (leer, null, sehr lang)? Wer darf das? |
| K2 | Nicht Teil dieses Auftrags | Was liegt nahe, gehört aber nicht dazu? Was bleibt bewusst offen? |
| K3 | Abhängigkeiten | Blockiert durch / blockiert andere Issues? Reihenfolge? |
| K4 | Abnahme und Testdaten | Woran sieht man „fertig“? Welche Testdaten, welches Prüf-Konto? |
| K5 | Oberfläche und Geräte | Welche Bildschirme, welche Größen, Touch-Bedienung? |
| K6 | Zustände und Fehlerwege | Leer-, Lade-, Fehlerzustand, Abbruch, Doppelklick, Zurück-Taste; was sieht der Nutzer bei einem Serverfehler (nie Rohtext)? Fehlermeldungen aus Sicht des Nutzers? |
| K7 | Barrierefreiheit | Kontrast, Tastaturbedienung, Namen für Screenreader, Touch-Ziele ≥ 44 px? |
| K8 | Themes und Darstellung | Betrifft die Änderung Farben, Bilder, Ausdrucke oder PDF? Welche Themes laut Projektprofil? |
| K9 | Texte und Begriffe | Ton und Begriffsregeln laut Projektprofil; Tatsachenbehauptungen belegt? Zahlen mit netto/brutto? |
| K10 | Sicherheit und Server-Durchsetzung | Wer ruft das auf? Prüft der Server Besitz und Rolle (nicht nur der Client)? Gibt es einen zweiten Schreibweg? Eingabe begrenzt? |
| K11 | Datenschutz | Welche personenbezogenen Daten, wohin, wie lange? |
| K12 | Nebenläufigkeit und Wiederholung | Doppelte Aufrufe, Wiederholung nach Fehler, Idempotenz, gleichzeitige Bearbeitung? |
| K13 | Zeit | Fristen, Zeitzonen, Ablauf, Sommerzeit? |
| K14 | Externe Systeme | Reihenfolge der Aufrufe, Fremdverhalten, Ausfall, Quoten, Browser-Regeln (CORS)? |
| K15 | Migration und Altbestand | Bestehende Daten, Rückwärtskompatibilität, Links und Sitzungen in Umlauf? |
| K16 | Deploy und Rollback | Was wird ausgeliefert (Frontend, Backend, Datenbank)? Reihenfolge, Rückweg? Berührt der Diff überhaupt ausgelieferte Pfade? |
| K17 | Beobachtbarkeit und Leistung | Wie sieht man Fehler im Betrieb? Messbare Grenzen (Ladezeit, Größe)? |
| K18 | Messung | Welche Ereignisse über den zentralen Wrapper; Eintrag in die Ereignis-Doku? |
| K19 | Auswirkungen auf andere Oberflächen | Website, Blog, Doku, Hilfetexte, Mails? |
| K20 | Prüfstufe | Was geht lokal, was nur lesend gegen Produktion, was nur im Handtest des Menschen? |

Projekt-Dimensionen (P1…Pn) stehen im Projektprofil. Der Agent fragt nur, was für diesen Auftrag offen ist.

## Ausgabeformat des Issues
Vorlage: `playbook/vorlagen/story-issue.md`. Pflichtteile (bei Umbau/Refactoring zusätzlich der Vorher-Bericht): Problem, Fundstelle, Auswirkung, nummerierte Akzeptanzkriterien („Angenommen …, wenn …, dann …. Prüfung: <Test | Befehl | Bild | Handtest>“, dazu die berührten Zustände wie geöffnetes Overlay, Fehlerzustand, Leerzustand, Ladezustand), Nicht Teil dieses Auftrags, Risikostufe mit Begründung (Pfade laut Risikoliste), Dimensionen-Tabelle, Entscheidungen (B-1, B-2 …), Offene Fragen (O-1, O-2 …), Abhängigkeiten, Preflight-Erwartung, Prüfstufe, Erledigt-Kriterium, Status-Log.

## Lint vor dem Zeigen
- Jedes AK hat „Angenommen/wenn/dann“ und eine Prüfung. Keine Wörter wie „schnell“, „intuitiv“, „sauber“ ohne Messwert.
- Kein „siehe Chat“, „wie besprochen“; jeder Verweis `<repo>#N` hat „Titel“.
- Jeder Verweis auf eine Nummer im Text (AK-n, B-n, O-n, K-n, P-n) zeigt auf einen vorhandenen Eintrag des Issues. Nach jedem Umbenennen, Einfügen oder Streichen alle Nummern neu prüfen.
- Jede Geldzahl mit „netto“ oder „brutto“.
- Begriffsregeln des Projektprofils eingehalten.
- Risikostufe stimmt mit `.factory/qa/risiko.mjs` überein oder die Abweichung ist begründet.
- Alle Dimensionen `geklärt`, `ausgeschlossen` oder `nicht betroffen (bestätigt)`. Sonst „Entwurf, unvollständig“.

## Nie
Dateien im Repo ändern, ein Issue anlegen, Labels setzen, Board ändern, eine Dimension von sich aus ausschließen, Zugangsdaten oder Nutzerdaten ins Issue schreiben.
