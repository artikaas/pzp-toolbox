/**
 * Video's: een klik op een videokaart ([data-video]) opent de speler in een eigen dialoog boven het paneel.
 * Pas dan laadt de iframe (youtube-nocookie.com of Vimeo met dnt=1); bij sluiten verdwijnt hij weer,
 * zodat de video stopt. Sluiten: knop Terug, Esc of klik naast de speler.
 */
export function initVideos() {
  // Voorbeeldbeeld niet te laden (offline, video verwijderd)? Dan alleen de kleurvlak met de afspeelknop.
  document.querySelectorAll('.videokaart__beeld img').forEach((img) => {
    const weg = () => img.remove();
    if (img.complete && !img.naturalWidth) weg();
    else img.addEventListener('error', weg, { once: true });
  });

  let speler = null;

  const maak = () => {
    const d = document.createElement('dialog');
    d.className = 'videospeler';
    d.setAttribute('aria-labelledby', 'videospeler-titel');
    d.innerHTML = `
      <div class="videospeler__kop">
        <p class="videospeler__titel" id="videospeler-titel"></p>
        <button class="knop-terug" type="button" data-sluit-video>
          <svg class="size-4 rotate-180" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M5 12h14M13 6l6 6-6 6" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>
          <span>Terug</span>
        </button>
      </div>
      <div class="videospeler__beeld"></div>
      <p class="videospeler__bron"></p>`;
    d.addEventListener('close', () => { d.querySelector('.videospeler__beeld').replaceChildren(); });
    d.addEventListener('click', (e) => {
      if (e.target === d || e.target.closest('[data-sluit-video]')) {
        e.stopPropagation();
        d.close();
      }
    });
    document.body.append(d);
    return d;
  };

  document.addEventListener('click', (e) => {
    const kaart = e.target.closest('[data-video]');
    if (!kaart) return;
    e.preventDefault();
    speler ??= maak();
    const titel = kaart.dataset.titel || 'Video';
    const iframe = document.createElement('iframe');
    iframe.src = kaart.dataset.video;
    iframe.title = titel;
    iframe.allow = 'autoplay; fullscreen; picture-in-picture; encrypted-media';
    iframe.allowFullscreen = true;
    iframe.referrerPolicy = 'strict-origin-when-cross-origin';
    speler.querySelector('.videospeler__titel').textContent = titel;
    speler.querySelector('.videospeler__bron').textContent = `Video via ${kaart.dataset.bron || 'een externe dienst'}`;
    speler.querySelector('.videospeler__beeld').replaceChildren(iframe);
    speler.showModal();
  });
}
