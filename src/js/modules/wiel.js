/**
 * Het wiel (Figma Redesign V0.5) staat op een vast vlak van 1806 x 842 px en past altijd in één keer in beeld:
 * het vlak schaalt mee met de schermhoogte (onder de navbar) en de schermbreedte.
 * Op mobiel (<= 760 px) staan de kaarten als lijst onder een kleine ring en wordt er niet geschaald.
 */
const VLAK = { b: 1806, h: 842 };

export function initWiel() {
  const wiel = document.querySelector('.wiel');
  if (!wiel) return;
  const hero = wiel.closest('.hero');
  const nav = document.querySelector('.nav');

  const schaal = () => {
    if (innerWidth <= 760) { wiel.style.removeProperty('--z'); hero.style.minHeight = ''; return; }
    const hoogte = innerHeight - (nav ? nav.offsetHeight : 0);
    const marge = Math.max(24, Math.min(64, hoogte * 0.05));
    const z = Math.min((hoogte - 2 * marge) / VLAK.h, (innerWidth - 48) / VLAK.b, 1);
    wiel.style.setProperty('--z', z.toFixed(4));
    hero.style.minHeight = `${hoogte}px`;
  };

  let frame;
  addEventListener('resize', () => { cancelAnimationFrame(frame); frame = requestAnimationFrame(schaal); });
  schaal();
}
