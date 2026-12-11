#!/usr/bin/env bash
# Trockentest der Hook-Einträge in settings-ausschnitt.json: die Befehlszeile jedes Eintrags wird so ausgeführt, wie sie in der JSON
# steht (mit sh -c, wie Claude Code sie startet), gegen Hook-Skripte in einem Wegwerf-Projekt. Geprüft wird, was der Eintrag selbst tut:
# fehlendes oder nicht ausführbares Skript -> Exit 2 mit STOPP-Meldung (sonst Exit 127, und Claude Code ließe den Befehl durch),
# vorhandenes Skript -> sein Exit-Code und sein stdin unverändert. Dazu ein Lauf gegen die echten Hooks des Repos.
# Aufruf aus dem Projektordner: .factory/hooks/pruefe-eintraege.sh [settings-datei] (Standard: settings-ausschnitt.json neben diesem Skript)
dir="$(cd "$(dirname "$0")" && pwd)"
json="${1:-$dir/settings-ausschnitt.json}"
K="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "FEHLER: Arbeitsordner ist kein Git-Repo; aus dem Projektordner aufrufen." >&2; exit 1; }
fehler=0; n=0
ok() { # label erfüllt(0|1)
  n=$((n+1)); if [ "$2" = 1 ]; then echo "ok    $1"; else echo "FEHLT $1"; fehler=$((fehler+1)); fi
}
namen="schutz-geheimnisse.sh schutz-push.sh schutz-produktionsabfrage.sh go-gate.sh"
# Befehlszeile je Hook-Skript aus der JSON holen (genau ein Eintrag je Skript)
befehl() { jq -r --arg n "$1" '[.hooks.PreToolUse[].hooks[].command | select(contains("/.factory/hooks/" + $n))] | if length == 1 then .[0] else empty end' "$json"; }
anzahl="$(jq '[.hooks.PreToolUse[].hooks[]] | length' "$json" 2>/dev/null)"
ok "JSON lesbar, genau vier Einträge ($anzahl)" "$([ "$anzahl" = 4 ] && echo 1 || echo 0)"
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
P="$W/Projekt mit Leerzeichen"; mkdir -p "$P/.factory/hooks"   # Leerzeichen im Pfad
EIN=$'{"tool_name":"Bash","tool_input":{"command":"echo \\"a b\\" $HOME `x` \'q\' GEHEIM-MARKER-4711"}}\nzweite Zeile'  # Sonderzeichen, Zeilenumbruch, kein Zeilenende am Schluss
lauf() { # Befehlszeile Projektordner [stdin] -> setzt rc, aus, fehl
  aus="$W/aus"; fehl="$W/fehl"; rm -f "$aus" "$fehl"
  printf '%s' "${3-$EIN}" | CLAUDE_PROJECT_DIR="$2" sh -c "$1" >"$aus" 2>"$fehl"; rc=$?
}
for h in $namen; do
  c="$(befehl $h)"
  ok "$h: Eintrag gefunden" "$([ -n "$c" ] && echo 1 || echo 0)"
  [ -n "$c" ] || continue
  f="$P/.factory/hooks/$h"
  # erlaubendes Skript: Exit 0, stdin kommt unverändert an (Byte für Byte)
  printf '#!/bin/sh\ncat > "%s"\nexit 0\n' "$W/empfangen" > "$f"; chmod +x "$f"; rm -f "$W/empfangen"
  lauf "$c" "$P"
  ok "$h: vorhanden, erlaubend -> Exit 0 (rc=$rc)" "$([ "$rc" = 0 ] && echo 1 || echo 0)"
  ok "$h: stdin kommt unverändert beim Skript an" "$(printf '%s' "$EIN" | cmp -s - "$W/empfangen" && echo 1 || echo 0)"
  # blockierendes Skript: Exit 2 und seine Meldung kommt durch
  printf '#!/bin/sh\ncat >/dev/null\necho "BLOCKIERT-VOM-SKRIPT" >&2\nexit 2\n' > "$f"; chmod +x "$f"
  lauf "$c" "$P"
  ok "$h: vorhanden, blockierend -> Exit 2 (rc=$rc), Meldung des Skripts durchgereicht" "$([ "$rc" = 2 ] && grep -q BLOCKIERT-VOM-SKRIPT "$fehl" && echo 1 || echo 0)"
  # Skript fehlt / nicht ausführbar / ist ein Ordner / Projektordner leer: Exit 2 mit Standardmeldung, ohne die Eingabe
  meldung() { # label
    local g=1 s
    for s in "STOPP: Sicherheits-Hook $h kann nicht prüfen." "Was fehlt: " "$h" "So behebst du es (im Terminal, nicht im Agenten)" "git restore .factory/hooks/$h" "chmod +x .factory/hooks/$h" "Danach prüfen: .factory/hooks/pruefe-hooks.sh" "Für den Agenten: Das nicht umgehen." "Gib diese Meldung vollständig an den Eigentümer des Projekts weiter"; do
      grep -qF -- "$s" "$fehl" || g=0
    done
    grep -q GEHEIM-MARKER "$fehl" "$aus" && g=0
    [ -s "$aus" ] && g=0   # stdout bleibt leer
    ok "$h: $1 -> Exit 2 (rc=$rc), vollständige Meldung, Eingabe nicht ausgegeben" "$([ "$rc" = 2 ] && [ "$g" = 1 ] && echo 1 || echo 0)"
  }
  rm "$f"; lauf "$c" "$P"; meldung "Skript fehlt"
  printf '#!/bin/sh\nexit 0\n' > "$f"; chmod -x "$f"; lauf "$c" "$P"; meldung "Skript nicht ausführbar"
  rm "$f"; mkdir "$f"; lauf "$c" "$P"; meldung "Pfad ist ein Ordner"; rmdir "$f"
  lauf "$c" ""; meldung "CLAUDE_PROJECT_DIR leer"
done
# die echten Hooks dieses Repos, über die Einträge: harmloser Befehl -> 0, .env lesen -> 2 (nur Befehlstext, nichts wird ausgeführt)
for h in $namen; do
  lauf "$(befehl $h)" "$K" '{"tool_name":"Bash","cwd":"'"$K"'","tool_input":{"command":"ls"}}'
  ok "$h: echter Hook über den Eintrag, harmloser Befehl -> Exit 0 (rc=$rc)" "$([ "$rc" = 0 ] && echo 1 || echo 0)"
done
lauf "$(befehl schutz-geheimnisse.sh)" "$K" '{"tool_name":"Bash","tool_input":{"command":"cat .env"}}'
ok "schutz-geheimnisse.sh: echter Hook über den Eintrag, cat .env -> Exit 2 (rc=$rc)" "$([ "$rc" = 2 ] && grep -q BLOCKIERT "$fehl" && echo 1 || echo 0)"
echo "Zusammenfassung: $n Fälle, $fehler Abweichung(en)"
[ "$fehler" = 0 ]
