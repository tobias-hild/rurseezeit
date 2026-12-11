// Scratch-Ordner: Name der Umgebungsvariablen und Standardpfad stehen in .factory/factory.conf (scratch_variable, scratch_standard).
// Beispiel: Variable MEIN_SCRATCH, sonst ~/scratch. Leer gilt wie nicht gesetzt (wie in der Shell).
// Eine fehlende oder ungültige Konfiguration ist ein Fehler (kein stilles Zurückfallen auf einen festen Pfad).
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { ladeDatei } from "./factory-conf.mjs";

// Neben dem Skript; wo import.meta.url kein file:-Pfad ist (Testumgebung mit jsdom), der Arbeitsordner (Repo-Ordner, wie bei den Skripten).
function standardKonfig() {
  try { return fileURLToPath(new URL("../.factory/factory.conf", import.meta.url)); } catch { return path.resolve(".factory/factory.conf"); }
}

export function scratchOrdner(env = process.env, konfigDatei = standardKonfig()) {
  const { ok, fehler, werte } = ladeDatei(konfigDatei, ["scratch_variable", "scratch_standard"]);
  if (!ok) throw new Error(`${konfigDatei}: ${fehler.join("; ")}`);
  const gesetzt = env[werte.scratch_variable];
  if (gesetzt) return gesetzt;
  const s = werte.scratch_standard;
  return s.startsWith("~/") ? path.join(os.homedir(), s.slice(2)) : s;
}
