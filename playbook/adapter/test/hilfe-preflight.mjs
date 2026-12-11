// Gemeinsame Hilfen für die Tests der Preflight-Zusatzprüfungen (Harness-Stück und Datenbank-Stück): Wegwerf-Projekt im Temp-Ordner mit
// Hooks, Soll, passender lokaler Einstellungsdatei und .factory/preflight.d/; Netz und Datenbank-CLI sind Attrappen.
// FACTORY_WURZEL: Mutationsproben lassen die Tests gegen eine veränderte Kopie der Dateien laufen.
import { spawnSync } from "node:child_process";
import { chmodSync, cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join, resolve } from "node:path";

export const wurzel = resolve(process.env.FACTORY_WURZEL ?? ".");
export const skript = join(wurzel, "scripts/preflight.sh");
export const hatJq = spawnSync("jq", ["--version"]).status === 0;
export const w = realpathSync(mkdtempSync(join(tmpdir(), "preflight-")));
// Einstellungsdatei des Agenten im Wegwerf-Projekt
export const EINSTELLUNGEN = join(".cl" + "aude", "settings.local.json");

export const git = (cwd, ...a) => spawnSync("git", ["-c", "user.name=t", "-c", "user.email=t@t", ...a], { cwd, encoding: "utf8" });

/** Pfad der Datei in <ordner>, deren Name auf das Muster passt (Stück per Muster statt per Name; das Harness-Stück liegt hier, das Datenbank-Stück im Test dazu). */
export const stueck = (ordner, muster) => join(wurzel, ordner, readdirSync(join(wurzel, ordner)).find((f) => muster.test(f)));
export const STUECK_HARNESS = stueck("playbook/adapter", /^preflight-.*\.sh$/);

/**
 * PATH nur mit den Werkzeugen, die das Skript braucht; jq optional. attrappen: { <Befehlsname>: <Skripttext> }.
 */
export function bin(name, mitJq, attrappen = {}) {
  const d = join(w, `bin-${name}`);
  mkdirSync(d);
  const tools = ["git", "bash", "env", "mktemp", "rm", "mkdir", "tr", "awk", "cut", "sed", "sort", "comm", "dirname", "basename", "date", "head", "cat", "wc", "shasum", "grep", "cp", "tee", "ls"];
  if (mitJq) tools.push("jq");
  for (const t of tools) {
    const p = spawnSync("sh", ["-c", `command -v ${t}`], { encoding: "utf8" }).stdout.trim();
    if (p) symlinkSync(p, join(d, t));
  }
  for (const [befehl, text] of Object.entries(attrappen)) {
    writeFileSync(join(d, befehl), text);
    chmodSync(join(d, befehl), 0o755);
  }
  return d;
}

export let n = 0;
export const zaehle = () => n++;

/** Wegwerf-Projekt mit Hooks, Soll, passender lokaler Einstellungsdatei, absolutem Hook-Pfad und den angegebenen Zusatzprüfungen (Name in preflight.d -> Quelldatei). */
export function projekt(zusatz = { "10-harness.sh": STUECK_HARNESS }) {
  const p = join(w, `p${n++}`);
  mkdirSync(join(p, ".factory"), { recursive: true });
  mkdirSync(join(p, EINSTELLUNGEN.split("/")[0]));
  git(p, "init", "-q", "-b", "main");
  git(p, "commit", "-q", "--allow-empty", "-m", "x");
  cpSync(join(wurzel, ".factory/hooks"), join(p, ".factory/hooks"), { recursive: true });
  cpSync(join(wurzel, ".factory/git-hooks"), join(p, ".factory/git-hooks"), { recursive: true });
  cpSync(join(wurzel, ".factory/factory.conf"), join(p, ".factory/factory.conf"));
  const soll = JSON.parse(readFileSync(join(p, ".factory/hooks/settings-ausschnitt.json"), "utf8"));
  delete soll._hinweis;
  writeFileSync(join(p, EINSTELLUNGEN), JSON.stringify(soll, null, 2));
  git(p, "config", "core.hooksPath", join(p, ".factory/git-hooks"));
  if (zusatz) {
    mkdirSync(join(p, ".factory/preflight.d"));
    for (const [name, quelle] of Object.entries(zusatz)) {
      const ziel = join(p, ".factory/preflight.d", name);
      // Verknüpfung wie im echten Projekt (auf eine Datei, die dort ebenfalls ausführbar liegt)
      symlinkSync(quelle, ziel);
    }
  }
  return { p, soll };
}

export const einstellungen = (p, f) => {
  const d = join(p, EINSTELLUNGEN);
  const s = JSON.parse(readFileSync(d, "utf8"));
  f(s);
  writeFileSync(d, JSON.stringify(s, null, 2));
};

/** Preflight im Projekt p laufen lassen; liefert Exit, stderr, stdout und den Bericht. */
export function lauf(p, opt = {}) {
  const b = bin(`b${n++}`, opt.jq !== false, opt.attrappen ?? {});
  const scratch = join(w, `s${n++}`);
  const r = spawnSync("bash", [opt.skript ?? skript], {
    cwd: opt.cwd ?? p,
    encoding: "utf8",
    env: { PATH: b, HOME: w, FACTORY_SCRATCH: scratch, GIT_SSH_COMMAND: "false", ...(opt.env ?? {}) },
  });
  // Ohne lesbare Konfiguration/Parser kennt der Preflight den Scratch-Ordner nicht und schreibt nach $HOME/.cache/factory-scratch/<Repo>.
  let datei = join(scratch, "preflight.md");
  if (!existsSync(datei)) datei = join(w, ".cache/factory-scratch", basename(p), "preflight.md");
  return { status: r.status, stderr: r.stderr, stdout: r.stdout, md: existsSync(datei) ? readFileSync(datei, "utf8") : "" };
}
export { chmodSync, cpSync, mkdirSync, readFileSync, symlinkSync, writeFileSync, join, resolve, spawnSync };
