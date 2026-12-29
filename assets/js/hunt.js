(() => {
  const hunt = document.querySelector('.hunt');
  const toggle = hunt.querySelector('.hunt-toggle');
  const panel = hunt.querySelector('#hunt-panel');
  const slots = hunt.querySelector('.hunt-slots');
  const label = document.currentScript.dataset.label;
  const key = 'robot-hunt-v1';
  const spots = {
    'pioneer-wave': '.hero',
    'pioneer-sleep': '.era li:first-child',
    'gardener-wink': 'footer nav',
    'gardener-cheer': '.grid .card:nth-child(2)',
    'chef-neutral': '.trailer h2',
    'chef-wink': '#faq .last-question'
  };

  let saved = [];
  try {
    saved = JSON.parse(localStorage.getItem(key));
  } catch { /* Storage may be blocked. */ }

  const robots = Object.entries(spots).map(([pose, selector], index) => {
    const host = document.querySelector(selector);
    host.classList.add('hunt-spot');
    const sprite = new Image();
    sprite.src = '/assets/img/hunt/' + pose + '.png';
    sprite.alt = '';
    sprite.className = 'hunt-sprite ' + pose;
    slots.append(sprite);

    const target = document.createElement('button');
    target.type = 'button';
    target.className = 'hunt-target ' + pose;
    target.setAttribute('aria-label', label + ' ' + (index + 1));
    target.append(sprite.cloneNode());
    host.append(target);
    target.disabled = Array.isArray(saved) && saved.includes(pose);
    target.addEventListener('click', () => {
      target.disabled = true;
      render();
      save();
    });
    return { pose, sprite, target };
  });

  function save() {
    const found = robots.filter(robot => robot.target.disabled);
    try {
      localStorage.setItem(key, JSON.stringify(found.map(robot => robot.pose)));
    } catch { /* Keep playing in memory. */ }
  }

  function expand(open) {
    toggle.setAttribute('aria-expanded', open);
    panel.hidden = !open;
  }

  function render() {
    let count = 0;
    for (const { sprite, target } of robots) {
      sprite.classList.toggle('found', target.disabled);
      if (target.disabled) count++;
    }
    const complete = count === robots.length;
    hunt.querySelector('.hunt-count').textContent = count + '/' + robots.length;
    hunt.querySelector('.hunt-title').hidden = complete;
    hunt.querySelector('.hunt-done').hidden = !complete;
    hunt.querySelector('.hunt-reward').hidden = !complete;
    if (complete) expand(true);
  }

  toggle.addEventListener('click', () => expand(panel.hidden));
  hunt.querySelector('.hunt-reward button').addEventListener('click', () => {
    for (const { target } of robots) target.disabled = false;
    render();
    save();
    toggle.focus();
  });

  expand(!matchMedia('(max-width: 760px)').matches);
  render();
  hunt.hidden = false;
})();
