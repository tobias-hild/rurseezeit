# Prüfliste: generische Dateien enthalten nichts Projektspezifisches

Gilt für `playbook/` und `skills/`. Automatisch: `scripts/pruefe-generisch.sh` (Wortliste im Skript; Fund = Fehler). Von Hand zusätzlich:

- [ ] Keine Produkt-, Firmen- oder Domainnamen des Projekts.
- [ ] Keine Fachbegriffe des Geschäftsfelds (Branche, Dokumentarten, Preismodelle, Steuersätze).
- [ ] Keine Namen von Diensten, die nur dieses Projekt nutzt; Dienste nur als Platzhalter (`<Backend>`, `<Hosting>`).
- [ ] Keine festen Pfade des Projekts (`src/pages/…`); stattdessen „laut Projektprofil“.
- [ ] Keine Zahlen, Limits, Deploy-IDs, Issue-Nummern des Projekts; Beispiele mit `<repo>#<N>`.
- [ ] Alles Projektspezifische steht im Projektprofil (`.factory/projekt.md`) und wird dort referenziert.
- [ ] Ein Umzug in ein Template-Repo bräuchte nur Kopieren (keine Textänderung).
- [ ] Skill-Frontmatter nur `name` und `description` (Agent-Skills-Format), keine Felder eines einzelnen Harness.
- [ ] Neue Wörter der Wortliste im Skript ergänzt, wenn bei der Prüfung etwas durchgerutscht ist.
