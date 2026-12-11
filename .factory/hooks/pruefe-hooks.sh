#!/usr/bin/env bash
# Trockentest der Hook-Skripte: speist Beispiel-Eingaben als JSON ein und prüft den Exit-Code
# (0 = durchgelassen, 2 = blockiert). Die Beispielbefehle werden NIE ausgeführt, nur als Text gelesen.
# Aufruf: aus dem Projektordner (Arbeitsordner = Projekt-Repo): .factory/hooks/pruefe-hooks.sh
# Die Go-Variablen (FACTORY_GO, PROJEKT_GO) werden hier zurückgesetzt, damit das Ergebnis nicht von der Shell abhängt;
# der Block "Sperrmuster" unten setzt sie je Fall selbst.
unset FACTORY_GO PROJEKT_GO
dir="$(cd "$(dirname "$0")" && pwd)"
# Projektwurzel aus Git im Arbeitsordner, nicht aus "$dir/../.." (Verknüpfungen)
K="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FEHLER: Arbeitsordner ist kein Git-Repo; aus dem Projektordner aufrufen." >&2; exit 1; }
export CLAUDE_PROJECT_DIR="$K"  # so bestimmt schutz-push.sh dieselbe Wurzel wie unter Claude Code
fehler=0; n=0
t() { # skript werkzeug feld wert erwartet
  local json; json="$(jq -n --arg w "$2" --arg f "$3" --arg v "$4" '{tool_name:$w, tool_input:{($f):$v}}')"
  printf '%s' "$json" | "$dir/$1" 2>/dev/null; local rc=$?
  n=$((n+1)); if [ "$rc" = "$5" ]; then echo "ok    $1 | $2 $3=$4 -> $rc"; else echo "FEHLT $1 | $2 $3=$4 -> $rc (erwartet $5)"; fehler=$((fehler+1)); fi
}
G=schutz-geheimnisse.sh; P=schutz-produktionsabfrage.sh; O=go-gate.sh
t $G Bash command 'cat .env' 2
t $G Bash command 'cat .env.local' 2
t $G Bash command 'grep KEY ./.env.production' 2
t $G Bash command 'source .env' 2
t $G Read file_path '/Users/x/Dev/projekt/.env' 2
t $G Read file_path '/Users/x/Dev/projekt/src/environment.ts' 0
t $G Bash command 'ls src && npm run test' 0
t $G Bash command 'echo "secrets are fine"' 0
t $O Bash command 'git push origin main' 0
t $O Bash command 'git status -sb' 0
t $O Bash command 'git log --grep=push -1' 0
t $O Bash command 'git commit -m "push später"' 0
t $O Bash command 'npm run build' 0
t $O Read file_path 'x' 0
# --- schutz-push.sh: mit Wegwerf-Repos auf main bzw. feat (nur Branch-Namen werden gelesen)
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
git init -q -b main "$W/a" && git -C "$W/a" -c user.name=t -c user.email=t@t commit -q --allow-empty -m x
git init -q -b main "$W/b" && git -C "$W/b" -c user.name=t -c user.email=t@t commit -q --allow-empty -m x && git -C "$W/b" checkout -q -b feat
tp() { # cwd befehl erwartet
  local json; json="$(jq -n --arg c "$1" --arg v "$2" '{tool_name:"Bash", cwd:$c, tool_input:{command:$v}}')"
  printf '%s' "$json" | "$dir/schutz-push.sh" 2>/dev/null; local rc=$?
  n=$((n+1)); if [ "$rc" = "$3" ]; then echo "ok    schutz-push.sh | $(basename "$1"): $2 -> $rc"; else echo "FEHLT schutz-push.sh | $(basename "$1"): $2 -> $rc (erwartet $3)"; fehler=$((fehler+1)); fi
}
for c in 'git push origin main' 'git push origin HEAD:main' 'git push origin HEAD:refs/heads/main' 'git push origin :main' \
  'git push --force origin feat' 'git push -f origin feat' 'git push -fu origin feat' 'git push --force-with-lease origin feat' 'git push origin +feat' \
  'git push --all' 'git push --mirror' 'git -C /x push origin main' 'cd x && git push origin main' 'git status && git push -f origin feat'; do tp "$W/b" "$c" 2; done
tp "$W/a" 'git push' 2
tp "$W/a" 'git push origin' 2
tp "$W/a" 'git push origin HEAD' 2
tp "$W/b" 'git push' 0
tp "$W/b" 'git push origin' 0
tp "$W/b" 'git push origin feat' 0
tp "$W/b" 'git push -u origin feat' 0
tp "$W/b" 'git push origin HEAD' 0
tp "$W/b" 'git push origin arbeit/neu' 0
tp "$W/b" 'git status -sb' 0
tp "$W/b" 'git log --grep=push -1' 0
tp "$W/b" 'echo "git push origin main"' 0
# --- schutz-push.sh: --no-verify und core.hooksPath
for c in 'git push --no-verify origin feat' 'git push origin feat --no-verify'; do tp "$W/b" "$c" 2; done
# core.hooksPath wird nur im Projekt-Repo selbst gesperrt (cwd=$K oder -C <Projektpfad>), nicht in
# Wegwerf-Repos anderswo (das braucht .factory/git-hooks/pruefe-pre-push.sh in Schritt 6)
for c in 'git config core.hooksPath .factory/git-hooks' 'git config core.hooksPath ""' 'git config --unset core.hooksPath' \
  'git -c core.hooksPath=/tmp/x push origin feat' 'git -ccore.hooksPath=/tmp/x status'; do tp "$K" "$c" 2; done
tp "$W/b" "git -C $K config core.hooksPath .factory/git-hooks" 2
for c in 'git config --get core.hooksPath' 'git config --get-all core.hooksPath' 'git status -sb' 'echo "git config core.hooksPath x"'; do tp "$K" "$c" 0; done
# dieselben Fälle außerhalb des Projekt-Repos (Wegwerf-Repo) bleiben erlaubt
for c in 'git config core.hooksPath .factory/git-hooks' 'git config --unset core.hooksPath'; do tp "$W/b" "$c" 0; done
# --- schutz-push.sh: core.hooksPath-Sperre auch über einen Worktree desselben Repos
# Läuft mit einer KOPIE von .factory/hooks in einem Wegwerf-Repo (nicht dem echten
# schutz-push.sh aus $dir): die Kopie bekommt eine eigene Projektwurzel (CLAUDE_PROJECT_DIR
# = $hk) und der Aufruf kommt aus einem Worktree davon. Kein Schreibzugriff aufs Projekt-Repo.
hk="$W/hook-kopie"; mkdir -p "$hk"
git init -q -b main "$hk" && git -C "$hk" -c user.name=t -c user.email=t@t commit -q --allow-empty -m x
mkdir -p "$hk/.factory/hooks"; cp -RL "$dir/." "$hk/.factory/hooks/"
cp "$K/.factory/factory.conf" "$hk/.factory/factory.conf"  # die Kopie braucht dieselbe Konfiguration
git -C "$hk" add .factory && git -C "$hk" -c user.name=t -c user.email=t@t commit -q -m hooks
git -C "$hk" branch zweig
git -C "$hk" worktree add -q "$hk-wt" zweig
tpk() { # cwd befehl erwartet -- speist die KOPIE von schutz-push.sh (nicht $dir/schutz-push.sh)
  local json; json="$(jq -n --arg c "$1" --arg v "$2" '{tool_name:"Bash", cwd:$c, tool_input:{command:$v}}')"
  printf '%s' "$json" | CLAUDE_PROJECT_DIR="$hk" "$hk/.factory/hooks/schutz-push.sh" 2>/dev/null; local rc=$?
  n=$((n+1)); if [ "$rc" = "$3" ]; then echo "ok    schutz-push.sh(Kopie) | $2 -> $rc"; else echo "FEHLT schutz-push.sh(Kopie) | $2 -> $rc (erwartet $3)"; fehler=$((fehler+1)); fi
}
tpk "$hk-wt" "git -C $hk-wt config core.hooksPath /dev/null" 2
tpk "$hk-wt" "git config core.hooksPath /dev/null" 2
tpk "$hk-wt" "git -C $W/a config core.hooksPath /dev/null" 0
tpk "$hk-wt" "git config --get core.hooksPath" 0
# --- schutz-push.sh: Projektwurzel nicht bestimmbar (kein CLAUDE_PROJECT_DIR, Arbeitsordner kein Git-Repo): fail closed
# nur für Push und core.hooksPath; alles andere und lesende Aufrufe bleiben erlaubt
tw() { # befehl erwartet
  local json; json="$(jq -n --arg c "$W" --arg v "$1" '{tool_name:"Bash", cwd:$c, tool_input:{command:$v}}')"
  printf '%s' "$json" | (cd "$W" && env -u CLAUDE_PROJECT_DIR "$dir/schutz-push.sh") 2>/dev/null; local rc=$?
  n=$((n+1)); if [ "$rc" = "$2" ]; then echo "ok    schutz-push.sh(ohne Wurzel) | $1 -> $rc"; else echo "FEHLT schutz-push.sh(ohne Wurzel) | $1 -> $rc (erwartet $2)"; fehler=$((fehler+1)); fi
}
for c in 'git push origin feat' 'git config core.hooksPath x' 'git -c core.hooksPath=/tmp/x status'; do tw "$c" 2; done
for c in 'git status -sb' 'git config --get core.hooksPath' 'echo "git push origin feat"'; do tw "$c" 0; done
# --- schutz-push.sh: gh-Merge-Wege
for c in 'gh pr merge' 'gh pr merge 137' 'gh pr merge --squash --delete-branch' 'gh pr merge 137 --auto' 'gh -R owner/repo pr merge 137' 'cd x && gh pr merge 5' \
  'gh api -X PUT repos/o/r/pulls/137/merge' 'gh api --method PUT repos/o/r/pulls/137/merge' 'gh api repos/o/r/pulls/137/merge -X PUT' 'gh api --method=PUT /repos/o/r/pulls/137/merge' 'gh api -XPUT repos/o/r/pulls/137/merge' 'gh api repos/o/r/pulls/137/merge -f commit_title=x' \
  'gh api -X POST repos/o/r/merges -f base=main -f head=x' 'gh api repos/o/r/merges -f base=main -f head=x' \
  'gh api -X DELETE repos/o/r/git/refs/heads/main' 'gh api -X PATCH repos/o/r/git/refs/heads/main -f sha=x' 'gh api --method PUT repos/o/r/git/refs/heads/main' 'gh api --method patch /repos/o/r/git/refs/heads/main' \
  'gh api graphql -f query="mutation { mergePullRequest(input:{pullRequestId:\"x\"}) { clientMutationId } }"' 'gh api graphql -f query="mutation { enablePullRequestAutoMerge(input:{}) { clientMutationId } }"'; do tp "$W/b" "$c" 2; done
for c in 'gh pr create --draft --title "Merge-Regeln" --body-file b.md' 'gh pr create --title "x" --body "bitte nicht merge"' 'gh pr view 137' 'gh pr view 137 --json mergeable' 'gh pr list' 'gh pr comment 137 --body "merge folgt durch den Menschen"' 'gh pr checks 137' 'gh pr diff 137' \
  'gh api repos/o/r/pulls/137' 'gh api repos/o/r/pulls/137/files' 'gh api -X GET repos/o/r/pulls/137/merge-base' 'gh api repos/o/r/git/refs/heads/main' 'gh api -X GET repos/o/r/git/refs/heads/main' \
  'gh api -X POST repos/o/r/pulls -f title=x -f head=feat -f base=main' 'gh api -X POST repos/o/r/issues/5/comments -F body=@b.md' 'gh api --method PATCH repos/o/r/issues/comments/1 -F body=@b.md' 'gh api -X DELETE repos/o/r/git/refs/heads/feat' 'gh api -X PATCH repos/o/r/git/refs/heads/arbeit/neu -f sha=x' \
  'gh api -X DELETE repos/o/r/git/refs/heads/main-feature' 'gh api -X DELETE repos/o/r/git/refs/heads/mainline' 'gh api -X PUT repos/o/r/pulls/137/requested_reviewers' 'gh issue list' 'gh label list' 'echo "gh pr merge 5"' 'git log --grep="gh pr merge"'; do tp "$W/b" "$c" 0; done
# --- Sperrmuster, Go-Gate und Parser (NEU im Factory-Repo, nicht Teil der 159 Fälle des Ursprungs): die Konfiguration des
# Factory-Repos hat keine Sperrmuster, deshalb läuft dieser Block in einem Wegwerf-Projekt mit erfundenen Befehlen
# (deployctl, dbctl) und eigener Konfiguration. Kopie der Hooks, eigene Projektwurzel, nichts wird ausgeführt.
S="$W/projekt"; mkdir -p "$S/.factory/hooks"
git init -q -b main "$S" && git -C "$S" -c user.name=t -c user.email=t@t commit -q --allow-empty -m x
cp -RL "$dir/." "$S/.factory/hooks/"
printf '%s\n' projekt_name=fixture projekt_typ=website go_variable=PROJEKT_GO hauptzweig=main 'geschuetzte_zweige=main hold' push_erlaubt_zweige=hold \
  'sperre_deploy=deployctl publish; dbctl apply' 'sperre_geheimnisse=dbctl secrets' 'sperre_produktion=dbctl query --linked' repo_geteilt=nein privater_ordner=intern > "$S/.factory/factory.conf"
tn() { # skript werkzeug feld wert erwartet [Umgebung, z. B. PROJEKT_GO=1]
  local json; json="$(jq -n --arg w "$2" --arg f "$3" --arg v "$4" --arg c "$S" '{tool_name:$w, cwd:$c, tool_input:{($f):$v}}')"
  printf '%s' "$json" | env "${6:-NIX=}" CLAUDE_PROJECT_DIR="$S" "$S/.factory/hooks/$1" 2>/dev/null; local rc=$?
  n=$((n+1)); if [ "$rc" = "$5" ]; then echo "ok    Muster $1 | $2 $3=$4 ${6:+[$6] }-> $rc"; else echo "FEHLT Muster $1 | $2 $3=$4 ${6:+[$6] }-> $rc (erwartet $5)"; fehler=$((fehler+1)); fi
}
for c in 'dbctl secrets list' 'dbctl --workdir x secrets set A=1'; do tn $G Bash command "$c" 2; done
for c in 'echo "secrets are fine"' 'dbctl migrate list'; do tn $G Bash command "$c" 0; done
for c in 'dbctl query --linked "select 1"' 'dbctl query "select 1" --linked'; do tn $P Bash command "$c" 2; done
for c in 'dbctl query -f x.sql' 'dbctl migrate list'; do tn $P Bash command "$c" 0; done
for c in 'deployctl publish --prod --dir=out' 'dbctl apply' 'dbctl --yes apply'; do tn $O Bash command "$c" 2; done
# ein im Befehl selbst gesetztes Go-Kennzeichen zählt nicht als Go
for c in 'PROJEKT_GO=1 deployctl publish --prod' 'PROJEKT_GO="1" deployctl publish --prod' "PROJEKT_GO='1' deployctl publish --prod" 'FOO=bar PROJEKT_GO=1 deployctl publish --prod' \
  'export PROJEKT_GO=1 deployctl publish --prod' 'export PROJEKT_GO=1; deployctl publish --prod' 'env PROJEKT_GO=1 deployctl publish --prod' 'env PROJEKT_GO=1 dbctl apply' 'PROJEKT_GO=1 dbctl apply'; do tn $O Bash command "$c" 2; done
for c in 'dbctl migrate list' 'git status -sb' 'git log --grep=deployctl -1' 'git commit -m "deployctl publish später"' 'npm run build'; do tn $O Bash command "$c" 0; done
# Go in der Umgebung (so startet der Mensch die Sitzung): nur das Go dieses Projekts gibt frei
tn $O Bash command 'deployctl publish --prod' 0 PROJEKT_GO=1
tn $O Bash command 'dbctl apply' 0 PROJEKT_GO=1
tn $O Bash command 'deployctl publish --prod' 2 FACTORY_GO=1
tn $O Bash command 'deployctl publish --prod' 2 PROJEKT_GO=0
# ... und gibt nie frei, was das Go-Gate nicht regelt
tn $P Bash command 'dbctl query --linked "select 1"' 2 PROJEKT_GO=1
tn $G Bash command 'dbctl secrets list' 2 PROJEKT_GO=1
tn $G Bash command 'cat .env' 2 PROJEKT_GO=1
# Push mit geschütztem Zweig, auf den per Fast-Forward gepusht werden darf (hold): nur main ist gesperrt
tn schutz-push.sh Bash command 'git push origin hold' 0
tn schutz-push.sh Bash command 'git push origin main' 2
tn schutz-push.sh Bash command 'git push' 2
# Konfiguration fehlt oder ist ungültig: alle vier Hooks blockieren (fail closed)
S0="$W/ohne-conf"; mkdir -p "$S0/.factory"; git init -q -b main "$S0"
S1="$W/kaputt-conf"; mkdir -p "$S1/.factory"; git init -q -b main "$S1"
# vier ungültige Konfigurationen: eine Zeile ohne schluessel=wert, ein doppelter Schlüssel, zwei ungültige Werte
# (die Werte ersetzen die gültigen Zeilen, damit sie nicht als "doppelt" scheitern)
ungueltig() { # Nr
  case "$1" in
    1) { cat "$S/.factory/factory.conf"; echo unsinn; } ;;
    2) { cat "$S/.factory/factory.conf"; echo hauptzweig=main; } ;;
    3) sed 's/^projekt_typ=website$/projekt_typ=anders/' "$S/.factory/factory.conf" ;;
    4) sed 's/^go_variable=PROJEKT_GO$/go_variable=klein/' "$S/.factory/factory.conf" ;;
  esac
}
tc() { # Wurzel Hook Erwartet; Eingabe ist ein gültiger Aufruf
  local json; json="$(jq -n '{tool_name:"Bash", tool_input:{command:"ls"}}')"
  printf '%s' "$json" | CLAUDE_PROJECT_DIR="$1" "$S/.factory/hooks/$2" >/dev/null 2>&1; local rc=$?
  n=$((n+1)); if [ "$rc" = "$3" ]; then echo "ok    Konfiguration $2 | $4 -> $rc"; else echo "FEHLT Konfiguration $2 | $4 -> $rc (erwartet $3)"; fehler=$((fehler+1)); fi
}
for h in go-gate.sh schutz-geheimnisse.sh schutz-produktionsabfrage.sh schutz-push.sh; do
  tc "$S0" $h 2 "factory.conf fehlt"
  for i in 1 2 3 4; do ungueltig $i > "$S1/.factory/factory.conf"; tc "$S1" $h 2 "ungültige Konfiguration Nr. $i"; done
  tc "$S" $h 0 "gültige Konfiguration, harmloser Befehl"
done
# --- Fail-closed: interne Fehler der Hooks blockieren (Exit 2) statt still durchzulassen.
# Je Fall: Exit 2 und eine Meldung mit Hook-Name, "Was fehlt", Behebungsbefehl, Prüfhinweis, Agenten-Anweisung;
# die Eingabe (hier mit Marker) steht nie in der Meldung.
bashbin="$(command -v bash)"
ohne_jq="$W/ohne-jq"; ohne_git="$W/ohne-git"; ohne_lib="$W/ohne-lib"; lib_kurz="$W/lib-kurz"; mkdir "$ohne_jq" "$ohne_git" "$ohne_lib" "$lib_kurz"
for c in cat grep dirname git env; do ln -s "$(command -v $c)" "$ohne_jq/$c"; done
for c in cat grep dirname jq env; do ln -s "$(command -v $c)" "$ohne_git/$c"; done
cp -RL "$dir/." "$ohne_lib/"; rm "$ohne_lib/lib.sh"
cp -RL "$dir/." "$lib_kurz/"; head -n 5 "$dir/lib.sh" > "$lib_kurz/lib.sh"  # abgeschnitten: Marker lib_geladen fehlt
GUELTIG='{"tool_name":"Bash","tool_input":{"command":"ls"}}'; KAPUTT='GEHEIM-MARKER-4711 {'
tf() { # label skript eingabe was behebung befehl...
  local label="$1" sk="$2" ein="$3" was="$4" fix="$5"; shift 5; local out rc
  out="$(printf '%s' "$ein" | "$@" 2>&1 >/dev/null; echo "rc=${PIPESTATUS[1]}")"; rc="${out##*rc=}"
  n=$((n+1)); local ok=1
  [ "$rc" = 2 ] || ok=0
  for s in "STOPP: Sicherheits-Hook $sk kann nicht prüfen." "Was fehlt: " "$was" "$fix" "Danach prüfen: .factory/hooks/pruefe-hooks.sh" "So behebst du es (im Terminal, nicht im Agenten)" "Gib diese Meldung vollständig an den Eigentümer des Projekts weiter"; do
    case "$out" in *"$s"*) ;; *) ok=0;; esac
  done
  case "$out" in *GEHEIM-MARKER*) ok=0;; esac
  if [ "$ok" = 1 ]; then echo "ok    $sk | fail-closed: $label -> 2"; else echo "FEHLT $sk | fail-closed: $label -> $rc (erwartet 2 mit vollständiger Meldung)"; fehler=$((fehler+1)); fi
}
for h in go-gate.sh schutz-geheimnisse.sh schutz-produktionsabfrage.sh schutz-push.sh; do
  tf "jq fehlt (PATH ohne jq)" $h "$GUELTIG" "jq fehlt" "brew install jq" env PATH="$ohne_jq" "$bashbin" "$dir/$h"
  tf "Eingabe kein JSON" $h "$KAPUTT" "kein gültiges JSON-Objekt" "claude --version" "$dir/$h"
  tf "Eingabe leer" $h "" "war leer" "claude --version" "$dir/$h"
  tf "JSON ohne tool_name" $h '{"tool_input":{"command":"ls"}}' "kein gültiges JSON-Objekt" "claude --version" "$dir/$h"
  tf "lib.sh fehlt" $h "$GUELTIG" "lib.sh fehlt" "git restore .factory/hooks/lib.sh" "$ohne_lib/$h"
  tf "lib.sh abgeschnitten" $h "$GUELTIG" "lib.sh lässt sich nicht vollständig laden" "git restore .factory/hooks/lib.sh" "$lib_kurz/$h"
done
tf "git fehlt (PATH ohne git)" schutz-push.sh "$GUELTIG" "git fehlt" "xcode-select --install" env PATH="$ohne_git" "$bashbin" "$dir/schutz-push.sh"
# die Meldungsfunktion steht in jedem Hook gleich (sie darf nicht von lib.sh abhängen, deshalb Kopie je Hook)
blk() { sed -n '/^# --- fail-closed-anfang/,/^# --- fail-closed-ende/p' "$dir/$1" | cksum; }
n=$((n+1)); if [ -n "$(blk go-gate.sh | tr -d ' 0-9')" ] || [ "$(blk go-gate.sh)" != "$(blk schutz-geheimnisse.sh)" ] || [ "$(blk go-gate.sh)" != "$(blk schutz-produktionsabfrage.sh)" ] || [ "$(blk go-gate.sh)" != "$(blk schutz-push.sh)" ] || [ "$(sed -n '/^# --- fail-closed-anfang/,/^# --- fail-closed-ende/p' "$dir/go-gate.sh" | wc -l)" -lt 10 ]; then
  echo "FEHLT fail-closed: Block in den vier Hooks nicht gleich oder leer"; fehler=$((fehler+1)); else echo "ok    fail-closed: Block in den vier Hooks gleich"; fi
echo "Zusammenfassung: $n Fälle, $fehler Abweichung(en)"
[ "$fehler" = 0 ]
