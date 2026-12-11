// Wartet nach dem Vorbereiten eines /qa-Schritts auf den „bereit“-Zustand, bevor Bild, axe und
// Tastaturprüfung laufen (Variante A: zentral in lauf.mjs statt je Hilfe).
// „Bereit“ heißt: kein sichtbarer Ladeindikator (Selektor aus der Projektkonfiguration),
// Netzwerk ruhig (best effort, Fehler abgefangen) und — falls übergeben — ein Merkmal (Selektor)
// sichtbar. Wird die maximale Wartezeit überschritten, bricht die Prüfung ab und meldet das als eigenen
// Befund, statt ein Spinner-Bild still als Erfolg zu werten.

/** Reine Entscheidung (ohne Browser, testbar): ist der Zustand bereit? */
export function istBereit({ ladeindikatorSichtbar, merkmalErfuellt = true }) {
  return !ladeindikatorSichtbar && merkmalErfuellt;
}

async function istSichtbar(page, selektor) {
  if (!selektor) return true;
  try {
    const loc = page.locator(selektor).first();
    return await loc.isVisible();
  } catch {
    return false;
  }
}

/**
 * @param page       Browser-Seite (oder Attrappe mit .locator().isVisible(), .waitForLoadState(), .waitForTimeout())
 * @param opts       { merkmal?: Selektor, maxWartezeitMs?, pollMs?, beruhigungspauseMs?, selektor? (Ladeindikator) } – maxWartezeitMs, pollMs, beruhigungspauseMs, selektor sind Pflicht
 * @returns          { bereit: true } oder { bereit: false, grund: "nicht fertig geladen nach Xs" }
 */
export async function wartenAufBereit(page, opts = {}) {
  const {
    merkmal,
    maxWartezeitMs,
    pollMs,
    beruhigungspauseMs,
    selektor,
  } = opts;
  // Konfiguration kommt vom Projekt, kein stiller Standard.
  for (const [name, wert] of Object.entries({ maxWartezeitMs, pollMs, beruhigungspauseMs, selektor })) {
    if (wert === undefined || wert === null || wert === "") throw new Error(`Konfiguration fehlt: ${name} (Pflichtparameter von wartenAufBereit)`);
  }
  const start = Date.now();

  // Netzwerk ruhig: best effort, Fehler (z. B. weiterhin aktive Polling-Requests) werden abgefangen.
  await page.waitForLoadState?.("networkidle", { timeout: maxWartezeitMs }).catch(() => {});

  while (true) {
    const ladeindikatorSichtbar = await istSichtbar(page, selektor);
    const merkmalErfuellt = merkmal ? await istSichtbar(page, merkmal) : true;
    if (istBereit({ ladeindikatorSichtbar, merkmalErfuellt })) {
      await page.waitForTimeout(beruhigungspauseMs);
      return { bereit: true };
    }
    if (Date.now() - start >= maxWartezeitMs) {
      return { bereit: false, grund: `nicht fertig geladen nach ${Math.round(maxWartezeitMs / 1000)} s` };
    }
    await page.waitForTimeout(Math.min(pollMs, maxWartezeitMs - (Date.now() - start)) || 0);
  }
}
