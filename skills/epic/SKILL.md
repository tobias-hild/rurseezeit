---
name: epic
description: Interview, das aus einem großen Vorhaben ein Epic-Issue mit Schnitt in Teil-Issues macht (Reihenfolge, Abhängigkeiten, Mindest-Akzeptanzkriterien je Teil-Issue). Aufbau wie /story, plus die Dimension „Schnitt in Teil-Issues“ und Statuspflege im Epic. Schreibt nur einen Entwurf; Anlegen erst nach Go.
---

# /epic: Vorhaben zu Epic mit Teil-Issues

## Ziel
Aus einem Vorhaben, das nicht in ein einzelnes Issue passt, ein Epic machen: ein Issue, das Ziel, Schnitt und Reihenfolge der Teil-Issues festhält, und für jedes Teil-Issue genug Mindest-Akzeptanzkriterien, dass `/story` es später ohne Rückfrage ausarbeiten kann. Das Interview endet erst, wenn jede Dimension „geklärt“ oder „ausgeschlossen“ ist.

## Regeln
Alle Regeln von `/story` (`skills/story/SKILL.md`) gelten unverändert: eine Frage pro Runde mit Empfehlung, erst im Repo lesen, „belegt“ nur mit Datei:Zeile aus eigener Lektüre (Inventuren, Übergaben und Chats gelten als „unverifiziert“), keine Obergrenze der Fragen, Ausschluss einer Dimension nur durch den Menschen, Verweise als `<repo>#N „Titel“`, keine Secrets. Zusätzlich:
- **Erkennung:** Der Titel eines Epics endet auf „(Epic)“. Teil-Issues tragen diesen Zusatz nicht.
- **Keine neuen Labels.** „Bereit“ ist die Board-Spalte, kein Label. Labels und Board ändert nur der Mensch nach ausdrücklichem Go (`/ready`).
- Das Epic enthält keine Bauanweisung. Die ausführlichen Akzeptanzkriterien je Teil-Issue entstehen später mit `/story` je Teil-Issue; hier stehen nur die Mindest-AK.
- Bei Umbau oder Refactoring gehört der Vorher-Bericht (nur lesend, Varianten mit Befehl und Zählweise) ins Interview, bevor geschnitten wird.

## Ablauf
1. **Preflight lesend** wie bei `/story`.
2. **Vorrecherche** wie bei `/story`; zusätzlich: gibt es schon ein Epic oder Teil-Issues zum Thema (Dubletten, Überschneidungen)?
3. **Schneller Durchgang:** Tabelle aller Dimensionen (Kern K1–K20, Profil P1…Pn, dazu E1 unten) mit „betrifft / betrifft nicht“, wie bei `/story`. Die Kern-Dimensionen werden hier für das Vorhaben als Ganzes beantwortet; was nur ein Teil-Issue betrifft, wird dort vermerkt.
4. **Detail-Interview** für die betroffenen Dimensionen, mit E1 zuletzt, weil der Schnitt auf den Antworten davor aufbaut.
5. **Zwischenzusammenfassung** nach jedem Block (3 Sätze).
6. **Ergebnis** im Format unten schreiben, Lint ausführen, Entwurf zeigen. Ablage wie bei `/story` außerhalb des Repos. Anlegen nur nach ausdrücklichem Go; erst das Epic, dann die Teil-Issues, damit die Nummern im Epic stimmen (Platzhalter nach dem Anlegen ersetzen und per Suche prüfen, dass keiner übrig ist).

## Zusätzliche Dimension
| Nr | Dimension | Leitfragen |
|---|---|---|
| E1 | Schnitt in Teil-Issues | Welche Teile lassen sich einzeln bauen, prüfen und ausliefern? Reihenfolge und Abhängigkeiten (was blockiert was)? Ist jedes Teil für sich nützlich oder zumindest gefahrlos? Kann das Vorhaben nach jedem Teil stehen bleiben? Risikostufe je Teil (höchste gewinnt für das Epic)? |

## Ausgabeformat des Epics
Titel: `[Bereich] Kurztitel (Epic)`. Aufbau wie `playbook/vorlagen/story-issue.md`, mit diesen Änderungen:
- **Akzeptanzkriterien des Epics** (AK-n): Wann ist das Vorhaben als Ganzes fertig? Messbar, aus Sicht des Nutzers.
- **Teil-Issues** (Tabelle, Pflicht): Nr im Epic (T-1, T-2 …), Titel, Reihenfolge, „blockiert durch“, Risikostufe, Mindest-AK je Teil-Issue (jeweils 1 bis 3 Zeilen im Format „Angenommen …, wenn …, dann …. Prüfung: …“), Issue-Verweis `<repo>#N „Titel“` sobald angelegt.
- **Reihenfolge und Abhängigkeiten:** als Liste oder Tabelle; keine Zyklen.
- **Statuspflege:** Abschnitt „Fortschritt“ im Epic, eine Zeile je erledigtem Teil-Issue (Datum, `<repo>#N „Titel“`, Commit oder PR). Wer ein Teil-Issue abschließt, ergänzt die Zeile im Epic. Das Epic wird erst geschlossen, wenn jedes Teil-Issue erledigt oder ausdrücklich gestrichen ist (mit Grund).
- Nicht Teil dieses Auftrags, Risikostufe, Dimensionen-Tabelle (inklusive E1), Entscheidungen (B-n), Offene Fragen (O-n), Abhängigkeiten, Preflight-Erwartung, Prüfstufe, Erledigt-Kriterium, Status-Log wie in der Vorlage.

## Lint vor dem Zeigen
Alle Prüfungen von `/story`, dazu:
- Titel endet auf „(Epic)“.
- Jedes Teil-Issue hat Titel, Reihenfolge, Abhängigkeit (oder „keine“) und mindestens ein Mindest-AK mit Prüfung.
- Jedes AK des Epics ist durch mindestens ein Teil-Issue abgedeckt; kein Teil-Issue ohne Bezug zu einem AK des Epics.
- Abhängigkeiten ohne Zyklus; die Reihenfolge widerspricht keiner Abhängigkeit.
- Die Risikostufe des Epics ist die höchste der Teil-Issues und stimmt mit `.factory/qa/risiko.mjs` überein oder die Abweichung ist begründet.
- Abschnitt „Fortschritt“ vorhanden (anfangs leer).
- Alle Nummern-Verweise (AK-, T-, B-, O-, K-, P-, E-Nummern) zeigen auf vorhandene Einträge.

## Nie
Dateien im Repo ändern, ein Issue anlegen, Labels setzen oder neue Labels erfinden, das Board ändern, eine Dimension von sich aus ausschließen, Teil-Issues ausarbeiten (das ist `/story`), Zugangsdaten oder Nutzerdaten ins Issue schreiben.
