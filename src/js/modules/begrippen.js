/**
 * Begrippen: zet een tooltip bij elke afkorting uit de sectie Begrippen (JSON in #begrippen),
 * in alle rijke tekst op de pagina en in de panelen. Werkt met muis, toetsenbord (Tab) en aanraken.
 */
export function initBegrippen() {
  const bron = document.getElementById('begrippen');
  if (!bron) return;
  let lijst = [];
  try { lijst = JSON.parse(bron.textContent).filter((b) => b.term && b.uitleg); } catch { return; }
  if (!lijst.length) return;

  const uitleg = new Map(lijst.map((b) => [b.term, b.uitleg]));
  const esc = (t) => t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const patroon = new RegExp(`(^|[^\\p{L}\\p{N}])(${lijst.map((b) => esc(b.term)).sort((a, b) => b.length - a.length).join('|')})(?![\\p{L}\\p{N}])`, 'gu');
  const overslaan = 'a, button, h1, h2, h3, h4, script, style, .begrip';
  let teller = 0;

  document.querySelectorAll('.rich-text, .linkrij__titel').forEach((blok) => {
    const walker = document.createTreeWalker(blok, NodeFilter.SHOW_TEXT, {
      acceptNode: (n) => (n.parentElement.closest(overslaan) ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT),
    });
    const nodes = [];
    while (walker.nextNode()) nodes.push(walker.currentNode);
    nodes.forEach((node) => {
      const tekst = node.nodeValue;
      patroon.lastIndex = 0;
      if (!patroon.test(tekst)) return;
      patroon.lastIndex = 0;
      const frag = document.createDocumentFragment();
      let vanaf = 0;
      for (const m of tekst.matchAll(patroon)) {
        const start = m.index + m[1].length;
        frag.append(tekst.slice(vanaf, start));
        const id = `begrip-${++teller}`;
        const el = document.createElement('span');
        el.className = 'begrip';
        el.tabIndex = 0;
        el.setAttribute('aria-describedby', id);
        el.textContent = m[2];
        const tip = document.createElement('span');
        tip.className = 'begrip__uitleg';
        tip.id = id;
        tip.setAttribute('role', 'tooltip');
        tip.textContent = uitleg.get(m[2]);
        el.append(tip);
        frag.append(el);
        vanaf = start + m[2].length;
      }
      frag.append(tekst.slice(vanaf));
      node.replaceWith(frag);
    });
  });

  // Aanraken: tik opent en sluit de uitleg; Esc sluit.
  document.addEventListener('click', (e) => {
    const b = e.target.closest('.begrip');
    document.querySelectorAll('.begrip.is-open').forEach((x) => x !== b && x.classList.remove('is-open'));
    if (b) b.classList.toggle('is-open');
  });
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') document.querySelectorAll('.begrip.is-open').forEach((x) => x.classList.remove('is-open'));
  });
}
