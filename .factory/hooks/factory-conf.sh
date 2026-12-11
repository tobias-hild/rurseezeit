# Gemeinsamer, strenger Parser für .factory/factory.conf. Wird eingelesen (source), nicht ausgeführt;
# die Konfiguration selbst wird NIE mit source geladen. Nur Shell-Eingebautes (kein jq, sed, grep), damit er auch dort
# läuft, wo Hooks und Preflight sonst Werkzeuge vermissen. Genutzt von den vier Claude-Code-Hooks, vom Git-Hook
# pre-push und von scripts/preflight.sh.
# Es werden keine Befehle aus der Datei ausgeführt und keine Werte ausgewertet: jede Zeile wird gegen ein festes Muster
# geprüft und mit printf -v in conf_<schluessel> abgelegt.
conf_parser_geladen=1

# Schlüssel der Hooks und neue Schlüssel für nach-merge.sh und die Scratch-Ordner. Jeder Aufrufer
# nennt bei conf_lade die Schlüssel, die er braucht; ohne Angabe gelten die der Hooks (die Hooks verlangen die neuen nicht).
# Bekannt sind immer alle: ein unbekannter Schlüssel ist ein Fehler, ein vorhandener wird immer geprüft.
conf_schluessel_hooks="projekt_name projekt_typ go_variable hauptzweig geschuetzte_zweige push_erlaubt_zweige sperre_deploy sperre_geheimnisse sperre_produktion repo_geteilt privater_ordner"
conf_schluessel_neu="test_befehl test_muster test_muster_dateien build_befehl ausgeliefert_pfade scratch_variable scratch_standard"
conf_schluessel="$conf_schluessel_hooks $conf_schluessel_neu"
# Leere Werte sind nur bei Sperrmustern, den Zweigen mit Fast-Forward-Push und den Schritten von nach-merge.sh erlaubt:
# "keine", bei den Schritten "nicht konfiguriert".
conf_leer_erlaubt=" push_erlaubt_zweige sperre_deploy sperre_geheimnisse sperre_produktion test_befehl test_muster test_muster_dateien build_befehl ausgeliefert_pfade "
conf_fix='git restore --source=main -- .factory/factory.conf   # oder die genannte Zeile in .factory/factory.conf korrigieren (Aufbau: .factory/hooks/README.md, Abschnitt Konfiguration)'

# conf_lade <Datei> [Pflichtschlüssel ...]: setzt conf_<schluessel> (Listen: ein Eintrag je Zeile) und conf_push_gesperrt;
# Rückgabe 0 = gültig. Sonst Rückgabe 1 und conf_fehler (alle Fehler, durch "; " getrennt). Auch nach einem Fehler tragen die
# gültigen Zeilen ihre Werte (der Preflight liest so den Scratch-Ordner, wenn eine andere Zeile kaputt ist).
conf_lade() {
  local datei="$1" pflicht z k v n=0 s gesehen=" " fehler="" liste w m rest e
  shift; pflicht="$*"; [ -n "$pflicht" ] || pflicht="$conf_schluessel_hooks"
  local re_kv='^([a-z_]+)[[:space:]]*=[[:space:]]*(.*)$'
  local re_name='^[A-Za-z0-9][A-Za-z0-9 ._-]*$' re_var='^[A-Z][A-Z0-9_]*$' re_zweig='^[A-Za-z0-9._/-]+$'
  local re_wort='^[A-Za-z0-9._:/=@-]+$' re_ordner='^[A-Za-z0-9._-]+$'
  # Listen werden erst nach dieser Zeichenprüfung an Wortauftrennung ($v unquotiert) übergeben: kein Glob (* ? [) möglich.
  local re_befehl='^[A-Za-z0-9._:/=@+,-]+([[:space:]]+[A-Za-z0-9._:/=@+,-]+)*$' re_pfad='^!?[A-Za-z0-9._/*-]+$'
  local re_scratch='^(~/|/)[A-Za-z0-9._/-]+$'
  local re_zweige='^[A-Za-z0-9._/[:space:]-]+$' re_muster='^[A-Za-z0-9._:/=@[:space:]-]+$'
  conf_fehler=""; conf_push_gesperrt=""
  for s in $conf_schluessel; do printf -v "conf_$s" '%s' ""; done
  if [ ! -e "$datei" ]; then conf_fehler="Die Konfiguration .factory/factory.conf fehlt"; return 1; fi
  if [ ! -f "$datei" ] || [ ! -r "$datei" ]; then conf_fehler="Die Konfiguration .factory/factory.conf ist nicht lesbar"; return 1; fi
  while IFS= read -r z || [ -n "$z" ]; do
    n=$((n+1))
    z="${z%$'\r'}"; z="${z#"${z%%[![:space:]]*}"}"; z="${z%"${z##*[![:space:]]}"}"
    [ -n "$z" ] || continue
    case "$z" in "#"*) continue;; esac
    if ! [[ $z =~ $re_kv ]]; then fehler="$fehler; Zeile $n ist keine Zeile der Form schluessel=wert"; continue; fi
    k="${BASH_REMATCH[1]}"; v="${BASH_REMATCH[2]}"
    case " $conf_schluessel " in *" $k "*) ;; *) fehler="$fehler; Zeile $n: unbekannter Schlüssel $k"; continue;; esac
    case "$gesehen" in *" $k "*) fehler="$fehler; Zeile $n: Schlüssel $k kommt mehrfach vor"; continue;; esac
    gesehen="$gesehen$k "
    if [ -z "$v" ]; then
      case "$conf_leer_erlaubt" in *" $k "*) continue;; esac
      fehler="$fehler; Zeile $n: Schlüssel $k hat keinen Wert"; continue
    fi
    e=""
    case "$k" in
      projekt_name) [[ $v =~ $re_name ]] || e="nur Buchstaben, Ziffern, Leerzeichen, Punkt, Unterstrich und Bindestrich";;
      projekt_typ) case "$v" in saas|website) ;; *) e="erlaubt sind saas und website";; esac;;
      go_variable) [[ $v =~ $re_var ]] || e="nur Großbuchstaben, Ziffern und Unterstrich, beginnend mit einem Buchstaben";;
      hauptzweig) [[ $v =~ $re_zweig ]] || e="kein gültiger Zweigname";;
      geschuetzte_zweige|push_erlaubt_zweige)
        liste=""
        [[ $v =~ $re_zweige ]] || { fehler="$fehler; Zeile $n: Wert von $k ungültig (nur Zweignamen, durch Leerzeichen getrennt)"; continue; }
        for w in $v; do [[ $w =~ $re_zweig ]] || { e="kein gültiger Zweigname: $w"; break; }; liste="$liste$w"$'\n'; done
        [ -n "$e" ] || v="${liste%$'\n'}";;
      sperre_deploy|sperre_geheimnisse|sperre_produktion)
        liste=""; rest="$v;"
        while [ -n "$rest" ]; do
          m="${rest%%;*}"; rest="${rest#*;}"
          m="${m#"${m%%[![:space:]]*}"}"; m="${m%"${m##*[![:space:]]}"}"
          [ -n "$m" ] || { e="leeres Muster zwischen Semikolons"; break; }
          [[ $m =~ $re_muster ]] || { e="ungültiges Zeichen im Muster"; break; }
          case "$m" in -*) e="ein Muster darf nicht mit einer Option beginnen: $m"; break;; esac
          m="$(for w in $m; do [[ $w =~ $re_wort ]] || { printf 'X'; exit; }; printf '%s ' "$w"; done)"
          case "$m" in *X*) e="ungültiges Wort im Muster"; break;; esac
          liste="$liste${m% }"$'\n'
        done
        [ -n "$e" ] || v="${liste%$'\n'}";;
      repo_geteilt) case "$v" in ja|nein) ;; *) e="erlaubt sind ja und nein";; esac;;
      privater_ordner) { [[ $v =~ $re_ordner ]] && [ "$v" != . ] && [ "$v" != .. ]; } || e="kein gültiger Ordnername";;
      test_befehl|build_befehl)
        # Wird ohne eval nach einfacher Wortzerlegung ausgeführt: Shell-Metazeichen (; & | < > $ ` ( ) { } * ? [ ] ~ ! # Anführungszeichen \) sind ein Fehler.
        if ! [[ $v =~ $re_befehl ]]; then e="Shell-Metazeichen oder Sonderzeichen sind nicht erlaubt (nur Wörter aus Buchstaben, Ziffern und . _ : / = @ + , -)"
        else case "${v%%[[:space:]]*}" in -*|*=*) e="das erste Wort muss ein Programm sein";; esac; fi
        [ -n "$e" ] || { liste=""; for w in $v; do liste="$liste$w "; done; v="${liste% }"; };;
      test_muster|test_muster_dateien)
        # Reguläres Ausdruck (ERE) mit einer Fanggruppe für die Zahl; wird nur mit [[ =~ ]] angewendet, nie als Befehl.
        [[ "" =~ $v ]]; [ $? -ne 2 ] || e="kein gültiger regulärer Ausdruck";;
      ausgeliefert_pfade)
        liste=""
        set -f  # Glob-Zeichen (*) dürfen bei der Wortauftrennung nicht gegen Dateien aufgelöst werden
        for w in $v; do
          { [[ $w =~ $re_pfad ]] && case "$w" in /*|!/*|*..*) false;; esac; } || { e="ungültiger Pfad: $w (relativ, nur Buchstaben, Ziffern, . _ - / *, mit ! davor für Ausnahmen)"; break; }
          liste="$liste$w"$'\n'
        done
        set +f
        [ -n "$e" ] || v="${liste%$'\n'}";;
      scratch_variable) [[ $v =~ $re_var ]] || e="nur Großbuchstaben, Ziffern und Unterstrich, beginnend mit einem Buchstaben";;
      scratch_standard) { [[ $v =~ $re_scratch ]] && case "$v" in *..*) false;; esac; } || e="absoluter Pfad oder Pfad mit ~/ davor, nur Buchstaben, Ziffern, . _ - /, ohne ..";;
    esac
    if [ -n "$e" ]; then fehler="$fehler; Zeile $n: Wert von $k ungültig ($e)"; continue; fi
    printf -v "conf_$k" '%s' "$v"
  done < "$datei"
  for s in $pflicht; do
    case "$gesehen" in *" $s "*) ;; *) fehler="$fehler; Pflichtschlüssel $s fehlt";; esac
  done
  if [ -n "$conf_hauptzweig" ] && [ -n "$conf_geschuetzte_zweige" ]; then
    case $'\n'"$conf_geschuetzte_zweige"$'\n' in *$'\n'"$conf_hauptzweig"$'\n'*) ;; *) fehler="$fehler; hauptzweig steht nicht in geschuetzte_zweige";; esac
    for w in $conf_push_erlaubt_zweige; do
      case $'\n'"$conf_geschuetzte_zweige"$'\n' in *$'\n'"$w"$'\n'*) ;; *) fehler="$fehler; push_erlaubt_zweige nennt $w, das nicht in geschuetzte_zweige steht";; esac
      [ "$w" != "$conf_hauptzweig" ] || fehler="$fehler; der Hauptzweig darf nicht in push_erlaubt_zweige stehen"
    done
  fi
  if [ -n "$fehler" ]; then conf_fehler="${fehler#; }"; return 1; fi
  # Zweige, auf die gar nicht gepusht werden darf: geschützt, aber ohne Fast-Forward-Ausnahme.
  for w in $conf_geschuetzte_zweige; do
    case $'\n'"$conf_push_erlaubt_zweige"$'\n' in *$'\n'"$w"$'\n'*) ;; *) conf_push_gesperrt="$conf_push_gesperrt $w";; esac
  done
  conf_push_gesperrt="${conf_push_gesperrt# }"
  return 0
}

# Ein Punkt im Wort wird zum Literal; die übrigen erlaubten Zeichen (- / : = @ _) sind in ERE ohne Sonderbedeutung.
conf_esc() { local s="$1" o="" c i; for ((i=0; i<${#s}; i++)); do c="${s:$i:1}"; case "$c" in .) o="$o\\.";; *) o="$o$c";; esac; done; printf '%s' "$o"; }

# Alternation der Zweige für reguläre Ausdrücke: "main master" -> main|master
conf_alternation() { local o="" w; for w in $1; do o="$o|$(conf_esc "$w")"; done; printf '%s' "${o#|}"; }

# Regex für ein Muster, streng am Befehlsanfang (go-gate): Optionen (-x) dürfen zwischen den Wörtern stehen. $2 = Vorspann des Hooks.
conf_muster_strikt() {
  local w erstes=1 rx="$2"
  for w in $1; do
    if [ "$erstes" = 1 ]; then rx="$rx$(conf_esc "$w")"; erstes=0; else rx="$rx[[:space:]]+(-[^[:space:]]+[[:space:]]+)*$(conf_esc "$w")"; fi
  done
  printf '%s' "$rx([^[:alnum:]_-]|\$)"
}

# Regex für ein Muster innerhalb eines Befehls, Wörter in Reihenfolge, dazwischen beliebiger Text bis zum nächsten Trenner (Geheimnisse, Produktion).
conf_muster_lose() {
  local w erstes=1 rx='(^|[;&|(`[:space:]])'
  for w in $1; do
    if [ "$erstes" = 1 ]; then rx="$rx$(conf_esc "$w")"; erstes=0; else rx="$rx[^;&|]*[[:space:]]$(conf_esc "$w")"; fi
  done
  printf '%s' "$rx([^[:alnum:]_-]|\$)"
}

# Für die Claude-Code-Hooks: Projektwurzel bestimmen und Konfiguration laden; bei jedem Fehler blockiert stopp() des Hooks (Exit 2).
# Wurzel: CLAUDE_PROJECT_DIR (setzt Claude Code), sonst Git im Arbeitsordner, zuletzt die Projektwurzel über dem Hook-Ordner ($1/../..).
conf_lade_projekt() {
  local w="${CLAUDE_PROJECT_DIR:-}"
  [ -n "$w" ] || w="$(git rev-parse --show-toplevel 2>/dev/null)" || w=""
  # Textlich zwei Ordner hoch, nicht "$1/../..": bei einer Ordner-Verknüpfung auf .factory/hooks würde das Betriebssystem die Verknüpfung auflösen (gemessen).
  [ -n "$w" ] || { w="${1%/*}"; w="${w%/*}"; }
  conf_lade "$w/.factory/factory.conf" || stopp "$conf_fehler." "$conf_fix"
}

# Scratch-Ordner: Wert der Umgebungsvariablen conf_scratch_variable, wenn gesetzt und nicht leer, sonst der Standardpfad
# (~/ wird zu $HOME/). Setzt voraus, dass conf_lade die beiden Schlüssel gelesen hat; sonst Rückgabe 1.
conf_scratch_ordner() {
  [ -n "${conf_scratch_variable:-}" ] && [ -n "${conf_scratch_standard:-}" ] || return 1
  local v="${!conf_scratch_variable:-}"
  [ -n "$v" ] || { v="$conf_scratch_standard"; case "$v" in "~/"*) v="$HOME/${v#"~/"}";; esac; }
  printf '%s' "$v"
}
