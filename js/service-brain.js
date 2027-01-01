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
  const motionPreference = figure.querySelector('[data-brain-motion]');
  const motionOption = figure.querySelector('[data-brain-motion-option]');
  if (!defs || !labelsGroup || !motionPreference || !motionOption) return;

  const NS = 'http://www.w3.org/2000/svg';
  const XLINK = 'http://www.w3.org/1999/xlink';
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
  const speed = 7.5; // SVG units/second; gentle, readable movement.
  const service = (label, path, full = label) => ({ label, href: '/services/' + path, full });
  const data = {
    left: [
      service('Websites', 'business-websites', 'Website solutions'),
      service('Bookings', 'apps-and-ai', 'Appointment booking'),
      service('Intake', 'business-websites', 'Client intake'),
      service('Payments', 'apps-and-ai', 'Payment collection'),
      service('Automation', 'workflow-automation', 'Workflow automation'),
      service('Paperwork', 'process-documentation', 'Document workflows'),
      service('AI Advice', 'ai-consulting', 'AI consulting'),
      service('Quotes', 'business-websites', 'Quote requests'),
      service('Leads', 'business-opportunity-finder', 'Business opportunity finder')
    ],
    right: [
      service('Private AI', 'apps-and-ai#private-ai'),
      service('Security', 'business-security', 'Business security'),
      service('Backups', 'backup-recovery', 'Backup and recovery'),
      service('Remote IT', 'work-from-anywhere', 'Remote access'),
      service('PC Health', 'pc-performance-protection', 'PC performance protection'),
      service('Local AI', 'apps-and-ai#private-ai'),
      service('Checkup', 'business-technology-checkup', 'Business technology checkup'),
      service('Cost Savings', 'technology-cost-cleanup', 'Technology cost cleanup'),
      service('IT Partner', 'technology-partner', 'Technology partner')
    ],
    g: [
      service('Apps', 'apps-and-ai', 'Custom apps'),
      service('Quotes', 'business-websites', 'Quote requests'),
      service('Follow-up', 'workflow-automation', 'Follow-ups'),
      service('Portals', 'apps-and-ai', 'Client portals'),
      service('Sites', 'business-websites', 'Websites')
    ],
    m: [
      service('Local AI', 'apps-and-ai#private-ai'),
      service('Docs', 'apps-and-ai#private-ai', 'Document search'),
      service('Support', 'technology-partner', 'IT support')
    ],
    'left-foot': [service('SEO', 'business-websites', 'Website search visibility')],
    'm-leg': [service('IT Help', 'technology-partner', 'IT support')],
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

  const clamp = (value, min, max) => Math.max(min, Math.min(max, value));
  const textClass = (track) => 'brain-service-text' +
    (track.small ? ' brain-small-text' : track.monogram ? ' brain-monogram-text' : '');
  function measuringText(value, track) {
    const t = create('text', { 'class': textClass(track), x: 0, y: 0, 'aria-hidden': 'true' });
    t.style.visibility = 'hidden';
    t.textContent = value;
    labelsGroup.append(t);
    const width = t.getComputedTextLength() || value.length * 7;
    t.remove();
    return width;
  }

  function makeLink(item, track, width, index, keyboard) {
    const link = create('a', {
      'class': 'brain-service-link', href: item.href, tabindex: keyboard ? 0 : -1,
      'aria-label': item.full, 'data-service': item.full
    });
    link.setAttributeNS(XLINK, 'xlink:href', item.href);
    // Each word owns a generously sized local baseline derived from the
    // original logo's moving center and tangent. This keeps every glyph
    // intact on the tight turns and avoids truncating words at track ends.
    const baselineID = 'gm-word-' + track.key + '-' + index;
    const baseline = create('path', { id: baselineID, d: 'M0 0 L1 0' });
    defs.append(baseline);
    const text = create('text', {
      'class': textClass(track), 'text-anchor': 'middle', 'dominant-baseline': 'central'
    });
    const tsp = create('textPath', { href: '#' + baselineID, startOffset: '50%' });
    tsp.setAttributeNS(XLINK, 'xlink:href', '#' + baselineID);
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
    return { link, text, tsp, baseline, dot, width, index, base: 0, gapAfter: 0, reverse: null, turn: null };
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
      const monogram = !closed;
      const widths = list.map(item => measuringText(item.label, { small, monogram }));
      const total = widths.reduce((a, b) => a + b, 0);
      // Reserve each word's full width including 10% letter spacing and
      // space for the enlarged hover state. Short labels keep the shape legible.
      const minGap = small ? 5 : 11;
      const scale = total + minGap * list.length > length
        ? Math.min(1, Math.max(0.65, (length - minGap * list.length) / total)) : 1;
      const scaled = widths.map(w => w * scale);
      const gap = Math.max(minGap, (length - scaled.reduce((a,b)=>a+b,0)) / list.length);
      const track = { key, closed, length, small, monogram, guide, items: [], gap, scale };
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
    motionOption.hidden = false;
    render();
    updateMotion();
  }

  function curveLabel(track, item, center) {
    const at = v => track.guide.getPointAtLength(track.closed ? mod(v,track.length) : clamp(v,0,track.length));
    const p = at(center);
    // Average the tangent over a small neighborhood to avoid jagged turns.
    const sample = Math.min(16, Math.max(7, item.width * .24));
    const before = at(center - sample), after = at(center + sample);
    const dx = after.x - before.x, dy = after.y - before.y;
    const norm = Math.hypot(dx,dy) || 1;
    const tx = dx/norm, ty = dy/norm;
    if (item.reverse === null) item.reverse = tx < -.05 || (Math.abs(tx) < .05 && ty < 0);
    // Maintain direction on verticals using hysteresis. Turn the baseline
    // only when fully faded, rather than visibly flipping 180 degrees.
    const wantsReverse = item.reverse ? tx < .38 : tx < -.38;
    if (item.turn === null && wantsReverse !== item.reverse) {
      item.turn = { start: elapsed, next: wantsReverse };
    }
    let turnOpacity = 1;
    if (item.turn !== null) {
      const phase = clamp((elapsed - item.turn.start) / 500, 0, 1);
      if (phase >= .5) item.reverse = item.turn.next;
      turnOpacity = Math.abs(1 - 2*phase);
      if (phase >= 1) item.turn = null;
    }
    const direction = item.reverse ? -1 : 1;
    const ux = tx * direction, uy = ty * direction;
    const nx = -uy, ny = ux;
    // Unclipped whole-word baseline; cap curvature so glyphs never fold
    // into one another even when the original mark has an almost 90° corner.
    const span = Math.max(14, item.width * .72 + 7);
    const localBend = ((before.x + after.x)/2 - p.x)*nx + ((before.y + after.y)/2 - p.y)*ny;
    const bend = clamp(localBend * (span/sample)**2, -span*.18, span*.18);
    const xy = (x,y) => x.toFixed(2)+' '+y.toFixed(2);
    item.baseline.setAttribute('d',
      'M'+xy(p.x-ux*span+nx*bend,p.y-uy*span+ny*bend)+
      ' Q'+xy(p.x-nx*bend,p.y-ny*bend)+' '+
      xy(p.x+ux*span+nx*bend,p.y+uy*span+ny*bend));
    const isActive = active === item.link || document.activeElement === item.link;
    const halfWidth = item.width * (isActive ? .575 : .5) + 1.5;
    const halfHeight = (track.small ? 10.6 : track.monogram ? 12.1 : 11.4) * track.scale * .54
      + Math.abs(bend) * (halfWidth/span)**2 + 1;
    return { turnOpacity, x:p.x, y:p.y, ux, uy, nx, ny, halfWidth, halfHeight, isActive };
  }

  // The guide paths deliberately meet at junctions. Keep complete words,
  // never let them pile on top of each other: smoothly dim the lower-priority
  // label as its oriented envelope meets a neighboring label.
  function overlapDepth(a,b) {
    const dx = b.x-a.x, dy = b.y-a.y;
    let depth = Infinity;
    for (const [x,y] of [[a.ux,a.uy],[a.nx,a.ny],[b.ux,b.uy],[b.nx,b.ny]]) {
      const radius = q => q.halfWidth*Math.abs(x*q.ux+y*q.uy)+q.halfHeight*Math.abs(x*q.nx+y*q.ny);
      const overlap = radius(a)+radius(b)-Math.abs(dx*x+dy*y);
      if (overlap <= 0) return 0;
      depth = Math.min(depth,overlap);
    }
    return depth;
  }

  function render() {
    const layout = [];
    tracks.forEach((t, j) => {
      const at = v => t.guide.getPointAtLength(t.closed ? mod(v,t.length) : clamp(v,0,t.length));
      t.items.forEach((item) => {
        let center;
        let opacity = 1;
        if (t.small) {
          const available = Math.max(0, t.length - item.width - 4);
          center = t.length / 2 + Math.sin(elapsed * 0.0014 + j) * available * 0.22;
        } else {
          center = mod(item.base + elapsed * speed / 1000 * (j % 2 ? -1 : 1), t.period);
          if (!t.closed) {
            // Entire words leave the invisible guides before fading.
            const edge = Math.min(center - item.width/2, t.length - center - item.width/2);
            opacity = clamp(edge/5,0,1);
          }
        }
        const envelope = curveLabel(t,item,center);
        opacity *= envelope.turnOpacity;
        if (envelope.isActive) opacity = 1;
        layout.push({ ...envelope, item, opacity, priority: envelope.isActive ? 4 : t.small ? 1 : t.monogram ? 3 : 2 });
        if (item.dot) {
          const dotCenter = t.closed ? mod(center + item.width/2 + item.gapAfter/2, t.length) : center + item.width/2 + item.gapAfter/2;
          const d = at(dotCenter);
          item.dot.setAttribute('cx',d.x.toFixed(2));
          item.dot.setAttribute('cy',d.y.toFixed(2));
          item.dot.style.opacity = t.closed || dotCenter <= t.length ? '1' : '0';
        }
      });
    });
    layout.sort((a,b) => b.priority-a.priority);
    for (let i=0;i<layout.length;i++) {
      const a=layout[i];
      if (a.opacity < .25) continue;
      for (let j=i+1;j<layout.length;j++) {
        const b=layout[j];
        if (b.isActive || b.opacity < .05) continue;
        const depth=overlapDepth(a,b);
        if (depth > 0) b.opacity *= clamp(1-depth/5,0,1);
      }
    }
    layout.forEach(({item,opacity}) => {
      item.link.style.opacity=opacity.toFixed(3);
      item.link.style.pointerEvents=opacity>.65 ? '' : 'none';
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
    motionPreference.checked = !manualPause;
    if (shouldRun() && raf === null) raf = requestAnimationFrame(frame);
    if (!shouldRun()) stopFrame();
  }

  svg.addEventListener('pointerenter', () => { hover = true; stopFrame(); });
  svg.addEventListener('pointerleave', () => {
    hover = false;
    if (!focused && active) { active.classList.remove('is-active'); active = null; figure.classList.remove('brain-has-active'); setStatus(null); }
    updateMotion();
  });
  motionPreference.addEventListener('change', () => { manualPause = !motionPreference.checked; updateMotion(); });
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
