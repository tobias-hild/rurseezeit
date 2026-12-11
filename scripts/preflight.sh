#!/usr/bin/env bash
# Preflight für Aufträge aus dem Chat: allgemeiner Teil.
#
# Zweck: Misst den Git-Stand, prüft die Konfiguration .factory/factory.conf und führt alle ausführbaren Skripte in
# .factory/preflight.d/ aus (Namensreihenfolge, LC_ALL=C). Die Messwerte stehen in <Scratch-Ordner>/preflight.md.
# Der Mensch startet das Skript im Terminal (dort funktioniert SSH für git fetch) und lädt die Datei in den Chat hoch.
# Der Chat vergleicht die Werte mit seinen Erwartungen; hier stehen keine Sollwerte.
#
# Zusatzprüfungen (Adapter): jede ausführbare Datei in .factory/preflight.d/ (meist eine Verknüpfung auf ein Stück unter
# playbook/adapter/ oder adapter/<name>/) wird als eigener Prozess im Repo-Ordner gestartet und hängt ihren Abschnitt an die
# Berichtsdatei an. Umgebung: PREFLIGHT_OUT (Berichtsdatei), PREFLIGHT_REPO (Repo-Ordner), PREFLIGHT_KONF_STATUS
# (ok | ungueltig | parser_fehlt | parser_defekt), PREFLIGHT_KONF_OK (Text bei ok), PREFLIGHT_KONF_FEHLER, PREFLIGHT_KONF_FIX,
# PREFLIGHT_KONF_PARSER. Ein Exit ungleich 0 ist ein STOPP: seine Meldung (stderr) wird wiederholt, das Skript endet mit Exit 1,
# die übrigen Zusatzprüfungen laufen trotzdem. Fehlt der Ordner oder ist er ohne ausführbare Datei, steht das im Bericht und auf stderr.
#
# NUR LESEN am Projekt: git fetch (aktualisiert nur origin/*), git status/log. Geschrieben wird nur in $out und in Temp-Dateien.
# Keine Secrets, keine .env*-Dateien.
#
# Aufruf aus dem Repo-Ordner: scripts/preflight.sh

# Kein "set -e": scheitert ein Abschnitt, läuft das Skript weiter.
set -u
export LC_COLLATE=C

repo="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "Kein Git-Repo: bitte im Repo-Ordner starten." >&2
  exit 1
}
cd "$repo" || exit 1

# Konfiguration .factory/factory.conf: wird hier gelesen, weil sie den Scratch-Ordner nennt. Der Preflight verlangt ALLE Schlüssel
# (Hooks und nach-merge.sh). Das Ergebnis geht an die Zusatzprüfungen (PREFLIGHT_KONF_*); ungültig ist hier schon ein STOPP.
konf_parser=".factory/hooks/factory-conf.sh"
konf_status=parser_fehlt
if [ -r "$konf_parser" ]; then
  . "$konf_parser"
  if [ "${conf_parser_geladen:-}" != 1 ]; then konf_status=parser_defekt
  elif conf_lade ".factory/factory.conf" $conf_schluessel; then konf_status=ok
  else konf_status=ungueltig
  fi
fi
# Auch bei kaputter Konfiguration tragen gültige Zeilen ihre Werte; sonst ein Ordner im Home, damit der STOPP-Bericht nicht verloren geht.
out_dir=""
[ "$konf_status" = parser_fehlt ] || [ "$konf_status" = parser_defekt ] || out_dir="$(conf_scratch_ordner)" || out_dir=""
[ -n "$out_dir" ] || out_dir="$HOME/.cache/factory-scratch/$(basename "$repo")"
out="$out_dir/preflight.md"
mkdir -p "$out_dir" || { echo "Ordner $out_dir nicht anlegbar." >&2; exit 1; }

# Fehlerausgabe der aufgerufenen Befehle wird aufgefangen.
tmp="$(mktemp)"
trap 'rm -f "$tmp" "$tmp.err"' EXIT

{
  echo "# Preflight"
  echo
  echo "Stand: $(TZ=Europe/Berlin date '+%d.%m.%Y %H:%M:%S') (Europe/Berlin)"
  echo "Repo: $(basename "$repo")"
  echo
} > "$out"

# ---------------------------------------------------------------- Git
{
  echo "## Git"
  echo
  if git fetch --quiet origin 2> "$tmp.err"; then
    echo "- git fetch origin: ok"
  else
    echo "- git fetch origin: nicht verfügbar: $(tr '\n' ' ' < "$tmp.err")"
    echo "  (origin/main unten ist dann der Stand des letzten erfolgreichen Fetch)"
  fi
  echo "- HEAD: $(git rev-parse --short HEAD 2>/dev/null || echo 'nicht verfügbar')"
  if git rev-parse --verify --quiet origin/main > /dev/null; then
    echo "- origin/main: $(git rev-parse --short origin/main)"
    counts="$(git rev-list --left-right --count HEAD...origin/main 2>/dev/null)"
    if [ -n "$counts" ]; then
      echo "- voraus: $(echo "$counts" | awk '{print $1}'), hinterher: $(echo "$counts" | awk '{print $2}')"
    fi
  else
    echo "- origin/main: nicht verfügbar"
  fi
  echo "- letzter Commit: $(git log -1 --oneline 2>/dev/null || echo 'nicht verfügbar')"
  # core.hooksPath muss absolut auf den Hauptordner zeigen (scripts/setup-git-hooks.sh); der Hauptordner wird über
  # --git-common-dir bestimmt, nicht --show-toplevel, damit die Prüfung auch aus einem Worktree stimmt.
  hookspath="$(git config --get core.hooksPath 2>/dev/null || true)"
  git_common_dir="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
  if [ -n "$git_common_dir" ]; then
    hauptordner="$(cd "$(dirname "$git_common_dir")" && pwd)"
    hook_soll="$hauptordner/.factory/git-hooks"
  else
    hook_soll=""
  fi
  if [ -z "$hookspath" ] || [ -z "$hook_soll" ] || [ "$hookspath" != "$hook_soll" ]; then
    echo "- Git-Hook pre-push: NICHT aktiv (core.hooksPath=${hookspath:-nicht gesetzt}): scripts/setup-git-hooks.sh ausführen"
  elif [ ! -f "$hook_soll/pre-push" ]; then
    echo "- Git-Hook pre-push: NICHT aktiv (Hook-Datei fehlt unter .factory/git-hooks)"
  elif [ ! -x "$hook_soll/pre-push" ]; then
    echo "- Git-Hook pre-push: NICHT aktiv (Hook-Datei unter .factory/git-hooks nicht ausführbar)"
  else
    echo "- Git-Hook pre-push: aktiv"
  fi
  echo
  echo "git status -sb:"
  echo
  echo '```'
  git status -sb 2>&1
  echo '```'
  echo
  echo "Geänderte Dateien (git status --porcelain):"
  echo
  changed="$(git status --porcelain 2>/dev/null)"
  if [ -n "$changed" ]; then
    echo '```'
    echo "$changed"
    echo '```'
  else
    echo "keine"
  fi
  echo
} >> "$out"

stopp=0
if [ "$konf_status" != ok ]; then
  stopp=1
  echo "STOPP: Konfiguration .factory/factory.conf nicht in Ordnung: ${conf_fehler:-Parser $konf_parser fehlt oder lässt sich nicht laden} (${conf_fix:-git restore --source=main -- $konf_parser})" >&2
fi

# ---------------------------------------------------------------- Zusatzprüfungen
export PREFLIGHT_OUT="$out" PREFLIGHT_REPO="$repo" PREFLIGHT_KONF_STATUS="$konf_status" PREFLIGHT_KONF_PARSER="$konf_parser"
export PREFLIGHT_KONF_OK="Konfiguration .factory/factory.conf gültig (Projekt ${conf_projekt_name:-?})"
export PREFLIGHT_KONF_FEHLER="${conf_fehler:-}" PREFLIGHT_KONF_FIX="${conf_fix:-}"
laufen=0
zeile() { echo "$1" >&2; { echo "## Zusatzprüfungen"; echo; echo "- $1"; echo; } >> "$out"; }
if [ ! -d .factory/preflight.d ]; then
  zeile "keine Zusatzprüfungen (Ordner .factory/preflight.d fehlt)"
else
  for z in .factory/preflight.d/*; do
    [ -f "$z" ] || continue
    if [ ! -x "$z" ]; then
      zeile "übersprungen, nicht ausführbar: $z"
      continue
    fi
    laufen=$((laufen + 1))
    "$z" 2> "$tmp.err"; rc=$?
    cat "$tmp.err" >&2
    if [ "$rc" -ne 0 ]; then
      stopp=1
      echo "STOPP: Zusatzprüfung $z endete mit Exit $rc: $(tr '\n' ' ' < "$tmp.err")" >&2
    fi
  done
  [ "$laufen" -gt 0 ] || zeile "keine Zusatzprüfungen (.factory/preflight.d enthält keine ausführbare Datei)"
fi

echo "$out"
exit "$stopp"
