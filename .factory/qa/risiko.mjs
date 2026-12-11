// Risikostufe aus geänderten Pfaden: höchste Stufe gewinnt; erste passende Regel je Datei; ohne Regel = pruefung.
// Aufruf: node .factory/qa/risiko.mjs [Pfad ...]   (ohne Argument: git diff --name-only -z origin/main...HEAD, NUL-getrennt: Pfade mit Zeilenumbruch bleiben ganz)
import { readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

const RANG = { frei: 0, pruefung: 1, go: 2 };
const NAMEN = { frei: "frei", pruefung: "mit Prüfung", go: "nur mit Go" };

export function globZuRegex(g) {
  let r = "";
  for (let i = 0; i < g.length; i++) {
    const c = g[i];
    if (c === "*" && g[i + 1] === "*") { i++; if (g[i + 1] === "/") { r += "(?:.*/)?"; i++; } else r += ".*"; }
    else if (c === "*") r += "[^/]*";
    else r += c.replace(/[.+?^${}()|[\]\\]/g, "\\$&");
  }
  return new RegExp(`^${r}$`, "s"); // s: "." trifft auch einen Zeilenumbruch im Pfadnamen
}

export function ladeRegeln(text) {
  return text.split("\n").map((z) => z.replace(/#.*/, "").trim()).filter(Boolean).map((z) => {
    const [stufe, glob] = z.split(/\s+/);
    if (!(stufe in RANG)) throw new Error(`Unbekannte Stufe: ${stufe}`);
    return { stufe, glob, re: globZuRegex(glob) };
  });
}

/** Liest das Profil des Projekts <wurzel>/.factory/risiko-pfade.txt. Fehlt es oder hat es keine gültige Regel: Fehler, kein stiller Standard „mit Prüfung“. */
export function ladeProfil(wurzel) {
  const datei = join(wurzel, ".factory", "risiko-pfade.txt");
  let text;
  try { text = readFileSync(datei, "utf8"); } catch { throw new Error(`Risikoprofil nicht gefunden: ${datei}`); }
  const regeln = ladeRegeln(text);
  if (!regeln.length) throw new Error(`Risikoprofil ohne gültige Regel (nur Kommentare oder leer): ${datei}`);
  return regeln;
}

export function stufeFuer(pfad, regeln) {
  const r = regeln.find((x) => x.re.test(pfad));
  return r ? r.stufe : "pruefung";
}

export function bewerte(pfade, regeln) {
  const je = pfade.map((p) => ({ pfad: p, stufe: stufeFuer(p, regeln) }));
  const hoechste = je.reduce((m, x) => (RANG[x.stufe] > RANG[m] ? x.stufe : m), "frei");
  return { je, stufe: hoechste, name: NAMEN[hoechste] };
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  try {
    // Projekt = Git-Wurzel des Arbeitsordners (sonst der Arbeitsordner), nicht der Ort dieses Skripts
    let wurzel = process.cwd();
    try { wurzel = execFileSync("git", ["rev-parse", "--show-toplevel"], { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim() || wurzel; } catch {}
    const regeln = ladeProfil(wurzel);
    let pfade = process.argv.slice(2);
    if (!pfade.length) pfade = execFileSync("git", ["diff", "--name-only", "-z", "origin/main...HEAD"], { encoding: "utf8" }).split("\0").filter(Boolean);
    const e = bewerte(pfade, regeln);
    for (const x of e.je) console.log(`${NAMEN[x.stufe].padEnd(11)} ${x.pfad}`);
    console.log(`Risikostufe: ${e.name}`);
  } catch (fehler) {
    console.error(`FEHLER: ${fehler.message}`);
    process.exit(1);
  }
}
