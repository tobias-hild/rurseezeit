#!/usr/bin/env bash
# Preflight-Zusatzprüfung für Claude Code: Hook-Einträge, Konfiguration, core.hooksPath.
# Wird von scripts/preflight.sh aus .factory/preflight.d/ gestartet (Verknüpfung auf diese Datei), nicht einzeln.
# Ein fehlender oder falscher Hook-Eintrag läuft in Claude Code still durch (fehlendes Skript = Exit 127, nur Exit 2 blockiert).
# Die Hooks können das nicht selbst abfangen, darum prüft der Preflight von außen. Nur lesen.
# Hängt den Abschnitt „Hook-Einträge“ an $PREFLIGHT_OUT an. Exit 1 bei einem Befund (STOPP), sonst 0.

if [ -z "${PREFLIGHT_OUT:-}" ] || [ -z "${PREFLIGHT_REPO:-}" ]; then
  echo "preflight-claude.sh wird von scripts/preflight.sh gestartet (über .factory/preflight.d/), nicht einzeln." >&2
  exit 1
fi
set -u
out="$PREFLIGHT_OUT"; repo="$PREFLIGHT_REPO"
cd "$repo" || exit 1

soll_datei=".factory/hooks/settings-ausschnitt.json"
ist_datei=".claude/settings.local.json"
fehlt=""
behebe=""
fehlt_add() { fehlt="$fehlt- $1"$'\n'; }
behebe_add() { behebe="$behebe- $1"$'\n'; }
tilde='~'
# Pfad ohne Repo-Ordner und ohne Benutzernamen ausgeben.
kurz_pfad() { local p="${1#"$repo"/}"; printf '%s' "${p/#$HOME/$tilde}"; }
zeilen() { printf '%s\n' "$1" | sed '/^$/d' | sort -u; }
# Eine Zeile je Hook: Ereignis | Matcher | Typ | Befehl
eintraege='.hooks // {} | to_entries[] | .key as $e | .value[] | (.matcher // "") as $m | .hooks[] | [$e, $m, (.type // ""), (.command // "")] | join(" | ")'
angleichen="Den Block hooks in $ist_datei an $soll_datei angleichen (Feld _hinweis weglassen), danach Claude Code neu starten"
soll_anzahl=0

if ! command -v jq > /dev/null 2>&1; then
  fehlt_add "jq fehlt: ohne jq lassen sich die Hook-Einträge nicht prüfen, und die Hooks selbst blockieren dann jeden Aufruf"
  behebe_add "brew install jq"
elif [ ! -f "$soll_datei" ]; then
  fehlt_add "Die Soll-Datei $soll_datei fehlt"
  behebe_add "git restore --source=main -- $soll_datei"
elif ! soll="$(jq -r "$eintraege" "$soll_datei" 2> /dev/null)" || [ -z "$soll" ]; then
  fehlt_add "Die Soll-Datei $soll_datei ist nicht lesbar oder enthält keine Hook-Einträge"
  behebe_add "git restore --source=main -- $soll_datei"
else
  soll="$(zeilen "$soll")"
  soll_anzahl="$(printf '%s\n' "$soll" | wc -l | tr -d ' ')"
  if [ ! -f "$ist_datei" ]; then
    fehlt_add "Die Datei $ist_datei fehlt: kein einziger Hook ist aktiv"
    behebe_add "mkdir -p .claude && jq 'del(._hinweis)' $soll_datei > $ist_datei   # dann Claude Code neu starten"
  elif ! ist="$(jq -r "$eintraege" "$ist_datei" 2> /dev/null)"; then
    fehlt_add "Die Datei $ist_datei ist kein gültiges JSON oder hat keinen lesbaren Block hooks"
    behebe_add "$angleichen"
  else
    ist="$(zeilen "$ist")"
    angleichen_noetig=""
    while IFS= read -r z; do
      [ -n "$z" ] || continue
      fehlt_add "Eintrag fehlt in $ist_datei: $z"; angleichen_noetig=1
    done < <(comm -23 <(printf '%s\n' "$soll") <(printf '%s\n' "$ist"))
    while IFS= read -r z; do
      [ -n "$z" ] || continue
      fehlt_add "Eintrag in $ist_datei steht nicht im Soll: $z"; angleichen_noetig=1
    done < <(comm -13 <(printf '%s\n' "$soll") <(printf '%s\n' "$ist"))
    [ -z "$angleichen_noetig" ] || behebe_add "$angleichen"
    # Jeder vorhandene Eintrag muss auf eine vorhandene, ausführbare Datei zeigen.
    while IFS= read -r z; do
      [ -n "$z" ] || continue
      # Der Pfad steht entweder als ganzer Befehl ("$CLAUDE_PROJECT_DIR"/.factory/hooks/x.sh) oder als letztes Wort hinter dem
      # Wächter "sh -c '…' "$CLAUDE_PROJECT_DIR/.factory/hooks/x.sh"" (so im Soll dieses Repos): beide Formen ergeben denselben Pfad.
      p="${z##* | }"; re='\$CLAUDE_PROJECT_DIR"?(/[^" ]*)'
      if [[ $p =~ $re ]]; then p="$repo${BASH_REMATCH[1]}"; else p="${p//\"/}"; p="${p//\$CLAUDE_PROJECT_DIR/$repo}"; fi
      if [ ! -f "$p" ]; then
        fehlt_add "Hook-Datei fehlt: $(kurz_pfad "$p") (Claude Code lässt den Aufruf dann still durch)"
        behebe_add "git restore --source=main -- $(kurz_pfad "$p")   # oder den Pfad im Eintrag korrigieren"
      elif [ ! -x "$p" ]; then
        fehlt_add "Hook-Datei nicht ausführbar: $(kurz_pfad "$p") (Claude Code lässt den Aufruf dann still durch)"
        behebe_add "chmod +x $(kurz_pfad "$p")"
      fi
    done <<< "$ist"
  fi
fi

# Konfiguration .factory/factory.conf: Ergebnis der Prüfung im allgemeinen Teil (PREFLIGHT_KONF_*); die Datei steuert die Sperren.
konf_parser="${PREFLIGHT_KONF_PARSER:-.factory/hooks/factory-conf.sh}"
case "${PREFLIGHT_KONF_STATUS:-}" in
  parser_fehlt)
    fehlt_add "Der gemeinsame Parser $konf_parser fehlt oder ist nicht lesbar: die Konfiguration lässt sich nicht prüfen"
    behebe_add "git restore --source=main -- $konf_parser";;
  parser_defekt)
    fehlt_add "Der Parser $konf_parser lässt sich nicht vollständig laden"
    behebe_add "git restore --source=main -- $konf_parser";;
  ok) konf_ok="$PREFLIGHT_KONF_OK";;
  ungueltig)
    fehlt_add "Konfiguration .factory/factory.conf: ${PREFLIGHT_KONF_FEHLER:-}"
    behebe_add "${PREFLIGHT_KONF_FIX:-}";;
  *)
    fehlt_add "Der Preflight hat das Ergebnis der Konfigurationsprüfung nicht übergeben (PREFLIGHT_KONF_STATUS fehlt)"
    behebe_add "scripts/preflight.sh statt dieses Stücks starten";;
esac

# core.hooksPath: vorhandener Ordner mit ausführbarem pre-push (die genaue Sollstellung prüft der Git-Abschnitt des Preflights).
hp="$(git config --get core.hooksPath 2> /dev/null || true)"
if [ -z "$hp" ]; then
  fehlt_add "core.hooksPath ist nicht gesetzt: der Git-Hook pre-push läuft nicht"
  behebe_add "scripts/setup-git-hooks.sh"
elif [ ! -d "$hp" ]; then
  fehlt_add "core.hooksPath zeigt ins Leere: $(kurz_pfad "$hp") ist kein Ordner"
  behebe_add "scripts/setup-git-hooks.sh"
elif [ ! -f "$hp/pre-push" ]; then
  fehlt_add "Im Ordner von core.hooksPath ($(kurz_pfad "$hp")) fehlt die Datei pre-push"
  behebe_add "scripts/setup-git-hooks.sh --pruefen   # zeigt den Grund; fehlt die Datei im Hauptordner, dort auf einen Branch mit .factory/git-hooks wechseln"
elif [ ! -x "$hp/pre-push" ]; then
  fehlt_add "pre-push in $(kurz_pfad "$hp") ist nicht ausführbar"
  behebe_add "chmod +x $(kurz_pfad "$hp")/pre-push"
fi

{
  echo "## Hook-Einträge"
  echo
  if [ -z "$fehlt" ]; then
    echo "- Hook-Einträge: ok ($soll_anzahl Einträge wie im Soll, jede Datei vorhanden und ausführbar, core.hooksPath zeigt auf einen Ordner mit ausführbarem pre-push; $konf_ok)"
  else
    echo "STOPP: Die Sicherheits-Hooks sind nicht vollständig eingerichtet. Keinen Auftrag starten, bis das behoben ist."
    echo
    echo "Was fehlt:"
    printf '%s' "$fehlt"
    echo
    echo "So behebst du es (im Terminal, nicht im Agenten):"
    printf '%s' "$behebe" | awk '!gesehen[$0]++'
    echo
    echo "Danach prüfen: scripts/preflight.sh"
  fi
  echo "- Nicht prüfbar: Hook-Timeouts. Die Zeitgrenze liegt in Claude Code, nicht in der Einstellung; ein Hook, der hängt, zählt dort wie ein Ausgang ungleich 2 (Annahme, nicht gemessen)."
  echo
} >> "$out"
if [ -n "$fehlt" ]; then
  echo "STOPP: Hook-Einträge nicht in Ordnung, Einzelheiten im Abschnitt „Hook-Einträge“ in $out" >&2
  exit 1
fi
exit 0
