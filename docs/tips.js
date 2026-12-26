// Quick explainers: point at a marked word, tap it, or reach it with Tab.
{
  const box = document.getElementById('tip');
  let word = null;

  const show = (w) => {
    const text = document.getElementById('tip-' + w.dataset.tip);
    if (!text || w === word) return;
    hide();
    word = w;
    box.replaceChildren(text.content.cloneNode(true));
    box.hidden = false;
    w.setAttribute('aria-describedby', 'tip');
    place();
  };

  const hide = () => {
    if (word) word.removeAttribute('aria-describedby');
    word = null;
    box.hidden = true;
  };

  // Above the word if there is room, otherwise below it
  const place = () => {
    if (!word) return;
    const w = word.getBoundingClientRect();
    const room = document.documentElement.clientWidth - box.offsetWidth - 12;
    box.style.left = Math.max(12, Math.min(w.left, room)) + 'px';
    const above = w.top - box.offsetHeight - 6;
    box.style.top = (above > 70 ? above : w.bottom + 6) + 'px';
  };

  for (const w of document.querySelectorAll('.tip')) {
    w.addEventListener('pointerenter', (e) => { if (e.pointerType === 'mouse') show(w); });
    w.addEventListener('pointerleave', (e) => {
      if (e.pointerType === 'mouse' && !box.contains(e.relatedTarget)) hide();
    });
    w.addEventListener('focus', () => show(w));
    w.addEventListener('blur', hide);
    w.addEventListener('click', () => show(w));
  }
  box.addEventListener('pointerleave', hide);
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') hide(); });
  document.addEventListener('click', (e) => { if (!e.target.closest('.tip, #tip')) hide(); });
  addEventListener('scroll', place, { passive: true });
  addEventListener('resize', place);
  box.addEventListener('load', place, true);
}
