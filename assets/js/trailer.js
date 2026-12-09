const trailer = document.querySelector('.trailer-play');

trailer.addEventListener('click', (event) => {
  if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
  event.preventDefault();

  const player = document.createElement('iframe');
  player.title = trailer.getAttribute('aria-label');
  player.allow = 'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share';
  player.allowFullscreen = true;
  player.src = trailer.dataset.embed;
  trailer.replaceWith(player);
  player.focus();
});
