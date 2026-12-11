// Node-Gegenstück zu .factory/hooks/factory-conf.sh: dieselbe Grammatik für .factory/factory.conf, nie ausgeführt.
// Zeilen: leer, Kommentar (#) oder schluessel=wert aus der Liste unten, jeder Schlüssel einmal. Gleiche Werte je Schlüssel
// wie in der Shell (Listen: ein Eintrag je Zeile). Einziger Unterschied: ein regulärer Ausdruck (test_muster*) wird hier nur
// auf Zeichen geprüft, nicht auf Gültigkeit (POSIX ERE der Shell und JS-RegExp sind nicht dasselbe).
import { readFileSync } from "node:fs";

export const SCHLUESSEL_HOOKS = ["projekt_name", "projekt_typ", "go_variable", "hauptzweig", "geschuetzte_zweige", "push_erlaubt_zweige", "sperre_deploy", "sperre_geheimnisse", "sperre_produktion", "repo_geteilt", "privater_ordner"];
export const SCHLUESSEL_NEU = ["test_befehl", "test_muster", "test_muster_dateien", "build_befehl", "ausgeliefert_pfade", "scratch_variable", "scratch_standard"];
const ALLE = [...SCHLUESSEL_HOOKS, ...SCHLUESSEL_NEU];
const LEER_ERLAUBT = new Set(["push_erlaubt_zweige", "sperre_deploy", "sperre_geheimnisse", "sperre_produktion", "test_befehl", "test_muster", "test_muster_dateien", "build_befehl", "ausgeliefert_pfade"]);
const RE = {
  name: /^[A-Za-z0-9][A-Za-z0-9 ._-]*$/, var: /^[A-Z][A-Z0-9_]*$/, zweig: /^[A-Za-z0-9._/-]+$/, wort: /^[A-Za-z0-9._:/=@-]+$/,
  ordner: /^[A-Za-z0-9._-]+$/, zweige: /^[A-Za-z0-9._/\s-]+$/, muster: /^[A-Za-z0-9._:/=@\s-]+$/, befehl: /^[A-Za-z0-9._:/=@+,-]+(\s+[A-Za-z0-9._:/=@+,-]+)*$/,
  pfad: /^!?[A-Za-z0-9._/*-]+$/, scratch: /^(~\/|\/)[A-Za-z0-9._/-]+$/,
};
const woerter = (v) => v.split(/\s+/).filter(Boolean);

/** Prüft einen Wert; Rückgabe { wert } oder { fehler }. */
function pruefe(k, v) {
  switch (k) {
    case "projekt_name": return RE.name.test(v) ? { wert: v } : { fehler: "ungültig" };
    case "projekt_typ": return v === "saas" || v === "website" ? { wert: v } : { fehler: "ungültig" };
    case "go_variable": case "scratch_variable": return RE.var.test(v) ? { wert: v } : { fehler: "ungültig" };
    case "hauptzweig": return RE.zweig.test(v) ? { wert: v } : { fehler: "ungültig" };
    case "geschuetzte_zweige": case "push_erlaubt_zweige": {
      if (!RE.zweige.test(v) || !woerter(v).every((w) => RE.zweig.test(w))) return { fehler: "ungültig" };
      return { wert: woerter(v).join("\n") };
    }
    case "sperre_deploy": case "sperre_geheimnisse": case "sperre_produktion": {
      const liste = [];
      for (const roh of v.split(";")) {
        const m = roh.trim();
        if (!m || !RE.muster.test(m) || m.startsWith("-") || !woerter(m).every((w) => RE.wort.test(w))) return { fehler: "ungültig" };
        liste.push(woerter(m).join(" "));
      }
      return { wert: liste.join("\n") };
    }
    case "repo_geteilt": return v === "ja" || v === "nein" ? { wert: v } : { fehler: "ungültig" };
    case "privater_ordner": return RE.ordner.test(v) && v !== "." && v !== ".." ? { wert: v } : { fehler: "ungültig" };
    case "test_befehl": case "build_befehl": {
      if (!RE.befehl.test(v)) return { fehler: "ungültig" };
      const erstes = v.split(/\s+/)[0];
      return erstes.startsWith("-") || erstes.includes("=") ? { fehler: "ungültig" } : { wert: woerter(v).join(" ") };
    }
    case "test_muster": case "test_muster_dateien": return { wert: v };
    case "ausgeliefert_pfade": {
      const w = woerter(v);
      return w.every((x) => RE.pfad.test(x) && !x.startsWith("/") && !x.startsWith("!/") && !x.includes("..")) ? { wert: w.join("\n") } : { fehler: "ungültig" };
    }
    case "scratch_standard": return RE.scratch.test(v) && !v.includes("..") ? { wert: v } : { fehler: "ungültig" };
    default: return { fehler: "unbekannt" };
  }
}

/** Liest den Text einer factory.conf. pflicht = Schlüssel, die vorhanden sein müssen (Standard: die der Hooks). Wie in der Shell
 *  tragen auch nach einem Fehler die gültigen Zeilen ihre Werte. Rückgabe { ok, fehler: string[], werte }. */
export function ladeKonfiguration(text, pflicht = SCHLUESSEL_HOOKS) {
  const werte = Object.fromEntries(ALLE.map((k) => [k, ""]));
  const fehler = [];
  const gesehen = new Set();
  for (const roh of text.split("\n")) {
    const z = roh.replace(/\r$/, "").trim();
    if (!z || z.startsWith("#")) continue;
    const m = /^([a-z_]+)\s*=\s*(.*)$/.exec(z);
    if (!m) { fehler.push("keine Zeile der Form schluessel=wert"); continue; }
    const [, k, v] = m;
    if (!ALLE.includes(k)) { fehler.push(`unbekannter Schlüssel ${k}`); continue; }
    if (gesehen.has(k)) { fehler.push(`Schlüssel ${k} kommt mehrfach vor`); continue; }
    gesehen.add(k);
    if (v === "") { if (!LEER_ERLAUBT.has(k)) fehler.push(`Schlüssel ${k} hat keinen Wert`); continue; }
    const r = pruefe(k, v);
    if (r.fehler) { fehler.push(`Wert von ${k} ungültig`); continue; }
    werte[k] = r.wert;
  }
  for (const k of pflicht) if (!gesehen.has(k)) fehler.push(`Pflichtschlüssel ${k} fehlt`);
  const zweige = werte.geschuetzte_zweige.split("\n").filter(Boolean);
  if (werte.hauptzweig && zweige.length) {
    if (!zweige.includes(werte.hauptzweig)) fehler.push("hauptzweig steht nicht in geschuetzte_zweige");
    for (const w of werte.push_erlaubt_zweige.split("\n").filter(Boolean)) {
      if (!zweige.includes(w)) fehler.push(`push_erlaubt_zweige nennt ${w}, das nicht in geschuetzte_zweige steht`);
      if (w === werte.hauptzweig) fehler.push("der Hauptzweig darf nicht in push_erlaubt_zweige stehen");
    }
  }
  return { ok: fehler.length === 0, fehler, werte };
}

export function ladeDatei(datei, pflicht) {
  return ladeKonfiguration(readFileSync(datei, "utf8"), pflicht);
}
