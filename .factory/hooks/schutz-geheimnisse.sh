#!/usr/bin/env bash
# (a) Blockiert das Lesen von .env* und die Muster aus sperre_geheimnisse (.factory/factory.conf).
# Gilt für Bash (Befehlstext) und die Lese-Werkzeuge (Dateipfad).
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
env_muster='(^|[/[:space:]"'"'"'=<])\.env([.[:alnum:]_-]*)?([[:space:]"'"'"';|&)]|$)'
case "$werkzeug" in
  Bash)
    if printf '%s' "$befehl" | grep -Eq "$env_muster"; then blockiere "geheimnisse" "Befehl nennt eine .env-Datei"; fi
    while IFS= read -r muster; do
      [ -n "$muster" ] || continue
      if printf '%s' "$befehl" | grep -Eq "$(conf_muster_lose "$muster")"; then blockiere "geheimnisse" "$muster"; fi
    done <<< "$conf_sperre_geheimnisse"
    ;;
  Read|Grep|Glob|Edit|Write|NotebookEdit)
    if printf '%s' "$pfad" | grep -Eq '(^|/)\.env([.[:alnum:]_-]*)?$'; then blockiere "geheimnisse" ".env-Datei"; fi
    ;;
esac
exit 0
