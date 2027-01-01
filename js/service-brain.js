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
  const service = (label, path, full = label) => ({ label, href: '/services/' + path, full });
  const data = {
    left: [
      service('Websites', 'business-websites', 'Website solutions'),
      service('Bookings', 'apps-and-ai', 'Appointment booking'),
      service('Client Intake', 'business-websites', 'Client intake'),
      service('Payments', 'apps-and-ai', 'Payment collection'),
      service('Automation', 'workflow-automation', 'Workflow automation'),
      service('Paperwork', 'process-documentation', 'Document workflows'),
      service('AI Consulting', 'ai-consulting'),
      service('Quotes', 'business-websites', 'Quote requests'),
      service('Prospects', 'business-opportunity-finder', 'Business opportunity finder')
    ],
    right: [
      service('Private AI', 'apps-and-ai#private-ai'),
      service('Security', 'business-security', 'Business security'),
      service('Backups', 'backup-recovery', 'Backup and recovery'),
      service('Remote Access', 'work-from-anywhere'),
      service('PC Protection', 'pc-performance-protection'),
      service('Local AI', 'apps-and-ai#private-ai'),
      service('Tech Checkup', 'business-technology-checkup', 'Business technology checkup'),
      service('Cost Cleanup', 'technology-cost-cleanup'),
      service('IT Partner', 'technology-partner', 'Technology partner')
    ],
    g: [
      service('Custom Apps', 'apps-and-ai'),
      service('Quotes', 'business-websites', 'Quote requests'),
      service('Follow-ups', 'workflow-automation'),
      service('Client Portals', 'apps-and-ai'),
      service('Sites', 'business-websites', 'Websites')
    ],
    m: [
      service('Local AI', 'apps-and-ai#private-ai'),
      service('Document Search', 'apps-and-ai#private-ai'),
      service('IT Support', 'technology-partner')
    ],
    'left-foot': [service('SEO', 'business-websites', 'Website search visibility')],
    'm-leg': [service('IT Help', 'technology-partner', 'IT Support')],
    'right-foot': [service('Backup', 'backup-recovery', 'Backup and recovery')],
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

  function reversePath(d) {
    const values = (d.match(/-?\d+(?:\.\d+)?/g) || []).map(Number);
    const parts = [];
    let current = values.slice(0, 2);
    for (let i = 2; i < values.length; i += 6) {
      const end = values.slice(i + 4, i + 6);
      parts.push([current, values.slice(i, i + 2), values.slice(i + 2, i + 4), end]);
      current = end;
    }
    return 'M' + current.join(' ') + parts.reverse().map(v => ' C' + [...v[2], ...v[1], ...v[0]].join(' ')).join('');
  }
  function repeatedPath(d) { return d + ' ' + d.slice(d.indexOf('C')) + ' ' + d.slice(d.indexOf('C')); }
  function setPath(textPath, id) {
    if (textPath.getAttribute('href') === '#' + id) return;
    textPath.setAttribute('href', '#' + id);
    textPath.setAttributeNS(XLINK, 'xlink:href', '#' + id);
  }

  function measuringText(value, small) {
    const t = create('text', { 'class': small ? 'brain-service-text brain-small-text' : 'brain-service-text', x: 0, y: 0, 'aria-hidden': 'true' });
    t.style.visibility = 'hidden';
    t.textContent = value;
    labelsGroup.append(t);
    const width = t.getComputedTextLength() || value.length * (small ? 5 : 5.6);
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
    const dot = track.small ? null : create('circle', { class: 'brain-separator-dot', r: 1.1, 'aria-hidden': 'true', 'pointer-events': 'none' });
    if (dot) labelsGroup.append(dot);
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
    return { link, text, tsp, dot, width, index, base: 0, gapAfter: 0 };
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
      const reversedID = motionID + '-reverse';
      const reversed = reversePath(d);
      defs.append(create('path', { id: motionID, d: closed ? repeatedPath(d) : d }));
      defs.append(create('path', { id: reversedID, d: closed ? repeatedPath(reversed) : reversed }));
      const widths = list.map(item => measuringText(item.label, small));
      const total = widths.reduce((a, b) => a + b, 0);
      // Genuine arc-length layout. Short service names and independent dots
      // leave at least 9 SVG units between words, including the loop seam.
      const minGap = small ? 4 : 9;
      const scale = total + minGap * list.length > length
        ? Math.min(1, Math.max(0.65, (length - minGap * list.length) / total)) : 1;
      const scaled = widths.map(w => w * scale);
      const gap = Math.max(minGap, (length - scaled.reduce((a,b)=>a+b,0)) / list.length);
      const track = { key, closed, length, small, motionID, reversedID, guide, items: [], phase: 0, gap, scale };
      track.period = closed ? length : Math.max(length, scaled.reduce((a,b)=>a+b,0) + gap * list.length);
      let position = gap / 2;
      list.forEach((item, i) => {
        // Both perimeter loops cover all primary services; dense inner tracks
        // are also clickable but not redundant stops in the keyboard tab order.
        const link = makeLink(item, track, scaled[i], i, closed);
        if (scale < 1) link.text.style.setProperty('--brain-font-scale', scale.toFixed(3));
        link.base = position + scaled[i] / 2;
        link.gapAfter = gap;
        track.items.push(link);
        position += scaled[i] + gap;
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
        let center;
        let opacity = 1;
        if (t.small) {
          const available = Math.max(0, t.length - item.width - 4);
          center = t.length / 2 + Math.sin(elapsed * 0.002 + j) * available * 0.25;
        } else {
          center = mod(item.base + elapsed * speed / 1000 * (j % 2 ? -1 : 1), t.period);
          if (!t.closed) {
            const edge = Math.min(center - item.width / 2, t.length - center - item.width / 2);
            opacity = Math.max(0, Math.min(1, (edge + 8) / 8));
            item.link.style.opacity = String(opacity);
            item.link.style.pointerEvents = opacity > 0.65 ? '' : 'none';
          }
        }

        // Keep words facing a readable direction even on the top, bottom and
        // vertical portions of the exact traced outline.
        const clamp = (v) => Math.max(0, Math.min(t.length, v));
        const at = (v) => t.guide.getPointAtLength(t.closed ? mod(v,t.length) : clamp(v));
        const p1 = at(center - 6), p2 = at(center + 6);
        const dx = p2.x - p1.x, dy = p2.y - p1.y;
        const reverse = dx < -1.25 || (Math.abs(dx) <= 1.25 && dy < 0);
        setPath(item.tsp, reverse ? t.reversedID : t.motionID);
        const logicalOffset = reverse ? t.length - center : center;
        const offset = t.closed ? t.length + mod(logicalOffset,t.length) : logicalOffset;
        item.tsp.setAttribute('startOffset', offset.toFixed(2));
        if (item.dot) {
          const dotCenter = t.closed ? mod(center + item.width/2 + item.gapAfter/2, t.length) : center + item.width/2 + item.gapAfter/2;
          const d = at(dotCenter);
          item.dot.setAttribute('cx',d.x.toFixed(2));
          item.dot.setAttribute('cy',d.y.toFixed(2));
          item.dot.style.opacity = t.closed || dotCenter <= t.length ? '1' : '0';
        }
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
  if (document.fonts?.ready) document.fonts.ready.then(build).catch(build);
  else build();
})();
