#!/usr/bin/env bash
# Schritt „Nach dem Merge“ (Stufe 0 des Workflow-Systems, aus dem Quellprojekt). Allgemeines Gerüst: Argumente, Vergleichsbasis,
# Pfadliste, Selbst-Neustart mit Bericht, Test, Build, Diff gegen erwartete Pfade, Zusammenfassung. Läuft auf main nach einem Merge.
# Was ein Projekt ausmacht, steht in .factory/factory.conf (test_befehl, test_muster, test_muster_dateien, build_befehl,
# ausgeliefert_pfade, scratch_variable, scratch_standard; leer = "nicht konfiguriert") und optional in .factory/nach-merge-projekt.sh
# (Projektprüfungen vor und nach dem Build; Schnittstelle in dieser Datei beschrieben, Abschnitt "Projektskript").
# NUR LESEN UND BAUEN: kein Deploy, kein Push, kein Fetch, keine Datenbankabfrage.
# Test- und Buildbefehl laufen ohne eval nach einfacher Wortzerlegung (Shell-Metazeichen lehnt der Parser ab).
# Schreibt den Build (z. B. dist/, gitignored) und einen Bericht nach <Scratch-Ordner>/nach-merge-<datum>.md (Scratch-Ordner: Wert
# der Variablen scratch_variable, sonst scratch_standard; gleicher Inhalt wie die Konsole, am selben Tag wird er überschrieben).
#
# Aufruf: scripts/nach-merge.sh <Testzahl-vor-Merge> (<Pfadlisten-Datei> | --pfade-aus-pr <Nr>) [--basis <Ref>] [--ohne-suite] [--texte]
#   Testzahl-vor-Merge   Vergleichswert (Anzahl bestandener Tests vor dem Merge)
#   Pfadlisten-Datei     Textdatei mit den erwarteten Pfaden, EINE Glob-Zeile je Pfad (# beginnt einen Kommentar). Beispiel:
#                          src/lib/format.ts
#                          docs/**
#                          scripts/nach-merge.sh   # Kommentar
#   --pfade-aus-pr <Nr>  statt der Datei: die Liste kommt aus dem Diff des PR (gh pr diff <Nr> --name-only, nur lesend).
#                        Sie ist dann der Stand des PR, nicht eine unabhängige Erwartung: sie fängt nur Abweichungen zwischen PR und Merge.
#   --basis <Ref>        Vergleichsbasis für den Diff. Ohne die Option gilt HEAD^ (erster Elternteil), aber nur, wenn HEAD ein
#                        Merge-Commit ist (hat einen zweiten Elternteil); sonst Abbruch mit Exit 2.
#                        Im Arbeitszweig als Trockenlauf z. B. --basis main
#   --ohne-suite         Gesamtsuite überspringen (nur für Schnelltests des Skripts)
#   --texte              an das Projektskript weitergeben (NACH_MERGE_TEXTE=1)
# Projektskript .factory/nach-merge-projekt.sh (optional, wird mit bash gestartet):
#   vorbau     vor dem Build; Exit 0 = weiter, sonst Fehler und kein Build; Ausgabe wird angezeigt.
#   pruefung   nach dem Build; gibt den Abschnitt "== 4. ..." samt Überschrift aus; Umgebung NACH_MERGE_FEHLER (1 = Fehler davor) und
#              NACH_MERGE_TEXTE; die Zeile "NM-STATUS: <Text>" ist der Teil der Zusammenfassung und wird nicht angezeigt;
#              Exit 0 ok, 1 Warnung, 2 Fehler.
# Ende der Ausgabe: eine Zusammenfassungszeile (Tests mit Rechenweg, Build, Projektprüfung, Diff-Größe, Exit-Code).
# Exit: 0 alles grün · 1 Warnung(en) · 2 Fehler (Bau, Tests, Projektprüfung)
set -u
repo="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "Kein Git-Repo" >&2; exit 2; }
cd "$repo" || exit 2
beispiel() { printf '%s\n' "  Pfadlisten-Datei: eine Glob-Zeile je Pfad, zum Beispiel:" "    src/lib/format.ts" "    docs/**" "  oder --pfade-aus-pr <Nr> (Liste aus dem Diff des PR)." >&2; }
aufruf() { echo "Aufruf: nach-merge.sh <Testzahl-vor-Merge> (<Pfadlisten-Datei> | --pfade-aus-pr <Nr>) [--basis Ref] [--ohne-suite] [--texte]" >&2; beispiel; exit 2; }
alle=("$@"); basis=""; suite=1; texte=0; pr=""; pos=()
while [ $# -gt 0 ]; do case "$1" in
  --basis) [ $# -ge 2 ] || aufruf; basis="$2"; shift 2;;
  --pfade-aus-pr) [ $# -ge 2 ] || aufruf; pr="$2"; shift 2;;
  --ohne-suite) suite=0; shift;;
  --texte) texte=1; shift;;
  -*) echo "Unbekannt: $1" >&2; exit 2;;
  *) pos+=("$1"); shift;;
esac; done
vorher="${pos[0]:-}"; erwartet="${pos[1]:-}"
if [ -z "$basis" ]; then
  if git rev-parse --verify --quiet "HEAD^2" >/dev/null 2>&1; then basis="HEAD^"
  else echo "FEHLER: HEAD ist kein Merge-Commit (kein zweiter Elternteil): HEAD^ wäre die falsche Vergleichsbasis. Bitte --basis <Ref> angeben (zum Beispiel --basis main im Arbeitszweig oder --basis <Commit vor dem Merge>)." >&2; exit 2
  fi
fi
case "$vorher" in ''|*[!0-9]*) aufruf;; esac
if [ -n "$pr" ]; then
  case "$pr" in ''|*[!0-9]*) echo "--pfade-aus-pr braucht eine PR-Nummer, bekam: $pr" >&2; exit 2;; esac
  [ -z "$erwartet" ] || { echo "Pfadlisten-Datei und --pfade-aus-pr schließen sich aus." >&2; exit 2; }
else
  [ "${#pos[@]}" -eq 2 ] || aufruf
  [ -f "$erwartet" ] || { echo "Datei mit erwarteten Pfaden fehlt: $erwartet" >&2; beispiel; exit 2; }
fi
# Konfiguration: nur die Schlüssel, die dieses Skript braucht; strenger Parser, nie source. Fehler = Exit 2, nichts wird ausgeführt.
konf_parser=".factory/hooks/factory-conf.sh"
[ -r "$konf_parser" ] || { echo "FEHLER: Parser $konf_parser fehlt oder ist nicht lesbar. So behebst du es: git restore --source=main -- $konf_parser" >&2; exit 2; }
. "$konf_parser"
[ "${conf_parser_geladen:-}" = 1 ] || { echo "FEHLER: Parser $konf_parser lässt sich nicht vollständig laden." >&2; exit 2; }
conf_lade ".factory/factory.conf" test_befehl test_muster test_muster_dateien build_befehl ausgeliefert_pfade scratch_variable scratch_standard \
  || { echo "FEHLER: .factory/factory.conf: $conf_fehler" >&2; echo "So behebst du es: $conf_fix" >&2; exit 2; }
# Bericht: das Skript startet sich einmal selbst und schreibt die Ausgabe zusätzlich in die Berichtsdatei.
if [ -z "${NACH_MERGE_INNEN:-}" ]; then
  bericht_dir="$(conf_scratch_ordner)" || { echo "FEHLER: Scratch-Ordner nicht bestimmbar." >&2; exit 2; }
  bericht="$bericht_dir/nach-merge-$(date +%F).md"
  if mkdir -p "$bericht_dir" 2>/dev/null && : >"$bericht" 2>/dev/null; then :; else echo "WARNUNG: Bericht nicht schreibbar ($bericht), nur Konsole." >&2; bericht=/dev/null; fi
  NACH_MERGE_INNEN=1 bash "$0" "${alle[@]}" | tee "$bericht"; rc=${PIPESTATUS[0]}
  [ "$bericht" = /dev/null ] || echo "Bericht: $bericht" >&2
  exit "$rc"
fi
warn=0; fehler=0; s_tests="übersprungen"; s_build="übersprungen"; s_projekt="Projektprüfung nicht konfiguriert"
projekt_skript=""; [ -f .factory/nach-merge-projekt.sh ] && projekt_skript=".factory/nach-merge-projekt.sh"
nicht_konf() { echo "nicht konfiguriert ($1 leer in .factory/factory.conf)"; }
if [ -n "$pr" ]; then
  erwartet="$(mktemp)"; pfadtmp="$erwartet"; trap 'rm -f "$pfadtmp"' EXIT
  if ! ${NACH_MERGE_GH:-gh} pr diff "$pr" --name-only >"$erwartet" 2>/dev/null || [ ! -s "$erwartet" ]; then
    echo "FEHLER: Pfadliste aus PR $pr nicht lesbar (gh pr diff $pr --name-only, im Repo-Ordner und mit gh-Login)." >&2; exit 2; fi
  echo "Pfadliste aus dem Diff von PR $pr: $(wc -l <"$erwartet" | tr -d ' ') Pfade"
fi
echo "== 1. git status -sb"; git status -sb
echo; echo "== 2. Gesamtsuite (Vergleichswert vor Merge: $vorher)"
if [ -z "$conf_test_befehl" ]; then nicht_konf test_befehl; s_tests="nicht konfiguriert"
elif [ "$suite" = 1 ]; then
  log="$(mktemp)"; trap 'rm -f "$log" "${pfadtmp:-}"' EXIT
  read -r -a cmd <<< "$conf_test_befehl"
  # env -u: NACH_MERGE_INNEN (Selbst-Neustart oben) darf nicht an die Suite vererbt werden, sonst scheitert nachMerge.test.ts, das das Skript selbst aufruft.
  env -u NACH_MERGE_INNEN "${cmd[@]}" >"$log" 2>&1; rc=$?
  # Letzter Treffer eines Musters aus der Konfiguration (Fanggruppe 1 = Zahl); [[ =~ ]] wendet nur an, führt nichts aus.
  zahl() { local z r=""; [ -n "$2" ] || return 0; while IFS= read -r z; do [[ $z =~ $2 ]] && r="${BASH_REMATCH[1]}"; done < "$1"; printf '%s' "$r"; }
  tests="$(zahl "$log" "$conf_test_muster")"; dateien="$(zahl "$log" "$conf_test_muster_dateien")"
  echo "Dateien bestanden: ${dateien:-?} · Tests bestanden: ${tests:-?} · Test-Exit: $rc"
  if [ "$rc" -ne 0 ]; then echo "FEHLER: Suite nicht grün"; fehler=1; s_tests="FEHLER (Test-Exit $rc)"
  elif [ -z "$conf_test_muster" ]; then echo "Testzahl: nicht konfiguriert (test_muster leer in .factory/factory.conf)"; s_tests="bestanden, Zahl nicht konfiguriert"
  elif [ -z "$tests" ]; then echo "FEHLER: Suite nicht grün"; fehler=1; s_tests="FEHLER (Test-Exit $rc)"
  else echo "Rechenweg: vorher $vorher + Differenz $((tests - vorher)) = jetzt $tests"
    s_tests="$tests bestanden (vorher $vorher + Differenz $((tests - vorher)) = jetzt $tests)"
    [ "$tests" -lt "$vorher" ] && { echo "WARNUNG: weniger Tests als vor dem Merge"; warn=1; }; fi
else echo "übersprungen (--ohne-suite)"; fi
echo; echo "== 3. Build"
if [ -z "$conf_build_befehl" ]; then nicht_konf build_befehl; s_build="nicht konfiguriert"
else
  vb=0; [ -z "$projekt_skript" ] || { bash "$projekt_skript" vorbau || vb=$?; }
  if [ "$vb" -ne 0 ]; then fehler=1; s_build=FEHLER
  else
    read -r -a cmd <<< "$conf_build_befehl"
    if "${cmd[@]}" >/tmp/nach-merge-build.$$ 2>&1; then echo "Build ok"; s_build=ok; else s_build=FEHLER; echo "FEHLER: Build fehlgeschlagen (Ende der Ausgabe:)"; tail -15 /tmp/nach-merge-build.$$; fehler=1; fi
    rm -f /tmp/nach-merge-build.$$
  fi
fi
echo
if [ -n "$projekt_skript" ]; then
  pout="$(NACH_MERGE_FEHLER="$fehler" NACH_MERGE_TEXTE="$texte" bash "$projekt_skript" pruefung)"; prc=$?
  printf '%s\n' "$pout" | grep -v '^NM-STATUS: '
  st="$(printf '%s\n' "$pout" | sed -n 's/^NM-STATUS: //p' | tail -1)"; [ -z "$st" ] || s_projekt="$st"
  [ "$prc" -eq 1 ] && warn=1; [ "$prc" -ge 2 ] && fehler=1
else
  echo "== 4. Projektprüfung"; echo "nicht konfiguriert (kein .factory/nach-merge-projekt.sh)"
fi
echo; echo "== 5. git diff --stat $basis..HEAD gegen erwartete Pfade"
git diff --stat "$basis" HEAD
geaendert="$(git diff --name-only "$basis" HEAD)"
# ausgeliefert_pfade: Eintrag mit / am Ende = Präfix, sonst Glob; ! davor = Ausnahme. Berührt = ein Eintrag passt, keine Ausnahme.
passt() { local f="$1" p="$2"; case "$p" in */) p="$p*";; esac; case "$f" in $p) return 0;; esac; return 1; }
ist_ausgeliefert() { local p ja=1; while IFS= read -r p; do [ -n "$p" ] || continue
    case "$p" in '!'*) passt "$1" "${p#!}" && return 1;; *) passt "$1" "$p" && ja=0;; esac
  done <<< "$conf_ausgeliefert_pfade"; return "$ja"; }
unerwartet=""; beruehrt_ausgeliefert=0
while IFS= read -r f; do
  [ -z "$f" ] && continue
  ok=0
  while IFS= read -r p; do p="${p%%#*}"; p="$(echo "$p" | xargs)"; [ -z "$p" ] && continue
    # shellcheck disable=SC2053
    case "$f" in $p) ok=1; break;; esac
    p2="${p//\*\*/*}"; case "$f" in $p2) ok=1; break;; esac
  done < "$erwartet"
  [ "$ok" = 0 ] && unerwartet="$unerwartet$f"$'\n'
  ist_ausgeliefert "$f" && beruehrt_ausgeliefert=1
done <<< "$geaendert"
if [ -n "$unerwartet" ]; then echo "WARNUNG: geänderte Pfade außerhalb der erwarteten Liste:"; printf '%s' "$unerwartet" | sed 's/^/  /'; warn=1; else echo "Alle geänderten Pfade stehen in der erwarteten Liste."; fi
while IFS= read -r p; do p="${p%%#*}"; p="$(echo "$p" | xargs)"; [ -z "$p" ] && continue
  g=0; while IFS= read -r f; do case "$f" in ${p//\*\*/*}) g=1; break;; esac; done <<< "$geaendert"
  [ "$g" = 0 ] && { echo "WARNUNG: erwarteter Pfad nicht im Diff: $p"; warn=1; }
done < "$erwartet"
echo; echo "== 6. Auslieferungs-Hinweis"
if [ -z "$conf_ausgeliefert_pfade" ]; then nicht_konf ausgeliefert_pfade
else
  pos_liste=(); while IFS= read -r p; do case "$p" in ''|'!'*) ;; *) pos_liste+=("$p");; esac; done <<< "$conf_ausgeliefert_pfade"
  n=${#pos_liste[@]}; [ "$n" -gt 0 ] || pos_liste=("(nur Ausnahmen)"); n=${#pos_liste[@]}; oder="${pos_liste[0]}"; noch="weder ${pos_liste[0]}"
  for ((i = 1; i < n; i++)); do
    noch="$noch noch ${pos_liste[$i]}"
    if [ "$i" -eq $((n - 1)) ]; then oder="$oder oder ${pos_liste[$i]}"; else oder="$oder, ${pos_liste[$i]}"; fi
  done
  # a, b oder c: bei mehr als zwei Einträgen steht das Komma vor dem vorletzten, "oder" vor dem letzten
  if [ "$beruehrt_ausgeliefert" = 1 ]; then echo "Der Diff berührt $oder: Auslieferung zu prüfen (nur vom Hauptzweig, macht der Eigentümer des Projekts)."
  else echo "Der Diff berührt $noch: keine Auslieferung nötig."; fi
fi
echo; echo "Kein Deploy, kein Push ausgeführt."
rc=0; [ "$warn" = 1 ] && rc=1; [ "$fehler" = 1 ] && rc=2
diffgr="$(git diff --shortstat "$basis" HEAD | sed 's/^ *//')"; [ -z "$diffgr" ] && diffgr="keine Änderungen"
echo "ZUSAMMENFASSUNG: Tests $s_tests · Build $s_build · $s_projekt · Diff $diffgr · Exit $rc"
exit "$rc"
