/* Animated, linked typography traced from the approved Gray Matter brain mark.
   Interaction reference: 21st.dev's Marquee Along SVG Path. Original native SVG
   implementation; no React, external libraries, or account required. */
(function () {
  'use strict';
  const figure = document.querySelector('[data-service-brain]');
  if (!figure) return;
  const svg = figure.querySelector('svg');
  const defs = svg.querySelector('[data-brain-defs]');
  const labelsGroup = svg.querySelector('[data-brain-labels]');
  const status = figure.querySelector('[data-brain-status]');
  const pauseButton = figure.querySelector('[data-brain-pause]');
  if (!defs || !labelsGroup || !pauseButton) return;

  const NS = 'http://www.w3.org/2000/svg';
  const XLINK = 'http://www.w3.org/1999/xlink';
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
  const speed = 7.5; // SVG units/second; gentle, readable movement.
  const compactScreen = window.matchMedia('(max-width: 600px)');
  const service = (label, path, full = label) => ({ label, href: '/services/' + path, full });
  const data = {
    left: [
      service('Website Design', 'business-websites', 'Website solutions'),
      service('Appointment Booking', 'apps-and-ai', 'Appointment booking'),
      service('Client Intake', 'business-websites', 'Client intake'),
      service('Payments', 'apps-and-ai', 'Payment collection'),
      service('Workflow Automation', 'workflow-automation'),
      service('Document Workflows', 'process-documentation'),
      service('AI Consulting', 'ai-consulting'),
      service('Opportunity Finder', 'business-opportunity-finder')
    ],
    right: [
      service('Private AI', 'apps-and-ai#private-ai'),
      service('Business Security', 'business-security'),
      service('Backup & Recovery', 'backup-recovery'),
      service('Remote Access', 'work-from-anywhere'),
      service('PC Protection', 'pc-performance-protection'),
      service('Technology Checkup', 'business-technology-checkup'),
      service('Cost Cleanup', 'technology-cost-cleanup'),
      service('Technology Partner', 'technology-partner')
    ],
    g: [
      service('Custom Apps', 'apps-and-ai'),
      service('Quote Requests', 'business-websites'),
      service('Follow-ups', 'workflow-automation'),
      service('Client Portals', 'apps-and-ai'),
      service('Websites', 'business-websites')
    ],
    m: [
      service('Local AI', 'apps-and-ai#private-ai'),
      service('Document Search', 'apps-and-ai#private-ai'),
      service('IT Support', 'technology-partner')
    ],
    'left-foot': [service('SEO', 'business-websites', 'Website search visibility')],
    'm-leg': [service('IT Support', 'technology-partner')],
    'right-foot': [service('Backups', 'backup-recovery')],
    'right-joint': [service('AI', 'ai-consulting', 'AI consulting')]
  };

  const mod = (n, m) => ((n % m) + m) % m;
  const create = (tag, attrs = {}) => {
    const node = document.createElementNS(NS, tag);
    Object.entries(attrs).forEach(([key, value]) => node.setAttribute(key, String(value)));
    return node;
  };
  const setStatus = (name) => {
    status.textContent = name ? 'Explore ' + name : 'Intelligence at work.';
  };
  let active = null;
  let hover = false;
  let focused = false;
  let manualPause = reduced.matches;
  let visible = true;
  let raf = null;
  let lastTime = null;
  let elapsed = 0;
  let tracks = [];

  function measuringText(value, small) {
    const t = create('text', { 'class': small ? 'brain-service-text brain-small-text' : 'brain-service-text', x: 0, y: 0, 'aria-hidden': 'true' });
    t.style.visibility = 'hidden';
    t.textContent = value;
    labelsGroup.append(t);
    const width = t.getComputedTextLength() || value.length * 4.1;
    t.remove();
    return width;
  }

  function makeLink(item, track, width, index, keyboard) {
    const link = create('a', {
      'class': 'brain-service-link', href: item.href, tabindex: keyboard ? 0 : -1,
      'aria-label': item.full, 'data-service': item.full
    });
    link.setAttributeNS(XLINK, 'xlink:href', item.href);
    const text = create('text', {
      'class': 'brain-service-text' + (track.small ? ' brain-small-text' : ''),
      'text-anchor': 'middle', 'dominant-baseline': 'central'
    });
    const tsp = create('textPath', { href: '#' + track.motionID, startOffset: 0 });
    tsp.setAttributeNS(XLINK, 'xlink:href', '#' + track.motionID);
    tsp.append(document.createTextNode(item.label));
    // Distinct, understated separators form the train and are not extra links.
    if (!track.small) {
      const dot = create('tspan', { class: 'brain-separator', 'aria-hidden': 'true' });
      dot.textContent = '  •';
      tsp.append(dot);
    }
    text.append(tsp); link.append(text); labelsGroup.append(link);
    link.addEventListener('pointerenter', () => {
      active = link; setStatus(item.full); figure.classList.add('brain-has-active');
      link.classList.add('is-active'); stopFrame();
    });
    link.addEventListener('pointerleave', () => {
      if (document.activeElement === link) return;
      link.classList.remove('is-active'); if (active === link) active = null;
      setStatus(null); figure.classList.remove('brain-has-active'); updateMotion();
    });
    link.addEventListener('focus', () => {
      active = link; focused = true; link.classList.add('is-active');
      figure.classList.add('brain-has-active'); setStatus(item.full); stopFrame();
    });
    link.addEventListener('blur', () => {
      focused = false; link.classList.remove('is-active'); if (active === link) active = null;
      setStatus(null); figure.classList.remove('brain-has-active'); updateMotion();
    });
    return { link, text, tsp, width, index, base: 0 };
  }

  function build() {
    labelsGroup.replaceChildren();
    defs.replaceChildren();
    tracks = [];
    svg.querySelectorAll('[data-brain-track]').forEach((guide) => {
      const key = guide.dataset.brainTrack;
      const list = data[key];
      if (!list?.length) return;
      const length = guide.getTotalLength();
      const closed = guide.dataset.closed === 'true';
      const small = length < 85;
      const motionID = 'gm-brain-motion-' + key;
      const d = guide.getAttribute('d');
      const motion = create('path', { id: motionID, d: closed ? d + ' ' + d.slice(d.indexOf('C')) + ' ' + d.slice(d.indexOf('C')) : d });
      defs.append(motion);
      const track = { key, closed, length, small, motionID, items: [], phase: 0 };
      const widths = list.map(item => measuringText(item.label + (small ? '' : '  •'), small));
      const total = widths.reduce((a, b) => a + b, 0);
      const gap = Math.max(small ? 3 : 5.5, (length - total) / list.length);
      const period = Math.max(length, total + gap * list.length);
      track.period = period;
      let position = gap / 2;
      list.forEach((item, i) => {
        // Both perimeter loops cover all primary services; dense inner tracks
        // are also clickable but not redundant stops in the keyboard tab order.
        const link = makeLink(item, track, widths[i], i, closed);
        link.base = position + widths[i] / 2;
        track.items.push(link);
        position += widths[i] + gap;
      });
      tracks.push(track);
    });
    figure.classList.add('is-enhanced');
    pauseButton.hidden = false;
    render();
    updateMotion();
  }

  function render() {
    tracks.forEach((t, j) => {
      t.items.forEach((item) => {
        let offset;
        if (t.small) {
          // Keep very short logo branches legible; gentle motion only if room.
          const available = Math.max(0, t.length - item.width - 4);
          offset = t.length / 2 + Math.sin(elapsed * 0.002 + j) * available * 0.25;
        } else if (t.closed) {
          // Repeat the exact closed path three times. Keeping the label on the
          // middle lap avoids a seam clipping a word as it crosses the origin.
          offset = t.length + mod(item.base + elapsed * speed / 1000 * (j % 2 ? -1 : 1), t.length);
        } else {
          offset = mod(item.base + elapsed * speed / 1000 * (j % 2 ? -1 : 1), t.period);
          const edge = Math.min(offset - item.width / 2, t.length - offset - item.width / 2);
          const opacity = Math.max(0, Math.min(1, (edge + 4) / 4));
          item.link.style.opacity = String(opacity);
          item.link.style.pointerEvents = opacity > 0.65 ? '' : 'none';
        }
        item.tsp.setAttribute('startOffset', offset.toFixed(2));
      });
    });
  }

  function shouldRun() {
    return visible && !document.hidden && !manualPause && !hover && !focused;
  }
  function frame(time) {
    if (!shouldRun()) { raf = null; lastTime = null; return; }
    if (lastTime !== null) elapsed += Math.min(time - lastTime, 50);
    lastTime = time;
    render();
    raf = requestAnimationFrame(frame);
  }
  function stopFrame() {
    if (raf !== null) cancelAnimationFrame(raf);
    raf = null; lastTime = null;
  }
  function updateMotion() {
    const paused = manualPause;
    pauseButton.setAttribute('aria-pressed', String(paused));
    pauseButton.querySelector('span').textContent = paused ? 'Play motion' : 'Pause motion';
    pauseButton.querySelector('i').className = 'fa-solid ' + (paused ? 'fa-play' : 'fa-pause');
    if (shouldRun() && raf === null) raf = requestAnimationFrame(frame);
    if (!shouldRun()) stopFrame();
  }

  svg.addEventListener('pointerenter', () => { hover = true; stopFrame(); });
  svg.addEventListener('pointerleave', () => {
    hover = false;
    if (!focused && active) { active.classList.remove('is-active'); active = null; figure.classList.remove('brain-has-active'); setStatus(null); }
    updateMotion();
  });
  pauseButton.addEventListener('click', () => { manualPause = !manualPause; updateMotion(); });
  reduced.addEventListener?.('change', (e) => { manualPause = e.matches; updateMotion(); });
  document.addEventListener('visibilitychange', updateMotion);
  if ('IntersectionObserver' in window) {
    new IntersectionObserver(entries => { visible = entries[0].isIntersecting; updateMotion(); }, { threshold: 0.02 }).observe(svg);
  }
  // On smaller screens, the static service list offers comfortably sized touch
  // targets even when narrow curves cannot fit all words at full font size.
  const list = figure.querySelector('.brain-service-list');
  if (compactScreen.matches && list) list.open = true;
  if (document.fonts?.ready) document.fonts.ready.then(build).catch(build);
  else build();
})();
