#!/usr/bin/env bash
# Test des Git-Hooks .factory/git-hooks/pre-push. Baut ein bares Remote
# und ein Arbeits-Repo in /tmp auf (kein Netzwerk) und setzt core.hooksPath NUR in
# diesem Wegwerf-Repo, nicht im Repo, das den Test enthält. Führt den echten Hook aus diesem Ordner
# aus. Aufruf: .factory/git-hooks/pruefe-pre-push.sh (Exit 0 nur wenn alle Fälle bestehen)
set -u
dir="$(cd "$(dirname "$0")" && pwd)"

fehler=0; n=0
melde() { # label erwartet ist
  n=$((n+1))
  if [ "$2" = "$3" ]; then
    echo "ok    $1 -> $3"
  else
    echo "FEHLT $1 -> $3 (erwartet $2)"
    fehler=$((fehler+1))
  fi
}

remote_parent="$(mktemp -d)"
work_parent="$(mktemp -d)"
remote="$remote_parent/remote.git"
work="$work_parent/work"
trap 'rm -rf "$remote_parent" "$work_parent"' EXIT

git init -q --bare -b main "$remote"
# Git selbst verweigert sonst das Löschen des aktuellen Branches (receive.denyDeleteCurrent,
# Standard "refuse") unabhängig vom Hook; hier abschalten, damit Fall 2 wirklich den Hook prüft.
git -C "$remote" config receive.denyDeleteCurrent ignore
git init -q -b main "$work"
git -C "$work" config user.name t
git -C "$work" config user.email t@t
git -C "$work" remote add origin "$remote"

# --- Aufbau ohne Hook: main und arbeit anlegen und auf das Remote bringen
git -C "$work" commit -q --allow-empty -m init
git -C "$work" push -q origin main
git -C "$work" branch arbeit
git -C "$work" push -q origin arbeit

# --- Hook aktivieren, NUR in diesem Wegwerf-Repo (nicht im Repo, das den Test enthält)
git -C "$work" config core.hooksPath "$dir"

# Fall 1: Push auf main blockiert
git -C "$work" checkout -q main
git -C "$work" commit -q --allow-empty -m "main weiter"
git -C "$work" push origin main > /dev/null 2>&1
rc=$?; [ "$rc" -ne 0 ] && ist=blockiert || ist=erlaubt
melde "Push auf main" blockiert "$ist"

# Fall 2: Löschen von main blockiert
git -C "$work" push origin --delete main > /dev/null 2>&1
rc=$?; [ "$rc" -ne 0 ] && ist=blockiert || ist=erlaubt
melde "Löschen von main" blockiert "$ist"

# Fall 3: neuer Arbeits-Branch erlaubt
git -C "$work" checkout -q -b arbeit-neu
git -C "$work" push origin arbeit-neu > /dev/null 2>&1
rc=$?; [ "$rc" -eq 0 ] && ist=erlaubt || ist=blockiert
melde "neuer Arbeits-Branch" erlaubt "$ist"

# Fall 4: Fast-Forward auf Arbeits-Branch erlaubt
git -C "$work" checkout -q arbeit
git -C "$work" commit -q --allow-empty -m "arbeit weiter"
git -C "$work" push origin arbeit > /dev/null 2>&1
rc=$?; [ "$rc" -eq 0 ] && ist=erlaubt || ist=blockiert
melde "Fast-Forward auf Arbeits-Branch" erlaubt "$ist"

# Fall 5: Force-Push auf Arbeits-Branch blockiert
git -C "$work" reset -q --hard HEAD~1
git -C "$work" push --force origin arbeit > /dev/null 2>&1
rc=$?; [ "$rc" -ne 0 ] && ist=blockiert || ist=erlaubt
melde "Force-Push auf Arbeits-Branch" blockiert "$ist"

# Fall 6: Löschen eines Arbeits-Branches erlaubt
git -C "$work" push origin --delete arbeit-neu > /dev/null 2>&1
rc=$?; [ "$rc" -eq 0 ] && ist=erlaubt || ist=blockiert
melde "Löschen eines Arbeits-Branches" erlaubt "$ist"

# --- Fall 7 und 8: Worktree-Lücke bei core.hooksPath. Eigener,
# in sich geschlossener Aufbau: der Hook liegt hier NICHT extern (wie oben über
# core.hooksPath=$dir), sondern als getrackte Datei IM Testrepo unter
# .factory/git-hooks - wie scripts/setup-git-hooks.sh es im echten Repo vorfindet.
remote2_parent="$(mktemp -d)"
work2_parent="$(mktemp -d)"
remote2="$remote2_parent/remote.git"
work2="$work2_parent/work"
trap 'rm -rf "$remote_parent" "$work_parent" "$remote2_parent" "$work2_parent"' EXIT

git init -q --bare -b main "$remote2"
git init -q -b main "$work2"
git -C "$work2" config user.name t
git -C "$work2" config user.email t@t
git -C "$work2" remote add origin "$remote2"

# Commit 1 ohne Hook-Ordner, Commit 2 MIT .factory/git-hooks (Kopie des echten Hooks) -> main
echo x > "$work2/text.txt"
git -C "$work2" add text.txt
git -C "$work2" commit -q -m "ohne hook-ordner"
mkdir -p "$work2/.factory/git-hooks"
cp "$dir/pre-push" "$work2/.factory/git-hooks/pre-push"
chmod +x "$work2/.factory/git-hooks/pre-push"
# der Hook liest Parser und Konfiguration relativ zu sich selbst: beides gehört mit ins Testrepo, sonst blockiert er nur wegen des fehlenden Parsers
mkdir -p "$work2/.factory/hooks"
cp "$dir/../hooks/factory-conf.sh" "$work2/.factory/hooks/factory-conf.sh"
cp "$dir/../factory.conf" "$work2/.factory/factory.conf"
git -C "$work2" add .factory
git -C "$work2" commit -q -m "mit hook-ordner"
git -C "$work2" push -q origin main

# Branch ohne-hook: Nachfahre von main (für gültigen Fast-Forward), Hook-Ordner darin entfernt
git -C "$work2" checkout -q -b ohne-hook
git -C "$work2" rm -rq .factory > /dev/null
git -C "$work2" commit -q -m "entferne hook-ordner"
git -C "$work2" checkout -q main
zweite2="$work2_parent/zweite"
git -C "$work2" worktree add -q "$zweite2" ohne-hook
git -C "$zweite2" commit -q --allow-empty -m "weiterer commit, bleibt nachfahre von main"

# Fall 7: core.hooksPath ABSOLUT (scripts/setup-git-hooks.sh) -> Push aus der zweiten
# Arbeitskopie (Branch ohne Hook-Ordner) auf main bleibt blockiert.
git -C "$work2" config core.hooksPath "$work2/.factory/git-hooks"
git -C "$zweite2" push origin HEAD:main > /dev/null 2>&1
rc=$?; [ "$rc" -ne 0 ] && ist=blockiert || ist=erlaubt
melde "Worktree ohne Hook-Ordner, core.hooksPath absolut" blockiert "$ist"

# Fall 8 (Dokumentation der Ursache, nur weil die Messung es gezeigt hat): mit
# core.hooksPath RELATIV gesetzt löst Git den Pfad gegen die zweite Arbeitskopie auf,
# in der der Hook-Ordner fehlt - der Hook läuft dort nicht, der Push rutscht durch.
git -C "$work2" config core.hooksPath ".factory/git-hooks"
git -C "$zweite2" commit -q --allow-empty -m "noch ein commit fuer fall 10"
git -C "$zweite2" push origin HEAD:main > /dev/null 2>&1
rc=$?; [ "$rc" -eq 0 ] && ist=erlaubt || ist=blockiert
melde "Worktree ohne Hook-Ordner, core.hooksPath relativ (Ursache)" erlaubt "$ist"

# --- Fall 9 bis 11 (NEU im Factory-Repo): eigene Konfiguration mit einem geschützten Zweig, auf den per Fast-Forward gepusht
# werden darf (hold), und eine kaputte Konfiguration. Der Hook liegt hier samt Parser als Kopie in einem Wegwerf-Ordner
# (core.hooksPath zeigt dorthin), die echte Konfiguration des Repos hat keinen solchen Zweig.
fx_parent="$(mktemp -d)"; remote3_parent="$(mktemp -d)"; work3_parent="$(mktemp -d)"
trap 'rm -rf "$remote_parent" "$work_parent" "$remote2_parent" "$work2_parent" "$fx_parent" "$remote3_parent" "$work3_parent"' EXIT
fx="$fx_parent/.factory"; mkdir -p "$fx/git-hooks" "$fx/hooks"
cp "$dir/pre-push" "$fx/git-hooks/pre-push"; chmod +x "$fx/git-hooks/pre-push"
cp "$dir/../hooks/factory-conf.sh" "$fx/hooks/factory-conf.sh"
printf '%s\n' projekt_name=fixture projekt_typ=website go_variable=PROJEKT_GO hauptzweig=main 'geschuetzte_zweige=main hold' push_erlaubt_zweige=hold \
  sperre_deploy= sperre_geheimnisse= sperre_produktion= repo_geteilt=nein privater_ordner=intern > "$fx/factory.conf"
remote3="$remote3_parent/remote.git"; work3="$work3_parent/work"
git init -q --bare -b main "$remote3"
git init -q -b main "$work3"; git -C "$work3" config user.name t; git -C "$work3" config user.email t@t
git -C "$work3" remote add origin "$remote3"
git -C "$work3" commit -q --allow-empty -m init; git -C "$work3" push -q origin main
git -C "$work3" branch hold; git -C "$work3" push -q origin hold
git -C "$work3" branch arbeit; git -C "$work3" push -q origin arbeit
git -C "$work3" config core.hooksPath "$fx/git-hooks"

# Fall 9: Löschen des geschützten Zweigs hold blockiert (zweite Sperre, auch wenn gepusht werden darf)
git -C "$work3" push origin --delete hold > /dev/null 2>&1
rc=$?; [ "$rc" -ne 0 ] && ist=blockiert || ist=erlaubt
melde "Löschen eines geschützten Zweigs mit Fast-Forward-Erlaubnis" blockiert "$ist"

# Fall 10: Fast-Forward-Push auf hold erlaubt
git -C "$work3" checkout -q hold
git -C "$work3" commit -q --allow-empty -m "hold weiter"
git -C "$work3" push origin hold > /dev/null 2>&1
rc=$?; [ "$rc" -eq 0 ] && ist=erlaubt || ist=blockiert
melde "Fast-Forward-Push auf geschützten Zweig mit Erlaubnis" erlaubt "$ist"

# Fall 11: kaputte Konfiguration: sonst erlaubter Push auf einen Arbeits-Branch blockiert (fail closed)
git -C "$work3" checkout -q arbeit
git -C "$work3" commit -q --allow-empty -m "arbeit weiter"
echo unsinn >> "$fx/factory.conf"
git -C "$work3" push origin arbeit > /dev/null 2>&1
rc=$?; [ "$rc" -ne 0 ] && ist=blockiert || ist=erlaubt
melde "ungültige Konfiguration, sonst erlaubter Push" blockiert "$ist"

echo "Zusammenfassung: $n Fälle, $fehler Abweichung(en)"
[ "$fehler" -eq 0 ]
