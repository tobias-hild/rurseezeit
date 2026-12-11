#!/usr/bin/env bash
# Prüft, dass die allgemeinen Dateien nichts Projektspezifisches enthalten (Stufe 0 des Workflow-Systems, später mit Wortlisten und Manifest verschärft).
# Nur Lesen. Aufruf aus dem Repo-Ordner: scripts/pruefe-generisch.sh [Optionen]
#   --manifest <Datei>          Positivliste (Standard playbook/manifest.txt): Abschnitte [allgemein] (wird geprüft), [gemischt]
#                               (nicht geprüft, mit Vermerk "Pfad | was in PR 3 zu teilen ist") und [projektspezifisch] (bleibt im Projekt).
#                               Eintrag: ein Pfad oder ein Ordner mit / am Ende (alle Dateien darin). Jede Datei unter playbook/ und
#                               skills/ muss in genau einem Abschnitt stehen, sonst Fehler.
#   --allgemeine-liste <Datei>  Wortliste für Werkzeug- und Stackbegriffe (Standard playbook/generisch-woerter.txt). Zeilen:
#                               "kategorie: regex" (ohne Groß-/Kleinschreibung) und "erlaubt kategorie: pfad-glob" (Ausnahme, z. B. Adapter).
#   --projektliste <Datei>      Projektliste (Standard .factory/generisch-woerter.txt), Zeilen "kategorie: regex". Wiederholbar.
#                               Im Factory-Repo wird sie von außen übergeben; sie darf nicht unter playbook/ oder skills/ liegen.
# Factory-Modus: Gibt es kein Manifest (Standardpfad fehlt, --manifest nicht gesetzt), werden alle Dateien des Repos geprüft (git ls-files),
#   außer der allgemeinen Wortliste selbst (sie enthält die Wörter). Es gibt dann keine Standard-Projektliste: ohne --projektliste läuft nur
#   die allgemeine Liste, und die Ausgabe sagt das. Mit Manifest ändert sich nichts.
# Regel für Adapter: unter adapter/<name>/ ist das Wort <name> (ohne Groß-/Kleinschreibung) in jeder Kategorie erlaubt; Ausnahmen je Kategorie
#   stehen weiter als "erlaubt kategorie: glob" in der allgemeinen Liste.
# Geprüft wird jede Zeile der Dateien im Abschnitt [allgemein], Kommentare zählen gleich.
# Exit: 0 keine Fundstelle · 1 Fundstelle(n) · 2 Konfigurationsfehler (Liste oder Manifest fehlt oder ist leer/ungültig, unbekannte Option).
set -u
repo="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "Kein Git-Repo" >&2; exit 2; }
cd "$repo" || exit 2

manifest="playbook/manifest.txt"; manifest_gesetzt=0; allg_liste="playbook/generisch-woerter.txt"; proj_listen=(); proj_gesetzt=0
while [ $# -gt 0 ]; do case "$1" in
  --manifest) [ $# -ge 2 ] || { echo "FEHLER: --manifest braucht eine Datei" >&2; exit 2; }; manifest="$2"; manifest_gesetzt=1; shift 2;;
  --allgemeine-liste) [ $# -ge 2 ] || { echo "FEHLER: --allgemeine-liste braucht eine Datei" >&2; exit 2; }; allg_liste="$2"; shift 2;;
  --projektliste) [ $# -ge 2 ] || { echo "FEHLER: --projektliste braucht eine Datei" >&2; exit 2; }; proj_listen+=("$2"); proj_gesetzt=1; shift 2;;
  *) echo "FEHLER: unbekannte Option $1" >&2; exit 2;;
esac; done
fabrik=0; [ "$manifest_gesetzt" = 0 ] && [ ! -f "$manifest" ] && fabrik=1
if [ "$fabrik" = 1 ]; then echo "Modus: Factory (kein Manifest, alle Dateien des Repos)"; else echo "Modus: Manifest ($manifest)"; fi
[ "$proj_gesetzt" = 1 ] || [ "$fabrik" = 1 ] || proj_listen=(".factory/generisch-woerter.txt")

kat=(); rx=(); quelle=(); erl_kat=(); erl_glob=()
fehler_konfig=0
konfig_fehler() { echo "FEHLER: $*" >&2; fehler_konfig=1; }
trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; printf '%s' "${v%"${v##*[![:space:]]}"}"; }

# lade_liste <Datei> <allgemein|projekt>
lade_liste() {
  local datei="$1" art="$2" z k r n=0 gefunden=0
  if [ ! -f "$datei" ]; then konfig_fehler "Wortliste fehlt: $datei"; return; fi
  while IFS= read -r z || [ -n "$z" ]; do
    z="$(trim "${z%$'\r'}")"; [ -n "$z" ] || continue; case "$z" in '#'*) continue;; esac
    if [[ $z =~ ^erlaubt[[:space:]]+([a-z][a-z-]*):[[:space:]]*(.+)$ ]]; then
      [ "$art" = allgemein ] || { konfig_fehler "$datei: Ausnahmen (erlaubt …) gibt es nur in der allgemeinen Liste: $z"; continue; }
      erl_kat+=("${BASH_REMATCH[1]}"); erl_glob+=("$(trim "${BASH_REMATCH[2]}")"); continue
    fi
    if [[ $z =~ ^([a-z][a-z-]*):[[:space:]]*(.+)$ ]]; then
      k="${BASH_REMATCH[1]}"; r="$(trim "${BASH_REMATCH[2]}")"
      # Der Ausdruck muss ein gültiges ERE sein und darf nicht leer treffen
      echo "" | grep -E -e "$r" > /dev/null 2>&1; n=$?
      if [ "$n" = 2 ]; then konfig_fehler "$datei: ungültiger regulärer Ausdruck: $z"; continue; fi
      if [ "$n" = 0 ]; then konfig_fehler "$datei: Ausdruck trifft auch die leere Zeile (würde alles melden): $z"; continue; fi
      kat+=("$k"); rx+=("$r"); quelle+=("$datei"); gefunden=$((gefunden + 1))
    else
      konfig_fehler "$datei: ungültige Zeile (erwartet \"kategorie: regex\"): $z"
    fi
  done < "$datei"
  [ "$gefunden" -gt 0 ] || konfig_fehler "Wortliste ist leer: $datei"
}

lade_liste "$allg_liste" allgemein
for pl in ${proj_listen[@]+"${proj_listen[@]}"}; do
  # Projektlisten dürfen nicht in den allgemeinen Ordnern liegen (sie würden in die Factory wandern)
  abs="$(cd "$(dirname "$pl")" 2>/dev/null && pwd -P)/$(basename "$pl")"
  case "$abs" in "$(pwd -P)"/playbook/*|"$(pwd -P)"/skills/*) konfig_fehler "Projektliste liegt im allgemeinen Bereich: $pl (gehört ins Projekt, z. B. .factory/)"; continue;; esac
  lade_liste "$pl" projekt
done

# ---------------------------------------------------------------- Manifest
sektion=""; m_allg=(); m_gemischt=(); m_projekt=()
if [ "$fabrik" = 1 ]; then :
elif [ ! -f "$manifest" ]; then konfig_fehler "Manifest fehlt: $manifest"
else
  while IFS= read -r z || [ -n "$z" ]; do
    z="$(trim "${z%$'\r'}")"; [ -n "$z" ] || continue; case "$z" in '#'*) continue;; esac
    case "$z" in
      '[allgemein]') sektion=a; continue;; '[gemischt]') sektion=g; continue;; '[projektspezifisch]') sektion=p; continue;;
      '['*) konfig_fehler "$manifest: unbekannter Abschnitt $z"; sektion=""; continue;;
    esac
    [ -n "$sektion" ] || { konfig_fehler "$manifest: Eintrag vor dem ersten Abschnitt: $z"; continue; }
    pfad="$(trim "${z%%|*}")"; vermerk=""; case "$z" in *'|'*) vermerk="$(trim "${z#*|}")";; esac
    case "$sektion" in
      a) m_allg+=("$pfad");;
      g) [ -n "$vermerk" ] || konfig_fehler "$manifest: Eintrag in [gemischt] ohne Vermerk (\"Pfad | was zu teilen ist\"): $pfad"; m_gemischt+=("$pfad");;
      p) m_projekt+=("$pfad");;
    esac
  done < "$manifest"
  [ "${#m_allg[@]}" -gt 0 ] || konfig_fehler "$manifest: Abschnitt [allgemein] fehlt oder ist leer"
fi
[ "$fehler_konfig" = 0 ] || { echo "Abbruch: Konfiguration unvollständig." >&2; exit 2; }

dateien_cache="$(git ls-files --cached --others --exclude-standard 2>/dev/null | sort -u)"
alle_dateien() { printf '%s\n' "$dateien_cache"; }
deckt() { # deckt <Eintrag> <Datei>
  case "$1" in */) case "$2" in "$1"*) return 0;; esac;; *) [ "$1" = "$2" ] && return 0;; esac; return 1
}
in_abschnitt() { # in_abschnitt <Datei> <Eintrag...>; Rückgabe 0 wenn gedeckt
  local f="$1" e; shift; for e in "$@"; do deckt "$e" "$f" && return 0; done; return 1
}
# Jeder Eintrag muss etwas treffen
for e in ${m_allg[@]+"${m_allg[@]}"} ${m_gemischt[@]+"${m_gemischt[@]}"} ${m_projekt[@]+"${m_projekt[@]}"}; do
  if ! alle_dateien | while IFS= read -r f; do deckt "$e" "$f" && echo y && break; done | grep -q y; then konfig_fehler "$manifest: Eintrag trifft keine Datei: $e"; fi
done
# Derselbe Eintrag in zwei Abschnitten ist ein Widerspruch; sonst gewinnt der genaueste (längste) passende Eintrag,
# damit ein Unterordner einem Oberordner widersprechen darf (z. B. src/test/factory/ unter src/).
for e in ${m_allg[@]+"${m_allg[@]}"}; do
  for x in ${m_gemischt[@]+"${m_gemischt[@]}"} ${m_projekt[@]+"${m_projekt[@]}"}; do [ "$e" = "$x" ] && konfig_fehler "$manifest: $e steht in mehr als einem Abschnitt"; done
done
for e in ${m_gemischt[@]+"${m_gemischt[@]}"}; do
  for x in ${m_projekt[@]+"${m_projekt[@]}"}; do [ "$e" = "$x" ] && konfig_fehler "$manifest: $e steht in mehr als einem Abschnitt"; done
done
treffer=0; geprueft=0
liste_allg=""
while IFS= read -r f; do
  [ -f "$f" ] || continue
  if [ "$fabrik" = 1 ]; then [ "$f" = "$allg_liste" ] || liste_allg="$liste_allg$f"$'\n'; continue; fi
  best=0; bs=""
  for e in "${m_allg[@]}"; do deckt "$e" "$f" && [ "${#e}" -gt "$best" ] && { best="${#e}"; bs=a; }; done
  for e in ${m_gemischt[@]+"${m_gemischt[@]}"}; do deckt "$e" "$f" && [ "${#e}" -gt "$best" ] && { best="${#e}"; bs=g; }; done
  for e in ${m_projekt[@]+"${m_projekt[@]}"}; do deckt "$e" "$f" && [ "${#e}" -gt "$best" ] && { best="${#e}"; bs=p; }; done
  if [ -z "$bs" ]; then
    case "$f" in playbook/*|skills/*) konfig_fehler "$f steht in keinem Abschnitt des Manifests ($manifest)";; esac
    continue
  fi
  [ "$bs" = a ] && liste_allg="$liste_allg$f"$'\n'
done < <(alle_dateien)
[ "$fehler_konfig" = 0 ] || { echo "Abbruch: Manifest unvollständig oder widersprüchlich." >&2; exit 2; }

# ---------------------------------------------------------------- Prüfung der Positivliste
gesehen=""
[ "$fabrik" = 1 ] && [ "${#proj_listen[@]}" = 0 ] && echo "ohne Projektliste: nur allgemeine Liste geprüft"
# Schneller Vorlauf: ein grep je Datei mit allen Ausdrücken; nur bei einem Treffer folgt die Zuordnung je Ausdruck
muster_datei="$(mktemp)"; trap 'rm -f "$muster_datei" "$muster_datei.kopie"' EXIT
printf '%s\n' "${rx[@]}" > "$muster_datei"
while IFS= read -r f; do
  [ -n "$f" ] || continue
  geprueft=$((geprueft + 1))
  # Regel: unter adapter/<name>/ ist das Wort <name> erlaubt, gleich in welcher Kategorie. Geprüft wird dann eine Kopie ohne dieses Wort
  # (Zeilennummern bleiben). Ohne Namensteil (adapter/x.sh) oder mit Namen außerhalb [A-Za-z0-9_-] gilt die Regel nicht.
  src="$f"
  if [[ $f =~ ^adapter/([A-Za-z0-9_-]+)/. ]]; then
    NAME="${BASH_REMATCH[1]}" perl -pe 's/\Q$ENV{NAME}\E//gi' -- "$f" > "$muster_datei.kopie" 2>/dev/null && src="$muster_datei.kopie"
  fi
  grep -qIiE -f "$muster_datei" -- "$src" 2>/dev/null || continue
  i=0
  while [ "$i" -lt "${#rx[@]}" ]; do
    erlaubt=0; j=0
    while [ "$j" -lt "${#erl_kat[@]}" ]; do
      if [ "${erl_kat[$j]}" = "${kat[$i]}" ]; then case "$f" in ${erl_glob[$j]}) erlaubt=1;; esac; fi
      j=$((j + 1))
    done
    if [ "$erlaubt" = 0 ]; then
      while IFS= read -r t; do
        [ -n "$t" ] || continue
        # eine Zeile zählt einmal, auch wenn mehrere Wörter oder Listen sie treffen
        schluessel="$f:${t%%:*}"
        case "$gesehen" in *$'\n'"$schluessel"$'\n'*) continue;; esac
        gesehen="$gesehen"$'\n'"$schluessel"$'\n'
        echo "FUND [${kat[$i]}] $f:${t%%:*}: ${rx[$i]} (${quelle[$i]})"
        treffer=$((treffer + 1))
      done < <(grep -nIiE -e "${rx[$i]}" -- "$src" 2>/dev/null)
    fi
    i=$((i + 1))
  done
done <<< "$liste_allg"

if [ "$treffer" -gt 0 ]; then
  echo "FEHLER: $treffer Fundstelle(n) in $geprueft geprüften Dateien. Projektspezifisches gehört ins Projekt (.factory/projekt.md, AGENTS.md)." >&2
  exit 1
fi
if [ "$fabrik" = 1 ]; then
  echo "OK: keine Fundstelle in $geprueft Dateien des Repos (Factory-Modus, kein Manifest; ${#rx[@]} Suchbegriffe aus $((${#proj_listen[@]} + 1)) Listen)."
  exit 0
fi
echo "OK: keine Fundstelle in $geprueft Dateien des Abschnitts [allgemein] (${#rx[@]} Suchbegriffe aus $((${#proj_listen[@]} + 1)) Listen)."
