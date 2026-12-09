/**
 * Lastige woorden: in rijke tekst markeert de redactie een woord of afkorting met de stijl 'Lastig woord'
 * (CKEditor, <span class="lastig">). Staat dat woord in de sectie Begrippen met een uitleg (JSON in #begrippen),
 * dan krijgt het een stippellijn en een tooltip rechtsonder. Zonder uitleg blijft het gewone tekst, zodat er nooit
 * een stippellijn staat zonder tooltip. Werkt met muis, toetsenbord (Tab) en aanraken.
 */
const sleutel = (t) => t.normalize('NFC').replace(/\s+/g, ' ').trim().toLowerCase();

export function initBegrippen() {
  const woorden = document.querySelectorAll('.lastig');
  if (!woorden.length) return;

  let lijst = [];
  try { lijst = JSON.parse(document.getElementById('begrippen')?.textContent ?? '[]'); } catch { lijst = []; }
  const uitleg = new Map(lijst.filter((b) => b.term && b.uitleg).map((b) => [sleutel(b.term), b.uitleg]));

  let teller = 0;
  woorden.forEach((el) => {
    const tekst = uitleg.get(sleutel(el.textContent));
    if (!tekst || el.closest('a, button')) return;
    const id = `begrip-${++teller}`;
    el.classList.add('begrip');
    el.tabIndex = 0;
    el.setAttribute('aria-describedby', id);
    const tip = document.createElement('span');
    tip.className = 'begrip__uitleg';
    tip.id = id;
    tip.setAttribute('role', 'tooltip');
    tip.textContent = tekst;
    el.append(tip);
  });

  // Tooltip staat rechtsonder het woord; is daar te weinig ruimte, dan klapt hij naar links.
  const plaats = (b) => {
    const r = b.getBoundingClientRect();
    b.classList.toggle('begrip--links', r.left + r.width / 2 + 280 > document.documentElement.clientWidth - 12);
  };
  document.addEventListener('pointerover', (e) => { const b = e.target.closest?.('.begrip'); if (b) plaats(b); });
  document.addEventListener('focusin', (e) => { const b = e.target.closest?.('.begrip'); if (b) plaats(b); });

  // Aanraken: tik opent en sluit de uitleg; Esc sluit.
  document.addEventListener('click', (e) => {
    const b = e.target.closest('.begrip');
    document.querySelectorAll('.begrip.is-open').forEach((x) => x !== b && x.classList.remove('is-open'));
    if (b) { plaats(b); b.classList.toggle('is-open'); }
  });
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') document.querySelectorAll('.begrip.is-open').forEach((x) => x.classList.remove('is-open'));
  });
}
