#!/usr/bin/env bash
# Legt Verknüpfungen von skills/<name> nach .claude/skills/<name> und .agents/skills/<name> an
# (beide Ordner stehen in .gitignore). Verändert nur Verknüpfungen, keine Dateien.
# Opencode liest laut https://opencode.ai/docs/skills/ (20.11.2026) beide Ordner; Pi liest .agents/skills
# (https://github.com/earendil-works/pi, docs/skills.md). Ein weiterer Ordner ist nicht nötig.
#
# Aufruf: playbook/adapter/link-skills.sh [--dry-run]
# Ist unter dem Zielnamen schon etwas, das keine Verknüpfung auf unsere Skill ist, wird nichts überschrieben (Warnung, Exit 1).
set -u
dry=0; [ "${1:-}" = "--dry-run" ] && dry=1
repo="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "Kein Git-Repo" >&2; exit 2; }
cd "$repo" || exit 2
ziele=(.claude/skills .agents/skills)
rc=0; neu=0; ok=0
for src in skills/*/; do
  name="$(basename "$src")"
  [ -f "$src/SKILL.md" ] || { echo "ÜBERSPRUNGEN $name (keine SKILL.md)"; continue; }
  for z in "${ziele[@]}"; do
    link="$z/$name"
    soll="../../skills/$name"
    if [ -L "$link" ]; then
      if [ "$(readlink "$link")" = "$soll" ]; then echo "ok        $link"; ok=$((ok+1)); continue; fi
      echo "WARNUNG   $link zeigt auf $(readlink "$link"), nicht auf $soll (nicht geändert)"; rc=1; continue
    fi
    if [ -e "$link" ]; then echo "WARNUNG   $link existiert und ist keine Verknüpfung (nicht geändert)"; rc=1; continue; fi
    if [ "$dry" = 1 ]; then echo "würde anlegen: $link -> $soll"; else mkdir -p "$z" && ln -s "$soll" "$link" && echo "angelegt  $link -> $soll"; fi
    neu=$((neu+1))
  done
done
echo "Zusammenfassung: $ok vorhanden, $neu $([ $dry = 1 ] && echo 'anzulegen' || echo 'angelegt'), Exit $rc"
exit $rc
