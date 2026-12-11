# Schutz-Hooks (Claude Code, PreToolUse)

Technische Sperren für den Agenten. Die Hooks lesen nur den Befehlstext (JSON auf stdin) und blockieren mit Exit 2; sie führen nichts aus. Abhängigkeit: `jq`. Alles Projektspezifische steht in `.factory/factory.conf`, nicht im Code.

**Stand im Factory-Repo: angelegt, nicht aktiviert.** Aktivieren ist ein eigener Schritt des Menschen (Abschnitt „Aktivieren“).

| Skript | Sperrt |
|---|---|
| `schutz-geheimnisse.sh` | (a) Lesen und Bearbeiten von `.env*` (Bash und Datei-Werkzeuge) und die Muster aus `sperre_geheimnisse` |
| `schutz-produktionsabfrage.sh` | (b) die Muster aus `sperre_produktion` |
| `go-gate.sh` | (c) die Muster aus `sperre_deploy`, solange die Umgebungsvariable aus `go_variable` nicht den Wert `1` hat |
| `schutz-push.sh` | (d) `git push` auf gesperrte Zweige, jedes Force-Muster (`--force`, `-f`, `--force-with-lease`, `+<refspec>`), `--all`, `--mirror`, Push ohne Ziel auf einem gesperrten Zweig, `--no-verify` bei `git push`; Merge-Wege: `gh pr merge` (jede Form), `gh api` auf `…/pulls/<n>/merge` oder `…/merges` (jede Methode), `gh api` mit DELETE/PUT/PATCH auf `…/git/refs/heads/<geschützter Zweig>`, GraphQL-Mutationen `mergePullRequest`, `enablePullRequestAutoMerge`, `mergeBranch`, `updateRef`, `deleteRef`; außerdem jede Änderung oder Löschung von `core.hooksPath` im Projekt-Repo (`git config … core.hooksPath` ohne `--get`/`--get-all`/`--get-regexp`/`--get-urlmatch`, `git -c core.hooksPath=…`), auch über `-C <Pfad>` auf einen anderen Worktree desselben Repos (gleiches gemeinsames Git-Verzeichnis), damit der Git-Hook (siehe unten) nicht abgeschaltet wird. Arbeitsbranches dürfen gepusht werden; `gh pr create`, `gh pr view`, `gh pr comment` und lesende `gh api`-Aufrufe bleiben erlaubt. Immer an, auch mit Go. |

## Fail closed
Claude Code lässt jeden anderen Ausgang als Exit 2 mit nur einer Warnung durch. Deshalb blockieren auch interne Fehler der Hooks (Exit 2): `jq` fehlt, die Eingabe ist leer oder kein JSON-Objekt mit `tool_name`, `lib.sh` fehlt oder lädt nicht vollständig, bei `schutz-push.sh` zusätzlich `git` fehlt; ebenso eine fehlende oder ungültige `.factory/factory.conf` und ein fehlender Parser `factory-conf.sh`. Die Meldung (Name des Hooks, „Was fehlt“, Behebungsbefehl, Prüfhinweis, Anweisung an den Agenten) kommt aus `stopp()`, einem Block, der in jedem Hook gleich steht und nur Shell-Eingebautes nutzt, damit er ohne `jq` und `lib.sh` läuft; `pruefe-hooks.sh` vergleicht die vier Kopien. Die Eingabe des Hooks steht nie in der Meldung.

**Fehlendes oder nicht ausführbares Hook-Skript (Exit 127).** Das Fail-closed in den Skripten greift nur, wenn das Skript läuft. Fehlt das Skript selbst (gelöscht, umbenannt, Branch ohne `.factory/hooks`) oder ist es nicht ausführbar, endet der Aufruf mit Exit 127 beziehungsweise 126, und Claude Code lässt den Befehl mit einer bloßen Warnung durch (im Handtest gemessen: kein Schutz, ohne dass es auffällt). Deshalb prüft jeder Eintrag in `settings-ausschnitt.json` vor dem Aufruf selbst, ob das Skript eine ausführbare Datei ist: sonst Standardmeldung (Kopfzeile STOPP, was fehlt, Behebungsbefehl, Prüfhinweis, Anweisung an den Agenten) auf stderr und Exit 2, ohne `lib.sh` und ohne die Eingabe auszugeben; sonst `exec` des Skripts mit unverändertem stdin. Die Befehlszeile ist `sh -c '<Prüfung>' "$CLAUDE_PROJECT_DIR/.factory/hooks/<name>.sh"`; das Skript steht als `$0` im Aufruf, Leerzeichen im Pfad sind durch die Anführungszeichen abgedeckt. Getestet von `pruefe-eintraege.sh` (siehe unten).

**Projekt mit den alten Einträgen.** Steht in einer `settings.json` oder `settings.local.json` noch die frühere Form (`"command": "\"$CLAUDE_PROJECT_DIR\"/.factory/hooks/<name>.sh"`, ohne `sh -c`), ist das Projekt gegen ein fehlendes Skript **nicht** geschützt: die Skripte schützen weiter, solange sie da sind und laufen, aber fehlt eines, fällt dessen Sperre lautlos weg. Erkennen: `jq -r '.. | .command? // empty' .claude/settings.local.json | grep -v "sh -c"` listet die alten Einträge (Ausgabe leer = alle neu). Beheben: die vier Einträge durch die aus `settings-ausschnitt.json` ersetzen (`_hinweis` weglassen), die Sitzung neu starten und `.factory/hooks/pruefe-eintraege.sh .claude/settings.local.json` laufen lassen (prüft die Einträge der eigenen Datei, nicht nur die des Ausschnitts).

Ein Netz für unerwartete Fehler (`trap`) gibt es bewusst nicht: `trap … ERR` löste im Ursprungsprojekt in 3 von 130 Fällen Fehlalarme aus (gemessen), `trap … EXIT` auf Exit-Codes außer 0 und 2 fängt nach Code-Lage nichts (abgeleitet, nicht gemessen), weil die Hooks nur über ein ausdrückliches `exit` enden.

## Go-Kennzeichen
Der Mensch setzt die Variable aus `go_variable` (hier `FACTORY_GO`) beim Start der Sitzung (`FACTORY_GO=1 claude`), nur für einen Auftrag mit ausdrücklichem Go. Der Agent kann sie nicht setzen, weil Variablen eines Bash-Aufrufs nicht in den Hook-Prozess zurückwirken. Ein im Befehlstext selbst gesetztes Kennzeichen (`FACTORY_GO=1 …`, `export …`, `env …`) zählt nicht als Go. Das Go-Gate gilt nicht für `schutz-geheimnisse.sh`, `schutz-produktionsabfrage.sh` und `schutz-push.sh`: diese bleiben auch mit Go an. Pushen von Arbeitsbranches regelt `schutz-push.sh`, nicht das Go-Kennzeichen. Das Go eines anderen Projekts (andere Variable) gibt hier nichts frei.

## Aktivieren
Nichts davon geschieht beim Anlegen der Dateien; der Mensch führt es im Terminal aus.
1. Git-Hook: einmalig `scripts/setup-git-hooks.sh` (siehe unten).
2. Claude-Code-Hooks: den Block `hooks` aus `settings-ausschnitt.json` in `.claude/settings.json` oder `.claude/settings.local.json` übernehmen (das Feld `_hinweis` weglassen; die Einträge enthalten die Existenzprüfung, siehe „Fail closed“, und werden unverändert übernommen; die Pfade gehen vom Projektordner aus, `$CLAUDE_PROJECT_DIR`). Danach die Sitzung neu starten, Claude Code liest die Einstellungen nur beim Start.
3. Prüfen: `.factory/hooks/pruefe-hooks.sh`, `.factory/hooks/pruefe-eintraege.sh` (auch gegen die eigene Einstellungsdatei: `.factory/hooks/pruefe-eintraege.sh .claude/settings.local.json`) und `.factory/git-hooks/pruefe-pre-push.sh`.

## Trockentest `pruefe-hooks.sh`
Speist Beispieleingaben ein und zeigt je Fall den Exit-Code (0 durchgelassen, 2 blockiert). Die Beispielbefehle werden nicht ausgeführt. Aufruf aus dem Projektordner (die Projektwurzel kommt aus Git im Arbeitsordner, nicht aus dem Ort der Skripte); die Go-Variablen werden dabei zurückgesetzt. `schutz-push.sh` nimmt die Wurzel aus `CLAUDE_PROJECT_DIR`, sonst aus Git im Arbeitsordner; ist sie nicht bestimmbar, sperrt es `git push` und `core.hooksPath`-Änderungen.

Der Test hat zwei Teile. Der erste läuft gegen die echte Konfiguration des Repos (Geheimnisse, Push, Merge-Wege, Fail-closed). Der zweite („Sperrmuster, Go-Gate und Parser“) läuft in einem Wegwerf-Projekt mit erfundenen Befehlen (`deployctl`, `dbctl`) und eigener Konfiguration, weil die echte Konfiguration keine Sperrmuster hat; er prüft die Muster, das Go-Gate, einen geschützten Zweig mit Fast-Forward-Push und das Verhalten bei fehlender oder ungültiger Konfiguration.

## Trockentest `pruefe-eintraege.sh`
Führt die Befehlszeile jedes der vier Einträge so aus, wie sie in der JSON steht (`sh -c`), gegen Hook-Skripte in einem Wegwerf-Projekt mit Leerzeichen im Pfad. Je Eintrag: Skript erlaubend (Exit 0, stdin kommt Byte für Byte an), Skript blockierend (Exit 2, Meldung des Skripts durchgereicht), Skript fehlt, nicht ausführbar, ist ein Ordner, `CLAUDE_PROJECT_DIR` leer (jeweils Exit 2 mit vollständiger Meldung, Eingabe nicht in der Ausgabe). Dazu ein Lauf der echten Hooks über die Einträge. Mit einem Dateipfad als Argument prüft er die Einträge dieser Datei; die alte Form fällt dort mit 16 Abweichungen durch.

## Git-Hook `.factory/git-hooks/pre-push`
Zusätzlich gibt es einen echten Git-Hook, der auch außerhalb von Claude Code greift (anderes Werkzeug, anderer Rechner): `pre-push` liest die von Git auf stdin übergebenen Ref-Updates und blockiert rein lesend (Exit 1) Push und Löschen der gesperrten Zweige, das Löschen jedes geschützten Zweigs und jeden Nicht-Fast-Forward-Push; neue Branches, normale Fast-Forward-Pushes und das Löschen anderer Branches bleiben erlaubt. `git push --no-verify` umgeht ihn bewusst als Notausgang für den Menschen, der das Repo verantwortet.

- **Aktivieren pro Rechner:** einmalig `scripts/setup-git-hooks.sh` ausführen (der Mensch, nicht der Agent). Es setzt `core.hooksPath` ABSOLUT auf `.factory/git-hooks` im Hauptordner des Repos (nicht relativ); der Hauptordner wird über das gemeinsame Git-Verzeichnis bestimmt, nicht über den Ort des aufrufenden Worktrees. Bereits gesetzte abweichende Werte werden umgestellt, mit Meldung „umgestellt von … auf …“. Mit `--pruefen` nur lesend prüfen: vergleicht mit dem absoluten Sollwert und prüft zusätzlich, dass die Hook-Datei dort existiert und ausführbar ist (Exit 0 aktiv, Exit 1 nicht aktiv, mit Grund).
  - **Grenze:** Der Hook-Pfad zeigt auf den Hauptordner. Wechselt man DORT (nicht in einem zweiten Arbeitsordner) auf einen Branch ohne `.factory/git-hooks`, fehlt die Hook-Datei; `--pruefen` meldet das als „NICHT aktiv“. Ein zweiter Arbeitsordner (`git worktree`) auf einem Branch ohne diesen Ordner ist dagegen unschädlich, solange der Hauptordner den Ordner hat. Mit einem relativen `core.hooksPath` wäre genau das die Lücke: Git löst einen relativen Pfad gegen den aufrufenden Arbeitsordner auf, und der Hook liefe dort lautlos nicht (gemessen).
- **Test:** `.factory/git-hooks/pruefe-pre-push.sh` baut ein bares Remote und ein Arbeits-Repo in `/tmp` auf (kein Netzwerk, `core.hooksPath` nur in diesem Wegwerf-Repo) und prüft acht Fälle: Push auf und Löschen von `main`, neuer und bestehender Arbeitsbranch, Force-Push, Löschen eines Arbeitsbranches, dazu zwei zur Worktree-Lücke (ein Push aus einem zweiten Arbeitsordner auf einem Branch ohne `.factory/git-hooks` bleibt mit absolutem `core.hooksPath` blockiert; mit relativem Pfad rutscht er durch, nur zur Dokumentation der Ursache).

## Konfiguration `.factory/factory.conf`
Die Datei wird nie mit `source` geladen, sondern von `.factory/hooks/factory-conf.sh` streng gelesen (nur Shell-Eingebautes, es wird nichts ausgeführt): erlaubt sind Leerzeilen, Kommentarzeilen (`#`) und Zeilen `schluessel=wert`, jeder Schlüssel genau einmal, keine Inline-Kommentare. Den Parser nutzen die vier Claude-Code-Hooks und der Git-Hook `pre-push`.

| Schlüssel | Bedeutung | Factory |
|---|---|---|
| `projekt_name` | Name des Projekts | factory |
| `projekt_typ` | `saas` oder `website` (nur geprüft, nirgends ausgewertet) | website |
| `go_variable` | Name der Umgebungsvariablen für das Go (Wert `1`); je Projekt ein eigener Name | `FACTORY_GO` |
| `hauptzweig` | Hauptzweig; muss in `geschuetzte_zweige` stehen | main |
| `geschuetzte_zweige` | nie löschen, nie Nicht-Fast-Forward, kein `gh api`-Eingriff in den Ref | main |
| `push_erlaubt_zweige` | geschützte Zweige, auf die per Fast-Forward gepusht werden darf (Löschen bleibt gesperrt); der Hauptzweig darf nicht dabei sein; leer erlaubt | leer |
| `sperre_deploy` | Muster, die `go-gate.sh` ohne Go blockiert; leer = keine | leer |
| `sperre_geheimnisse` | Muster, die `schutz-geheimnisse.sh` zusätzlich zur `.env`-Sperre blockiert; leer = keine | leer |
| `sperre_produktion` | Muster, die `schutz-produktionsabfrage.sh` blockiert; leer = keine | leer |
| `repo_geteilt` | `ja` oder `nein` (Vertraulichkeit, nur gelesen und geprüft, noch ohne Logik) | nein |
| `privater_ordner` | Name des privaten Ordners (nur gelesen und geprüft, noch ohne Logik) | intern |
| `test_befehl`, `test_muster`, `test_muster_dateien`, `build_befehl`, `ausgeliefert_pfade`, `scratch_variable`, `scratch_standard` | Schlüssel für Nach-Merge-Skript und Scratch-Ordner; der Parser kennt und prüft sie, die Hooks verlangen sie nicht | nicht gesetzt (kommen mit den Skripten, die sie lesen) |

- **Sperrmuster:** durch Semikolon getrennt; ein Muster sind Wörter in dieser Reihenfolge (Zeichen: Buchstaben, Ziffern, `. _ : / = @ -`). Bei `go-gate.sh` müssen sie am Befehlsanfang stehen (Vorspann wie `FOO=1` oder `env` wird übersprungen, Optionen zwischen den Wörtern sind erlaubt); bei den beiden anderen Hooks dürfen sie irgendwo im Befehl stehen, mit beliebigem Text bis zum nächsten Trenner (`; & |`) zwischen den Wörtern.
- **Fail closed:** Fehlt die Datei, ist sie unlesbar, enthält sie eine ungültige Zeile oder fehlt ein Schlüssel der Hooks, blockieren alle vier Claude-Code-Hooks (Exit 2, Standardmeldung) und `pre-push` (Exit 1). Leere Werte sind nur bei `push_erlaubt_zweige` und den drei Sperrmustern erlaubt (und bei den Schlüsseln für Nach-Merge) und gelten als „keine“. Die Projektwurzel kommt wie bei `schutz-push.sh` aus `CLAUDE_PROJECT_DIR`, sonst aus Git im Arbeitsordner, zuletzt aus dem Ort der Hooks; `pre-push` liest die Datei aus dem Ordner über seinem eigenen (`core.hooksPath` zeigt absolut auf den Hauptordner).
- **Schutz der Datei:** Sie steuert die Sperren, deshalb steht sie in `.factory/risiko-pfade.txt` als „nur mit Go“, ebenso die Hooks selbst.
- **Neutrale Texte:** Die Standardmeldung der Hooks nennt keinen Namen: „So behebst du es (im Terminal, nicht im Agenten)“ und „Gib diese Meldung vollständig an den Eigentümer des Projekts weiter“. Sie läuft ohne Konfiguration, damit sie auch bei kaputter oder fehlender Datei erscheint.

## Hook-Timeouts und lokale Einstellungen
- **Timeouts sind nicht prüfbar** (Annahme, nicht gemessen): Die Zeitgrenze eines Hooks liegt in Claude Code, nicht in der Einstellung, und ein Hook, der hängt oder abbricht, zählt dort vermutlich wie jeder Ausgang ungleich 2, lässt den Aufruf also durch.
- **`.claude/settings.local.json` ist nicht versioniert** (steht üblicherweise in `.gitignore`). In einem `git worktree` fehlt die Datei deshalb; sie dort anlegen oder die Sitzung im Hauptordner starten. Claude Code liest die Datei aus dem Ordner, in dem es gestartet wurde.

## Grenzen (ehrlich)
- Nicht abgedeckt: Änderungen am Branchschutz selbst (`gh api … /branches/main/protection`), Merge über die Weboberfläche und Merge durch andere Werkzeuge als `git` und `gh` (zum Beispiel `curl` mit Token). Dagegen hilft nur der Branchschutz auf GitHub.
- Textmuster, kein Parser: Verschleierte Aufrufe (zum Beispiel über eine Variable, `eval`, `bash -c "…"` mit zusammengesetztem Text, ein Skript, das intern pusht) werden nicht erkannt. Die Hooks sind ein Sicherheitsnetz gegen Versehen, keine Sperre gegen einen böswilligen Agenten. Echter Schutz bleibt: Branchschutz auf dem Hauptzweig, kein Token mit Schreibrecht für den Agenten.
- Für `schutz-push.sh` im Einzelnen (abgeleitet, nicht Fall für Fall gemessen): abgekürzte Optionen, die der Textfilter nicht als bekanntes Muster erkennt (zum Beispiel `--no-ver` statt `--no-verify`), Umgebungsvariablen (`GIT_CONFIG_KEY`/`GIT_CONFIG_VALUE`/`GIT_CONFIG_COUNT`) und `--config-env` setzen `core.hooksPath` ebenfalls, ohne dass der Befehlstext `core.hooksPath` enthält. Echter Schutz bleibt auch hier der Branchschutz auf dem Hauptzweig (für private Repos je nach GitHub-Plan nicht verfügbar).
- Der Git-Hook `pre-push` greift nur bei `git push` auf diesem Rechner, nicht bei einem Merge über die GitHub-Weboberfläche oder `gh api`.
- Hooks anderer Harnesses gibt es hier nicht.
