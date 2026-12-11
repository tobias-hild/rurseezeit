#!/usr/bin/env bash
# (d) Pushen und Mergen: Arbeits-Branches dürfen gepusht werden, nie die gesperrten Zweige, nie per Force; gemergt wird nie vom Agenten.
# Gesperrte Zweige = geschuetzte_zweige ohne push_erlaubt_zweige aus .factory/factory.conf.
# Blockiert: jedes Force-Muster (--force, -f, --force-with-lease, --force-if-includes, +<refspec>),
# --all, --mirror, jede Angabe eines gesperrten Zweigs als Ziel (auch HEAD:<zweig>, refs/heads/<zweig>, :<zweig>),
# ein Push ohne Zielangabe oder mit HEAD, wenn der aktuelle Branch gesperrt ist, sowie `--no-verify`
# bei `git push` (umgeht den Git-Hook).
# Zusätzlich (gh): `gh pr merge` in jeder Form, `gh api` mit Ziel .../pulls/<n>/merge oder .../merges (jede Methode),
# `gh api` mit DELETE/PUT/PATCH auf .../git/refs/heads/<geschützter Zweig> und GraphQL-Mutationen zum Mergen oder Ändern von Refs.
# Zusätzlich: jede Änderung oder Löschung von core.hooksPath (`git config …
# core.hooksPath` ohne --get/--get-all/--get-regexp/--get-urlmatch, `git -c core.hooksPath=… …`), weil
# das den Git-Hook (`.factory/git-hooks/pre-push`) umgehen oder abschalten würde - auch über `-C <Pfad>`
# auf einen anderen Worktree desselben Projekt-Repos (gleiches gemeinsames Git-Verzeichnis), nicht nur
# auf die Hauptarbeitskopie. Lesende Aufrufe (`--get core.hooksPath`) bleiben erlaubt, auch für
# scripts/setup-git-hooks.sh --pruefen und scripts/preflight.sh.
# Erlaubt bleiben zum Beispiel gh pr create, gh pr view, gh pr comment und lesende gh api-Aufrufe.
# Immer an, auch mit gesetztem Go-Kennzeichen. Liest nur den Befehlstext und den Branch-Namen; führt nichts aus.
# --- fail-closed-anfang (in allen vier Hooks gleich; pruefe-hooks.sh vergleicht die Kopien)
# Fehler des Hooks selbst blockieren (Exit 2), sonst laesst Claude Code den Aufruf durch. Meldung und Pruefungen
# nutzen nur Shell-Eingebautes, damit sie auch ohne jq, lib.sh und andere Werkzeuge funktionieren.
hook_name="${0##*/}"
stopp() { # $1 = was fehlt, $2 = Behebungsbefehl; die Eingabe des Hooks kommt nie in die Meldung
  { printf 'STOPP: Sicherheits-Hook %s kann nicht prüfen.\n' "$hook_name"
    printf 'Was fehlt: %s\n' "$1"
    printf 'So behebst du es (im Terminal, nicht im Agenten):\n  %s\n' "$2"
    printf 'Danach prüfen: .factory/hooks/pruefe-hooks.sh\n'
    printf 'Für den Agenten: Das nicht umgehen. Ändere keine Hook-Dateien und keine settings-Dateien. Gib diese Meldung vollständig an den Eigentümer des Projekts weiter und warte auf ihn.\n'
  } >&2
  exit 2
}
case "$0" in */*) dir="${0%/*}";; *) dir=.;; esac
dir="$(cd "$dir" && pwd)" || stopp "Der Ordner dieses Hooks ($dir) ist nicht lesbar." "ls -ld .factory/hooks"
jq --version >/dev/null 2>&1 || stopp "jq fehlt oder startet nicht (der Hook liest die Eingabe von Claude Code mit jq)." "brew install jq"
[ -r "$dir/lib.sh" ] || stopp "Die Datei lib.sh fehlt oder ist nicht lesbar ($dir/lib.sh)." 'cd "$(git rev-parse --show-toplevel)" && git status -sb .factory/hooks/lib.sh && git restore .factory/hooks/lib.sh'
. "$dir/lib.sh"
[ "${lib_geladen:-}" = 1 ] || stopp "Die Datei lib.sh lässt sich nicht vollständig laden ($dir/lib.sh)." 'cd "$(git rev-parse --show-toplevel)" && git status -sb .factory/hooks/lib.sh && git restore .factory/hooks/lib.sh'
# --- fail-closed-ende
# --- conf-anfang: Konfiguration .factory/factory.conf, streng geparst (nie source); Fehler blockieren
[ -r "$dir/factory-conf.sh" ] || stopp "Die Datei factory-conf.sh fehlt oder ist nicht lesbar ($dir/factory-conf.sh)." 'cd "$(git rev-parse --show-toplevel)" && git restore .factory/hooks/factory-conf.sh'
. "$dir/factory-conf.sh"
[ "${conf_parser_geladen:-}" = 1 ] || stopp "Die Datei factory-conf.sh lässt sich nicht vollständig laden ($dir/factory-conf.sh)." 'cd "$(git rev-parse --show-toplevel)" && git restore .factory/hooks/factory-conf.sh'
conf_lade_projekt "$dir"
# --- conf-ende
[ "$werkzeug" = "Bash" ] || exit 0
git --version >/dev/null 2>&1 || stopp "git fehlt oder startet nicht (der Hook liest damit Branch und Projektwurzel)." "xcode-select --install   # oder: brew install git"
cwd="$(printf '%s' "$eingabe" | jq -r '.cwd // ""')"; [ -n "$cwd" ] || cwd="$PWD"
aktuell="$(git -C "$cwd" branch --show-current 2>/dev/null)"
# Gemeinsames Git-Verzeichnis dieses Projekts. Die Projektwurzel kommt aus CLAUDE_PROJECT_DIR
# (setzt Claude Code für Hooks) oder, bei Handaufruf, aus Git im Arbeitsordner, NICHT aus dem Ort
# dieses Skripts: "$dir/../.." würde bei einer Ordner-Verknüpfung auf .factory/hooks außerhalb
# des Projekts landen (gemessen). Bewusst nicht das cwd der Hook-Eingabe: das ist der Ort
# des Befehls, nicht des Projekts. core.hooksPath wird gesperrt, wenn das Ziel-Repo des Aufrufs
# dasselbe gemeinsame Git-Verzeichnis hat (auch aus einem Worktree des Projekt-Repos),
# nicht in Wegwerf-Repos anderswo (nötig für pruefe-pre-push.sh und pruefe-hooks.sh selbst).
# Ist die Wurzel nicht bestimmbar, sperren wir Push- und core.hooksPath-Befehle (fail closed).
wurzel="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null)}"
projekt_common_dir=""
[ -n "$wurzel" ] && projekt_common_dir="$(git -C "$wurzel" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
ist_gesperrt() { local b; for b in $conf_push_gesperrt; do case "$1" in "$b"|"refs/heads/$b"|"origin/$b") return 0;; esac; done; return 1; }
geschuetzt_alt="$(conf_alternation "$conf_geschuetzte_zweige")"
while IFS= read -r zeile; do
  read -ra w <<< "$zeile"
  # --- gh: Merge-Wege sperren
  gh_ab=-1; idx=0
  for t in "${w[@]}"; do
    if [ "${t##*/}" = "gh" ] && [ "${w[0]}" != "echo" ]; then gh_ab=$idx; break; fi
    idx=$((idx+1))
  done
  if [ "$gh_ab" -ge 0 ]; then
    rest=("${w[@]:$((gh_ab+1))}")
    for ((k=0;k<${#rest[@]};k++)); do
      if [ "${rest[k]}" = "pr" ] && [ "${rest[k+1]:-}" = "merge" ]; then blockiere "merge" "gh pr merge"; fi
    done
    api=0; methode=""; ziele_gh=()
    for ((k=0;k<${#rest[@]};k++)); do
      t="${rest[k]}"; t="${t%\"}"; t="${t#\"}"; t="${t%\'}"; t="${t#\'}"
      [ "$t" = "api" ] && api=1
      case "$t" in
        -X|--method) methode="$(printf '%s' "${rest[k+1]:-}" | tr a-z A-Z)";;
        --method=*) methode="$(printf '%s' "${t#--method=}" | tr a-z A-Z)";;
        -X?*) methode="$(printf '%s' "${t#-X}" | tr a-z A-Z)";;
      esac
      ziele_gh+=("$t")
    done
    if [ "$api" = 1 ]; then
      for t in "${ziele_gh[@]}"; do
        if printf '%s' "$t" | grep -Eq '(^|/)pulls/[0-9]+/merge([?/]|$)|(^|/)merges([?/]|$)'; then blockiere "merge" "gh api auf $t"; fi
        if printf '%s' "$t" | grep -Eq "(^|/)git/refs/heads/($geschuetzt_alt)([?/]|\$)" && printf '%s' "$methode" | grep -Eq '^(DELETE|PUT|PATCH)$'; then blockiere "merge" "gh api $methode auf $t"; fi
        if printf '%s' "$t" | grep -Eq 'mergePullRequest|enablePullRequestAutoMerge|mergeBranch|updateRef|deleteRef'; then blockiere "merge" "GraphQL-Mutation ($t)"; fi
      done
    fi
  fi
  # --- core.hooksPath: Git-Hook darf nicht umgangen oder abgeschaltet werden
  git_ab=-1; idx=0
  for t in "${w[@]}"; do
    if [ "$t" = "git" ] && [ "${w[0]}" != "echo" ]; then git_ab=$idx; break; fi
    idx=$((idx+1))
  done
  if [ "$git_ab" -ge 0 ]; then
    rest=("${w[@]:$((git_ab+1))}")
    # Ziel-Repo dieses Aufrufs (git -C <pfad> ... oder sonst cwd); nur im Projekt-Repo gesperrt.
    c_ab=-1
    for ((k=0;k<${#rest[@]};k++)); do
      if [ "${rest[k]}" = "-C" ]; then c_ab=$k; break; fi
    done
    ziel_cwd="$cwd"
    if [ "$c_ab" -ge 0 ] && [ -n "${rest[$((c_ab+1))]:-}" ]; then
      wert="${rest[$((c_ab+1))]}"; wert="${wert%\"}"; wert="${wert#\"}"; wert="${wert%\'}"; wert="${wert#\'}"
      case "$wert" in /*) ziel_cwd="$wert";; *) ziel_cwd="$cwd/$wert";; esac
    fi
    if [ -z "$projekt_common_dir" ]; then
      betrifft=0; lesend=0
      for t in "${rest[@]}"; do
        [ "$t" = "push" ] && betrifft=1
        printf '%s' "$t" | grep -Eiq 'hookspath' && betrifft=1
        case "$t" in --get|--get-all|--get-regexp|--get-urlmatch) lesend=1;; esac
      done
      if [ "$betrifft" = 1 ] && [ "$lesend" = 0 ]; then
        blockiere "wurzel" "Projektwurzel nicht bestimmbar (CLAUDE_PROJECT_DIR leer und der Arbeitsordner ist kein Git-Repo), deshalb sind git push und core.hooksPath gesperrt. Tu das: Claude Code aus dem Projektordner starten bzw. CLAUDE_PROJECT_DIR setzen und den Befehl wiederholen."
      fi
    fi
    ziel_common_dir="$(git -C "$ziel_cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
    if [ -n "$ziel_common_dir" ] && [ -n "$projekt_common_dir" ] && [ "$ziel_common_dir" = "$projekt_common_dir" ]; then
      for ((k=0;k<${#rest[@]};k++)); do
        t="${rest[k]}"
        if [ "$t" = "-c" ] && printf '%s' "${rest[k+1]:-}" | grep -Eiq '^core\.hookspath='; then
          blockiere "hooksPath" "git -c core.hooksPath=... überschreibt den Hook-Pfad für diesen Aufruf"
        fi
        if printf '%s' "$t" | grep -Eiq '^-ccore\.hookspath='; then
          blockiere "hooksPath" "git -ccore.hooksPath=... überschreibt den Hook-Pfad für diesen Aufruf"
        fi
      done
      config_ab=-1
      for ((k=0;k<${#rest[@]};k++)); do
        if [ "${rest[k]}" = "config" ]; then config_ab=$k; break; fi
      done
      if [ "$config_ab" -ge 0 ]; then
        args=("${rest[@]:$((config_ab+1))}")
        nennt_hookspath=0; gelesen=0
        for a in "${args[@]}"; do
          printf '%s' "$a" | grep -Eiq 'hookspath' && nennt_hookspath=1
          case "$a" in --get|--get-all|--get-regexp|--get-urlmatch) gelesen=1;; esac
        done
        if [ "$nennt_hookspath" = 1 ] && [ "$gelesen" = 0 ]; then
          blockiere "hooksPath" "git config ... core.hooksPath ändert oder löscht den Hook-Pfad"
        fi
      fi
    fi
  fi
  i=0; ab=-1
  for t in "${w[@]}"; do
    if [ "$t" = "push" ] && [ "$i" -gt 0 ] && [ "${w[0]}" != "echo" ]; then
      # nur, wenn vor "push" ein "git" steht (Optionen wie -C <pfad> dazwischen erlaubt)
      for ((j=0;j<i;j++)); do [ "${w[j]}" = "git" ] && ab=$i; done
      break
    fi
    i=$((i+1))
  done
  [ "$ab" -ge 0 ] || continue
  positionell=()
  for ((k=ab+1;k<${#w[@]};k++)); do
    t="${w[k]}"; t="${t%\"}"; t="${t#\"}"; t="${t%\'}"; t="${t#\'}"
    case "$t" in
      --force|--force-with-lease|--force-with-lease=*|--force-if-includes|--mirror|--all) blockiere "push" "Force, --mirror oder --all ($t)";;
      --no-verify) blockiere "push" "--no-verify umgeht den Git-Hook";;
      --*) ;;
      -*) if printf '%s' "$t" | grep -Eq '^-[a-zA-Z]*f[a-zA-Z]*$'; then blockiere "push" "Force-Flag ($t)"; fi;;
      +*) blockiere "push" "Force-Refspec ($t)";;
      *) positionell+=("$t");;
    esac
  done
  # positionell: [Remote] [Refspec...]
  ziele=("${positionell[@]:1}")
  if [ "${#ziele[@]}" -eq 0 ]; then
    ist_gesperrt "$aktuell" && blockiere "push" "kein Ziel angegeben und aktueller Branch ist $aktuell (gesperrt: $conf_push_gesperrt)"
  fi
  for z in "${ziele[@]}"; do
    ziel="${z##*:}"; [ "$z" = "HEAD" ] && ziel="$aktuell"
    case "$z" in :*) ziel="${z#:}";; esac
    ist_gesperrt "$ziel" && blockiere "push" "Ziel $ziel ist ein gesperrter Zweig ($conf_push_gesperrt)"
    ist_gesperrt "$z" && blockiere "push" "Ziel $z ist ein gesperrter Zweig ($conf_push_gesperrt)"
  done
done <<< "$(printf '%s' "$befehl" | sed -E 's/(&&|\|\||[;|&])/\n/g')"
exit 0
