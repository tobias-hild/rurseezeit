#!/usr/bin/env bash
# Setup für den Git-Hook. Einmal nach dem Klonen im Terminal
# ausführen: scripts/setup-git-hooks.sh
#
# Der Agent führt dieses Skript NICHT aus (außer mit --pruefen); der Mensch führt es
# selbst im Terminal aus. Zweck: ein Befehl auf einem frischen Rechner.
#
# core.hooksPath wird ABSOLUT auf den Hauptordner des Repos gesetzt (nicht relativ):
# ein relativer Pfad wird von Git in einem zweiten Arbeitsordner (git worktree)
# relativ zu DIESEM Arbeitsordner aufgelöst, nicht zum Hauptordner - steht dort kein
# .factory/git-hooks (z. B. ein älterer Branch), läuft der Hook dort
# nicht, ohne dass das auffällt. Der Hauptordner wird aus dem
# gemeinsamen Git-Verzeichnis bestimmt (git rev-parse --git-common-dir), nicht aus
# --show-toplevel, damit das Skript auch aus einem Worktree den Hauptordner trifft.
#
# Mit --pruefen: ändert nichts, meldet nur ob der Hook aktiv ist (Exit 0/1).
set -u

git_common_dir="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || {
  echo "Kein Git-Repo: bitte im Repo-Ordner starten." >&2
  exit 1
}
hauptordner="$(cd "$(dirname "$git_common_dir")" && pwd)"
cd "$hauptordner" || exit 1

ziel_relativ=".factory/git-hooks"
ziel_absolut="$hauptordner/$ziel_relativ"
# Nur der Teil ab .factory/ in Ausgaben - der volle Pfad verrät den Benutzernamen.
kurz() { printf '%s' "$1" | sed -E 's#.*(\.factory/.*)#\1#'; }

if [ "${1:-}" = "--pruefen" ]; then
  aktuell="$(git config --get core.hooksPath 2>/dev/null || true)"
  if [ "$aktuell" != "$ziel_absolut" ]; then
    echo "Git-Hook pre-push: NICHT aktiv (core.hooksPath=${aktuell:-nicht gesetzt}, erwartet absoluter Pfad auf $ziel_relativ)"
    exit 1
  fi
  if [ ! -f "$ziel_absolut/pre-push" ]; then
    echo "Git-Hook pre-push: NICHT aktiv (Hook-Datei fehlt unter $ziel_relativ)"
    exit 1
  fi
  if [ ! -x "$ziel_absolut/pre-push" ]; then
    echo "Git-Hook pre-push: NICHT aktiv (Hook-Datei unter $ziel_relativ nicht ausführbar)"
    exit 1
  fi
  echo "Git-Hook pre-push: aktiv (core.hooksPath=$(kurz "$aktuell"))"
  exit 0
fi

aktuell_vorher="$(git config --get core.hooksPath 2>/dev/null || true)"
if [ "$aktuell_vorher" = "$ziel_absolut" ]; then
  echo "core.hooksPath bereits gesetzt: $(kurz "$aktuell_vorher")"
else
  git config core.hooksPath "$ziel_absolut"
  if [ -n "$aktuell_vorher" ]; then
    echo "umgestellt von $(kurz "$aktuell_vorher") auf $(kurz "$ziel_absolut")"
  else
    echo "gesetzt: core.hooksPath=$(kurz "$ziel_absolut")"
  fi
fi

for datei in "$ziel_absolut"/*; do
  [ -f "$datei" ] || continue
  name="$(basename "$datei")"
  if [ -x "$datei" ]; then
    echo "ausführbar: $name"
  else
    chmod +x "$datei"
    echo "ausführbar gemacht: $name"
  fi
done
