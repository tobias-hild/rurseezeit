# Adapter: alles, was nur für einen Harness gilt

Hier (und in den Modulen `claude.sh`, `pi.sh`, `opencode.sh`) dürfen Harness- und Werkzeugnamen stehen; im übrigen allgemeinen Bereich nicht (`scripts/pruefe-generisch.sh`, Wortliste `playbook/generisch-woerter.txt`).

## Regeln, Skills, Befehle und Berechtigungen je Harness
Skills im offenen Agent-Skills-Format (`SKILL.md` mit `name` und `description`; Spezifikation laut Pi-Doku https://agentskills.io/specification, 20.11.2026). Je Harness ein Modul in `playbook/adapter/` (`claude.sh`, `pi.sh`, `opencode.sh`), aufgerufen vom Rumpf `playbook/adapter/agent-run`. Die Regeldatei des Harness (bei Claude Code `CLAUDE.md`) bindet `regeln/AGENTS.basis.md` und `AGENTS.md` ein. Ausführung zuerst auf dem Laptop des Menschen: Abo nur für Claude Code, für jeden anderen Harness ein API-Schlüssel mit Ausgabenlimit.

| Thema | Claude Code | Pi | Opencode |
|---|---|---|---|
| Regeln | `CLAUDE.md` (`@AGENTS.md` wird eingelesen) | liest `AGENTS.md` und `CLAUDE.md` (Vorrang bei beiden: nicht belegt); `@`-Verweise in Regeldateien: nicht belegt | liest `AGENTS.md`, Rückfall `CLAUDE.md` nur ohne `AGENTS.md` im selben Ordner; `@`-Verweise: nicht belegt; Feld `instructions` in `opencode.json` |
| Skills (Ordner) | `.claude/skills` | `.agents/skills`, `.pi/skills`; `.claude/skills` nicht belegt | `.claude/skills`, `.agents/skills`, `.opencode/skills` |
| Skill als Befehl | `/name` | `/skill:name` | nicht belegt (Skill über Werkzeug `skill` oder `@name`); Befehle getrennt in `.opencode/commands/` |
| Nicht interaktiv | `claude -p` | `pi -p`, `pi --mode json` | `opencode run "…"` |
| Werkzeugwahl | `--allowedTools` | `--tools` | nur über `permissions` (Flag nicht belegt) |
| Arbeitsordner | aktueller Ordner | aktueller Ordner (Flag nicht belegt) | Flag für `run` nicht belegt |
| Kosten | JSON-Ausgabe (Feld `total_cost_usd`, laut Entwurf vom 20.11.2026, nicht erneut geprüft) | JSON-Ereignis `message_update` mit `usage.cost` (Einheit nicht belegt) | nicht belegt |
| Berechtigungen | Modi und Hooks | keines eingebaut | `permissions`, `deny` immer wirksam |
| Zeitlimit | `timeout` im Adapter | `timeout` im Adapter | nicht belegt; `timeout` im Adapter |

Quellen: Opencode https://opencode.ai/docs/rules/, /skills/, /commands/, /cli/, /permissions/, /providers/, /config/, /models/; Pi https://github.com/earendil-works/pi (`packages/coding-agent/docs/{configuration,skills,prompt-templates,cli,json,providers}.md`) und https://pi.dev; alle abgerufen am 20.11.2026. Alles, was oben „nicht belegt“ heißt, steht nicht in diesen Seiten und gehört in den Pilot (Fragen an den Menschen im Bericht).

Verknüpfung der Skills: `playbook/adapter/link-skills.sh` legt `.claude/skills/<name>` und `.agents/skills/<name>` als Verknüpfungen auf `skills/<name>` an. Ein eigener Ordner für Opencode ist nicht nötig, weil es beide Ordner liest.

## Lokale Einstellungsdatei der Hooks
Claude Code: `.claude/settings.local.json` (nicht versioniert, steht in `.gitignore`; Soll: `.factory/hooks/settings-ausschnitt.json`). Der Preflight (`scripts/preflight.sh`, Check „Hook-Einträge“) vergleicht sie damit.

## Namenswahl der Befehle
Hinweis zur Namenswahl: Ein Projekt-Skill ersetzt einen gleichnamigen gebündelten Befehl von Claude Code (Quelle: https://code.claude.com/docs/en/skills, 20.11.2026). Die Namen `/verify` und `/bug` sind dort belegt (https://code.claude.com/docs/en/commands, 20.11.2026); deshalb heißen die Befehle `/qa` und `/defect`, beide frei (geprüft am 20.11.2026, auch in den installierten Plugins).
