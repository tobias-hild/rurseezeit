Closes <repo>#<N> „<Titel>“
Risikostufe: frei | mit Prüfung | nur mit Go (Begründung: berührte Pfade)

## 1. Preflight (gemessen)
`git status -sb` und `git log -1 --oneline` vor Beginn; Abweichung vom Auftrag: ja/nein (Beschreibung).

## 2. Aktionen
| Aktion | Ziel | Ergebnis | Link oder ID |
|---|---|---|---|

## 3. Änderungen vorher/nachher
`git diff --stat` (Ausgabe einfügen) und die Änderungen als Diff (bei mehr als 300 Zeilen als Datei anhängen und hier nennen).

## 4. Zahlen mit Rechenweg
Jede Zahl: `Name = alt + neu = Ergebnis`, Herkunft `gemessen` / `laut Bericht` / `laut <Person>` / `Annahme`. Beträge mit netto oder brutto.

## 5. Akzeptanzkriterien
| AK | Ergebnis | Beleg (Test, Befehl, Bild) |
|---|---|---|

## 6. Abweichungen vom Auftrag
Keine / Liste.

## 7. Mutationsproben
Je neue Bedingung: Datei:Zeile, Mutation, roter Test (Name).

## 8. Deploy-Hinweis
Berührt der Diff Pfade, die laut Projektprofil ausgeliefert werden (Quellcode, Backend, öffentliche Dateien)? Wenn nein: „Keine Auslieferung nötig, weil …“. Deploys nur vom Hauptzweig nach dem Merge.

## 9. Stand
`git status -sb`. Nichts gepusht außer dem Arbeitsbranch, nichts deployt, keine Migration angewendet (oder: genaue Angabe).
