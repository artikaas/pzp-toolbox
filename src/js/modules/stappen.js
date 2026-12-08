/**
 * Elke stap vult op desktop precies het scherm onder de navbar: klik je op een stap in het wiel,
 * dan staat die stap in zijn geheel in beeld en loopt hij niet onder de rand door.
 * Past een stap niet, dan schalen alle stappen evenveel mee (CSS zoom, net als het wiel), niet verder dan MIN.
 * Op lage schermen (tot 860 px hoog) is de witruimte in de stap al kleiner (app.css).
 * Op tablet en mobiel (<= 1024 px) lopen de stappen gewoon onder elkaar door.
 */
const MIN = 0.68;
const MARGE = 24;

export function initStappen() {
  const stappen = document.querySelector('.stappen');
  if (!stappen) return;
  const nav = document.querySelector('.nav');
  const root = document.documentElement;
  const desktop = matchMedia('(min-width: 1025px)');

  const hoogste = () => Math.max(...[...stappen.querySelectorAll(':scope > .stap')].map((stap) =>
    [...stap.children].reduce((som, el) => som + el.getBoundingClientRect().height, 0)));

  const schaal = () => {
    if (!desktop.matches) {
      stappen.style.removeProperty('--sz');
      root.style.removeProperty('--navh');
      root.style.scrollPaddingTop = '';
      return;
    }
    const navh = nav ? nav.offsetHeight : 0;
    root.style.setProperty('--navh', `${navh}px`);
    root.style.scrollPaddingTop = `${navh}px`;
    const ruimte = innerHeight - navh - 2 * MARGE;
    // Een kleinere stap krijgt ook relatief bredere tekst en wordt dus extra lager: zoek de grootste schaal die past.
    stappen.style.setProperty('--sz', '1');
    if (hoogste() <= ruimte) return;
    let laag = MIN, hoog = 1;
    for (let i = 0; i < 7; i++) {
      const z = (laag + hoog) / 2;
      stappen.style.setProperty('--sz', z.toFixed(4));
      if (hoogste() <= ruimte) laag = z; else hoog = z;
    }
    stappen.style.setProperty('--sz', laag.toFixed(4));
  };

  let frame;
  const later = () => { cancelAnimationFrame(frame); frame = requestAnimationFrame(schaal); };
  addEventListener('resize', later);
  desktop.addEventListener('change', later);
  document.fonts?.ready.then(later);
  schaal();
}
