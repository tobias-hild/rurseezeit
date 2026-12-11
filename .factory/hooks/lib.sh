# Gemeinsame Hilfen der Hook-Entwürfe. Wird eingelesen, nicht ausgeführt; `stopp` kommt aus dem Hook.
# Eingabe von Claude Code (PreToolUse): JSON auf stdin. Blockieren = Exit 2 und Begründung auf stderr.
# Die Hooks führen NIE einen Befehl aus; sie lesen nur den Text.
eingabe_fix='claude --version; jq --version   # dann Claude Code neu starten; tritt es weiter auf, den Fehler mit dieser Meldung dem Eigentümer des Projekts melden'
eingabe="$(cat)"
[ -n "$eingabe" ] || stopp "Die Eingabe von Claude Code (stdin) war leer." "$eingabe_fix"
printf '%s' "$eingabe" | jq -e 'type == "object" and (.tool_name | type == "string" and length > 0)' >/dev/null 2>&1 \
  || stopp "Die Eingabe von Claude Code ist kein gültiges JSON-Objekt mit tool_name." "$eingabe_fix"
werkzeug="$(printf '%s' "$eingabe" | jq -r '.tool_name')" || stopp "jq konnte tool_name nicht lesen." "$eingabe_fix"
befehl="$(printf '%s' "$eingabe" | jq -r '.tool_input.command // ""')" || stopp "jq konnte tool_input.command nicht lesen." "$eingabe_fix"
pfad="$(printf '%s' "$eingabe" | jq -r '.tool_input.file_path // .tool_input.path // ""')" || stopp "jq konnte den Dateipfad der Eingabe nicht lesen." "$eingabe_fix"
blockiere() { echo "BLOCKIERT ($1): $2" >&2; exit 2; }
lib_geladen=1
