// Landing behaviour: fade-up on scroll. Nothing here is needed to read the page.
(function () {
  document.documentElement.classList.add('js');
  var still = window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;
  function ready(fn) { if (document.readyState !== 'loading') fn(); else document.addEventListener('DOMContentLoaded', fn); }
  ready(function () {
    var items = Array.prototype.slice.call(document.querySelectorAll('.reveal'));
    if (still || !('IntersectionObserver' in window)) { items.forEach(function (e) { e.classList.add('in'); }); return; }
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (e) { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } });
    }, { rootMargin: '0px 0px -8% 0px' });
    items.forEach(function (e) { io.observe(e); });
  });

  // Screenshots: a GIF with the same name as a JPG (shots/light-bible.gif beside light-bible.jpg)
  // replaces it when it exists. Readers who ask for less motion keep the still JPG.
  function useGif(el, attr) {
    var gif = el.getAttribute(attr).replace(/\.jpg$/, '.gif');
    fetch(gif, { method: 'HEAD' }).then(function (r) { if (r.ok) el.setAttribute(attr, gif); }).catch(function () {});
  }
  ready(function () {
    if (still || !window.fetch) return;
    document.querySelectorAll('.shots picture').forEach(function (pic) {
      useGif(pic.querySelector('img'), 'src');
      pic.querySelectorAll('source').forEach(function (s) { useGif(s, 'srcset'); });
    });
  });
})();
