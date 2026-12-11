// Tests für die Preflight-Zusatzprüfung des Harness (playbook/adapter/preflight-*.sh): Check „Hook-Einträge“.
// Umsetzung des Abschnitts „Preflight: Check Hook-Einträge“ von src/test/factory/preflight.test.ts (dem Quellprojekt) auf node:test,
// dazu ein Test für den Einzelstart. Wegwerf-Projekt im Temp-Ordner, Netz ist eine Attrappe. Lauf: node --test playbook/adapter/test/
import { describe, it, after } from "node:test";
import assert from "node:assert/strict";
import { rmSync } from "node:fs";
import { chmodSync, git, hatJq, join, lauf, projekt, einstellungen, STUECK_HARNESS, spawnSync, w, writeFileSync, readFileSync, EINSTELLUNGEN } from "./hilfe-preflight.mjs";

after(() => rmSync(w, { recursive: true, force: true }));

/** Muss STOPP melden: Exit 1, Abschnitt mit Behebung, und `was` taucht im Text auf. */
function erwarteStopp(r, was) {
  assert.equal(r.status, 1);
  assert.match(r.stderr, /STOPP/);
  assert.match(r.md, /STOPP: Die Sicherheits-Hooks/);
  assert.match(r.md, /Was fehlt:/);
  assert.match(r.md, /So behebst du es/);
  assert.match(r.md, was);
  assert.doesNotMatch(r.md, /Hook-Einträge: ok/);
}

describe("Preflight: Check Hook-Einträge", { skip: !hatJq }, () => {
  it("alles ok: Exit 0, ok-Zeile, Timeout-Hinweis", () => {
    const r = lauf(projekt().p);
    assert.equal(r.status, 0);
    assert.match(r.md, /Hook-Einträge: ok \(4 Einträge/);
    assert.match(r.md, /Nicht prüfbar: Hook-Timeouts/);
    assert.doesNotMatch(r.md, /STOPP/);
  });

  it("Eintrag fehlt", () => {
    const { p } = projekt();
    einstellungen(p, (s) => s.hooks.PreToolUse[1].hooks.pop());
    erwarteStopp(lauf(p), /Eintrag fehlt in \.claude\/settings\.local\.json: .*go-gate\.sh/);
  });

  it("zusätzlicher Eintrag, der nicht im Soll steht", () => {
    const { p } = projekt();
    einstellungen(p, (s) => s.hooks.PreToolUse[1].hooks.push({ type: "command", command: "\"$CLAUDE_PROJECT_DIR\"/.factory/hooks/lib.sh" }));
    erwarteStopp(lauf(p), /steht nicht im Soll: .*lib\.sh/);
  });

  it("Pfad falsch: Eintrag weicht ab und Datei fehlt", () => {
    const { p } = projekt();
    einstellungen(p, (s) => (s.hooks.PreToolUse[1].hooks[0].command = "\"$CLAUDE_PROJECT_DIR\"/.factory/hooks/gibt-es-nicht.sh"));
    const r = lauf(p);
    erwarteStopp(r, /Hook-Datei fehlt: \.factory\/hooks\/gibt-es-nicht\.sh/);
    assert.match(r.md, /Eintrag fehlt in .*schutz-push\.sh/);
  });

  it("Datei nicht ausführbar", () => {
    const { p } = projekt();
    chmodSync(join(p, ".factory/hooks/go-gate.sh"), 0o644);
    const r = lauf(p);
    erwarteStopp(r, /Hook-Datei nicht ausführbar: \.factory\/hooks\/go-gate\.sh/);
    assert.match(r.md, /chmod \+x \.factory\/hooks\/go-gate\.sh/);
  });

  it("Hook-Pfad ins Leere", () => {
    const { p } = projekt();
    git(p, "config", "core.hooksPath", join(p, "gibt-es-nicht"));
    erwarteStopp(lauf(p), /core\.hooksPath zeigt ins Leere/);
  });

  it("Hook-Pfad nicht gesetzt", () => {
    const { p } = projekt();
    git(p, "config", "--unset", "core.hooksPath");
    erwarteStopp(lauf(p), /core\.hooksPath ist nicht gesetzt/);
  });

  it("pre-push fehlt im Hook-Ordner", () => {
    const { p } = projekt();
    rmSync(join(p, ".factory/git-hooks/pre-push"));
    erwarteStopp(lauf(p), /fehlt die Datei pre-push/);
  });

  it("pre-push nicht ausführbar", () => {
    const { p } = projekt();
    chmodSync(join(p, ".factory/git-hooks/pre-push"), 0o644);
    erwarteStopp(lauf(p), /pre-push in \.factory\/git-hooks ist nicht ausführbar/);
  });

  it("lokale Einstellungsdatei fehlt", () => {
    const { p } = projekt();
    rmSync(join(p, EINSTELLUNGEN));
    const r = lauf(p);
    erwarteStopp(r, /Die Datei \.claude\/settings\.local\.json fehlt/);
    assert.match(r.md, /jq 'del\(\._hinweis\)'/);
  });

  it("lokale Einstellungsdatei kein JSON", () => {
    const { p } = projekt();
    writeFileSync(join(p, EINSTELLUNGEN), "{ kaputt");
    erwarteStopp(lauf(p), /kein gültiges JSON/);
  });

  it("Soll-Datei fehlt", () => {
    const { p } = projekt();
    rmSync(join(p, ".factory/hooks/settings-ausschnitt.json"));
    erwarteStopp(lauf(p), /Soll-Datei \.factory\/hooks\/settings-ausschnitt\.json fehlt/);
  });

  it("alles ok nennt auch die gültige Konfiguration factory.conf", () => {
    assert.match(lauf(projekt().p).md, /Konfiguration \.factory\/factory\.conf gültig \(Projekt factory\)/);
  });

  it("factory.conf fehlt", () => {
    const { p } = projekt();
    rmSync(join(p, ".factory/factory.conf"));
    const r = lauf(p);
    erwarteStopp(r, /Konfiguration \.factory\/factory\.conf: Die Konfiguration \.factory\/factory\.conf fehlt/);
    assert.match(r.md, /git restore --source=main -- \.factory\/factory\.conf/);
  });

  it("factory.conf ungültig: Pflichtschlüssel fehlt und ungültige Zeile", () => {
    const { p } = projekt();
    const d = join(p, ".factory/factory.conf");
    writeFileSync(d, readFileSync(d, "utf8").replace(/^go_variable=.*\n/m, "") + "kaputt\n");
    erwarteStopp(lauf(p), /Pflichtschlüssel go_variable fehlt.*keine Zeile der Form|keine Zeile der Form.*Pflichtschlüssel go_variable fehlt/);
  });

  it("Parser factory-conf.sh fehlt", () => {
    const { p } = projekt();
    rmSync(join(p, ".factory/hooks/factory-conf.sh"));
    erwarteStopp(lauf(p), /Der gemeinsame Parser \.factory\/hooks\/factory-conf\.sh fehlt/);
  });

  it("jq fehlt", () => {
    const r = lauf(projekt().p, { jq: false });
    erwarteStopp(r, /jq fehlt/);
    assert.match(r.md, /brew install jq/);
  });

  it("Abschnitt Hook-Einträge gibt keinen absoluten Pfad aus (Benutzername)", () => {
    const { p } = projekt();
    git(p, "config", "core.hooksPath", join(p, "gibt-es-nicht"));
    const abschnitt = lauf(p).md.split("## Hook-Einträge")[1];
    assert.match(abschnitt, /gibt-es-nicht/);
    assert.ok(!abschnitt.includes(w));
  });
});

describe("Zusatzprüfung des Harness einzeln gestartet", () => {
  it("Fehlermeldung statt Lauf, Exit 1, kein Bericht", () => {
    const r = spawnSync("bash", [STUECK_HARNESS], { encoding: "utf8", env: { PATH: process.env.PATH } });
    assert.equal(r.status, 1);
    assert.match(r.stderr, /wird von scripts\/preflight\.sh gestartet/);
  });
});
