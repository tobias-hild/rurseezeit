// Rauchtest für playbook/adapter/link-skills.sh (im Quellprojekt ohne Test; Verhalten beim Verschieben unverändert).
// Wegwerf-Repo im Temp-Ordner. FACTORY_WURZEL: Mutationsproben laufen gegen eine veränderte Kopie. Lauf: node --test playbook/adapter/test/
import { describe, it, after } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, lstatSync, mkdirSync, mkdtempSync, readlinkSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const skript = join(resolve(process.env.FACTORY_WURZEL ?? "."), "playbook/adapter/link-skills.sh");
const w = realpathSync(mkdtempSync(join(tmpdir(), "linkskills-")));
after(() => rmSync(w, { recursive: true, force: true }));

function repo() {
  const r = join(w, `r${Math.random().toString(36).slice(2)}`);
  spawnSync("git", ["init", "-q", r]);
  mkdirSync(join(r, "skills/eins"), { recursive: true });
  writeFileSync(join(r, "skills/eins/SKILL.md"), "x");
  mkdirSync(join(r, "skills/ohne-datei"), { recursive: true });
  return r;
}
const lauf = (r, ...a) => spawnSync("bash", [skript, ...a], { cwd: r, encoding: "utf8" });

describe("link-skills.sh", () => {
  it("--dry-run legt nichts an und nennt die Ziele", () => {
    const r = repo();
    const l = lauf(r, "--dry-run");
    assert.equal(l.status, 0);
    assert.match(l.stdout, /würde anlegen: \.claude\/skills\/eins -> \.\.\/\.\.\/skills\/eins/);
    assert.match(l.stdout, /würde anlegen: \.agents\/skills\/eins/);
    assert.match(l.stdout, /ÜBERSPRUNGEN ohne-datei \(keine SKILL\.md\)/);
    assert.equal(existsSync(join(r, ".claude")), false);
  });

  it("legt Verknüpfungen an, ein zweiter Lauf meldet sie als vorhanden", () => {
    const r = repo();
    assert.match(lauf(r).stdout, /Zusammenfassung: 0 vorhanden, 2 angelegt, Exit 0/);
    assert.equal(readlinkSync(join(r, ".agents/skills/eins")), "../../skills/eins");
    assert.match(lauf(r).stdout, /Zusammenfassung: 2 vorhanden, 0 angelegt, Exit 0/);
  });

  it("überschreibt nichts: eine Datei oder eine fremde Verknüpfung unter dem Zielnamen ergibt Warnung und Exit 1", () => {
    const r = repo();
    mkdirSync(join(r, ".claude/skills"), { recursive: true });
    writeFileSync(join(r, ".claude/skills/eins"), "fremd");
    const l = lauf(r);
    assert.equal(l.status, 1);
    assert.match(l.stdout, /WARNUNG   \.claude\/skills\/eins existiert und ist keine Verknüpfung/);
    assert.equal(lstatSync(join(r, ".claude/skills/eins")).isSymbolicLink(), false);
    assert.equal(lauf(r).status, 1);
  });

  it("außerhalb eines Git-Repos: Exit 2", () => {
    const leer = join(w, "kein-repo");
    mkdirSync(leer);
    assert.equal(lauf(leer).status, 2);
  });
});
