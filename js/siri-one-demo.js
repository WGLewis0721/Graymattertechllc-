(() => {
  'use strict';
  const root = document.querySelector('.s1-stage');
  if (!root) return;
  const q = (s, el = root) => el.querySelector(s);
  const qa = (s, el = root) => Array.from(el.querySelectorAll(s));
  const dev = q('.s1-device'), screen = q('.s1-screen'), bodyEl = q('.s1-body'), wheel = q('.s1-wheel'), key = q('.s1-key');
  const crown = q('.s1-crown'), action = q('.s1-act'), side = q('.s1-side');
  const timeEl = q('.s1-time'), titleEl = q('.s1-title'), live = q('.s1-live'), listenEl = q('.s1-listen');
  const heardEl = q('.s1-heard'), stateEl = q('.s1-state'), toastEl = q('.s1-toast'), hintEl = q('.s1-hint'), playIcon = q('.s1-playing');
  const ASSETS = root.dataset.assets;
  const rm = matchMedia('(prefers-reduced-motion: reduce)');

  const FIN = { natural: 'Natural Titanium', black: 'Black Titanium', sky: 'Sky Blue', heritage: 'Heritage White' };
  const FINS = Object.keys(FIN);
  const ED = { wheel: 'Touch Wheel', touch: 'Full Touch' };
  const HINT = {
    wheel: 'Drag around the wheel to scroll. Tap the center to select, hold it to talk.',
    touch: 'Tap the screen or spin the wheel. Hold the center to talk.'
  };
  const TRACKS = [
    { t: 'Slow Tide', a: 'Demo Radio', len: 214, art: 'linear-gradient(140deg,#ff9a5c,#ff4f8b 52%,#5b4bff)' },
    { t: 'Northbound', a: 'Demo Radio', len: 187, art: 'linear-gradient(160deg,#43e3c6,#2f64d6 70%,#1b2a6b)' },
    { t: 'Low Light', a: 'Demo Radio', len: 242, art: 'radial-gradient(circle at 30% 30%,#ffd36e,#ff6a3d 55%,#4a1736)' }
  ];
  const S = { ed: 'wheel', fin: 'natural', sound: true, ride: false, lights: true, temp: 70, locked: true, garage: true, playing: false, track: 0, pos: 37, vol: 60, flash: false, asleep: false, next: 0 };
  const MSGS = [
    { from: 'Sam', text: 'Running late? I saved you a seat.', read: false },
    { from: 'Mom', text: 'Call me when you land.', read: false },
    { from: 'Front desk', text: 'Your package is at reception.', read: true }
  ];
  const ASKS = [
    { q: 'Get me a ride to the airport', kick: 'Siri · Rides', h: 'Ride to the airport', lines: ['Car arrives at 6:40 AM'], btn: 'Confirm', done: 'Ride booked. Car arrives at 6:40 AM.', fx: () => { S.ride = true; } },
    { q: 'Wake me up at 6:15', kick: 'Siri · Tomorrow', h: 'Alarm set', lines: ['6:15 AM', 'Lights off in 10 minutes'], btn: 'Done' },
    { q: 'What\u2019s on today?', kick: 'Siri · Today', h: 'Good morning', lines: ['Design review at 9:30 AM', 'Rain after 4 PM'], btn: 'Done' },
    { q: 'Turn off the downstairs lights', kick: 'Siri · Home', h: 'Lights off', lines: ['Downstairs lights are off'], btn: 'Undo', pre: () => { S.lights = false; }, done: 'Downstairs lights are back on.', fx: () => { S.lights = true; } },
    { q: 'Text Sam I\u2019m running late', kick: 'Siri · Messages', h: 'Message to Sam', lines: ['\u201cRunning 10 minutes late.\u201d'], btn: 'Send', done: 'Sent to Sam.' },
    { q: 'Play something calm', music: 0 }
  ];

  const tr = () => TRACKS[S.track];
  const fmt = s => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
  const unread = () => MSGS.filter(m => !m.read).length;
  const list = rows => `<div class="s1-list">${rows.map((r, i) =>
    `<button type="button" tabindex="-1" class="s1-row${r.go ? ' go' : ''}" data-i="${i}"><span>${r.l}</span>${r.v ? `<span class="s1-val${r.n ? ' is-new' : ''}">${r.v}</span>` : ''}</button>`).join('')}</div>`;

  const HOMECTL = [
    { l: 'Downstairs lights', v: () => (S.lights ? 'On' : 'Off'), t: () => { S.lights = !S.lights; } },
    { l: 'Thermostat', v: () => `${S.temp}\u00b0`, t: () => { S.temp = S.temp >= 74 ? 66 : S.temp + 2; } },
    { l: 'Front door', v: () => (S.locked ? 'Locked' : 'Unlocked'), t: () => { S.locked = !S.locked; } },
    { l: 'Garage', v: () => (S.garage ? 'Closed' : 'Open'), t: () => { S.garage = !S.garage; } }
  ];
  const SETTINGS = [
    { l: 'Finish', v: () => FIN[S.fin].split(' ')[0], t: () => setFinish(FINS[(FINS.indexOf(S.fin) + 1) % FINS.length]) },
    { l: 'Edition', v: () => ED[S.ed], t: () => setEdition(S.ed === 'wheel' ? 'touch' : 'wheel') },
    { l: 'Clicks', v: () => (S.sound ? 'On' : 'Off'), t: () => setSound(!S.sound) },
    { l: 'About Siri One', go: 1, t: () => push('about') }
  ];
  const HOME = [
    ['Ask Siri', 'siri', () => '<div class="s1-orb"></div><p class="s1-cap">Hold the Siri key</p>'],
    ['Now Playing', 'music', () => `<div class="s1-art" style="background:${tr().art}"></div><p class="s1-cap">${tr().t}</p>`],
    ['Messages', 'messages', () => `<p class="s1-big">${unread()}</p><p class="s1-cap">${unread() ? 'unread' : 'All read'}</p>`],
    ['Rides', 'rides', () => (S.ride ? '<p class="s1-big">6:40</p><p class="s1-cap">Airport ride</p>' : '<p class="s1-big">0</p><p class="s1-cap">No rides</p>')],
    ['Home', 'homectl', () => `<p class="s1-big">${S.temp}\u00b0</p><p class="s1-cap">Lights ${S.lights ? 'on' : 'off'}</p>`],
    ['Settings', 'settings', () => `<span class="s1-chip s1-chip--${S.fin}"></span><p class="s1-cap">${FIN[S.fin]}</p>`]
  ];

  const V = {
    home: {
      title: () => 'Siri One',
      body: () => `<div class="s1-split">${list(HOME.map(h => ({ l: h[0], go: 1 })))}<div class="s1-prev"></div></div>`,
      items: () => HOME.map(h => ({ act: () => push(h[1]) })),
      preview: i => HOME[i][2]()
    },
    siri: {
      title: () => 'Siri',
      body: () => `<div class="s1-siri"><div class="s1-ask"><div class="s1-orb"></div><div><p class="s1-h2">How can I help?</p><p class="s1-cap">Hold the Siri key to talk</p></div></div>${list(ASKS.map(a => ({ l: a.q })))}</div>`,
      items: () => ASKS.map((a, i) => ({ act: () => runAsk(i) }))
    },
    card: {
      title: () => 'Siri',
      body: f => {
        const a = ASKS[f.i];
        const lines = f.done ? [a.done] : a.lines;
        const btn = f.done || !a.done ? 'Done' : a.btn;
        return `<div class="s1-card"><div class="s1-orb"></div><div class="s1-cardtxt"><p class="s1-kick">${a.kick}</p><p class="s1-h">${f.done ? 'Done' : a.h}</p><div class="s1-box">${lines.map(l => `<p>${l}</p>`).join('')}</div><button type="button" tabindex="-1" class="s1-pill" data-i="0">${btn}</button></div></div>`;
      },
      items: () => [{ act: f => {
        const a = ASKS[f.i];
        if (a.done && !f.done) { if (a.fx) a.fx(); f.done = true; render(0); say(a.done); chime(true); }
        else pop();
      } }]
    },
    music: {
      title: () => 'Now Playing',
      body: () => {
        const t = tr();
        return `<div class="s1-np"><div class="s1-art" style="background:${t.art}"></div><div class="s1-np-txt"><p class="s1-h2">${t.t}</p><p class="s1-cap">${t.a}</p><p class="s1-cap s1-np-state">${S.playing ? 'Playing' : 'Paused'}</p></div>` +
          `<div class="s1-np-bar"><div class="s1-bar s1-np-prog"><i style="width:${(S.pos / t.len) * 100}%"></i></div><div class="s1-times"><span class="s1-el">${fmt(S.pos)}</span><span class="s1-rem">-${fmt(t.len - S.pos)}</span></div></div>` +
          `<div class="s1-np-vol"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9h4l5-4v14l-5-4H4zM16 8.5a5 5 0 0 1 0 7l-1.4-1.4a3 3 0 0 0 0-4.2z"/></svg><div class="s1-bar s1-np-volbar"><i style="width:${S.vol}%"></i></div></div></div>`;
      },
      items: () => [],
      wheel: steps => { S.vol = Math.max(0, Math.min(100, S.vol + steps * 4)); showVol(); },
      select: () => playToggle()
    },
    messages: {
      title: () => 'Messages',
      body: () => list(MSGS.map(m => ({ l: m.from, v: m.read ? '' : 'New', n: 1, go: 1 }))),
      items: () => MSGS.map((m, i) => ({ act: () => { m.read = true; push('msg', { m: i }); } }))
    },
    msg: {
      title: f => MSGS[f.m].from,
      body: f => `<div class="s1-msg"><p class="s1-kick">${MSGS[f.m].from}</p><p class="s1-bubble">${MSGS[f.m].text}</p><p class="s1-cap">Hold the Siri key to reply</p></div>`,
      items: () => []
    },
    rides: {
      title: () => 'Rides',
      body: () => (S.ride
        ? '<div class="s1-card"><div class="s1-cardtxt"><p class="s1-kick">Booked</p><p class="s1-h">Ride to the airport</p><div class="s1-box"><p>Car arrives at 6:40 AM</p></div><button type="button" tabindex="-1" class="s1-pill" data-i="0">Cancel ride</button></div></div>'
        : '<div class="s1-card"><div class="s1-cardtxt"><p class="s1-h">No rides booked</p><p class="s1-cap">Hold the Siri key and say where you\u2019re going.</p><button type="button" tabindex="-1" class="s1-pill" data-i="0">Ask Siri for a ride</button></div></div>'),
      items: () => [{ act: () => { if (S.ride) { S.ride = false; render(0); say('Ride canceled'); toast('Ride canceled'); } else runAsk(0); } }]
    },
    homectl: {
      title: () => 'Home',
      body: () => list(HOMECTL.map(x => ({ l: x.l, v: x.v() }))),
      items: () => HOMECTL.map(x => ({ act: () => { x.t(); syncVals(); say(`${x.l}, ${x.v()}`); } })),
      vals: () => HOMECTL.map(x => x.v())
    },
    settings: {
      title: () => 'Settings',
      body: () => list(SETTINGS.map(x => ({ l: x.l, v: x.v ? x.v() : '', go: x.go }))),
      items: () => SETTINGS.map(x => ({ act: () => x.t() })),
      vals: () => SETTINGS.map(x => (x.v ? x.v() : ''))
    },
    about: {
      title: () => 'About',
      body: () => '<div class="s1-about"><p class="s1-h2">Siri One</p><p>An unofficial design concept by Gray Matter. Not an Apple product.</p><p>Siri\u2019s answers in this demo are scripted, and nothing you do here leaves this page.</p></div>',
      items: () => []
    }
  };

  let stack = [{ id: 'home', sel: 0 }];
  let pane = null;
  const top = () => stack[stack.length - 1];

  function render(dir) {
    const f = top(), v = V[f.id];
    const el = document.createElement('div');
    el.className = 's1-pane';
    el.innerHTML = v.body(f);
    titleEl.textContent = v.title(f);
    const old = pane;
    pane = el;
    bodyEl.insertBefore(el, listenEl);
    if (old) {
      if (dir && !rm.matches) {
        el.classList.add(dir > 0 ? 'in-r' : 'in-l');
        old.classList.add(dir > 0 ? 'out-l' : 'out-r');
        old.addEventListener('animationend', () => old.remove(), { once: true });
        setTimeout(() => old.remove(), 450);
      } else old.remove();
    }
    f.n = v.items(f).length;
    setSel(Math.min(f.sel || 0, Math.max(0, f.n - 1)));
    if (dir) say(v.title(f) + (f.n ? `. ${label(f)}` : ''));
  }

  function label(f) {
    const el = pane && pane.querySelector(`[data-i="${f.sel}"]`);
    if (!el) return '';
    const parts = qa('span', el).map(x => x.textContent.trim()).filter(Boolean);
    return (parts.length ? parts.join(', ') : el.textContent).replace(/\s+/g, ' ').trim();
  }

  function setSel(i) {
    const f = top(), v = V[f.id];
    if (!f.n) { updAria(); return false; }
    i = Math.max(0, Math.min(f.n - 1, i));
    const changed = i !== f.sel;
    f.sel = i;
    qa('[data-i]', pane).forEach(el => el.setAttribute('aria-current', String(+el.dataset.i === i)));
    const row = pane.querySelector(`[data-i="${i}"]`), box = row && row.closest('.s1-list');
    if (box) {
      const t = row.offsetTop, b = t + row.offsetHeight;
      if (t < box.scrollTop) box.scrollTop = t;
      else if (b > box.scrollTop + box.clientHeight) box.scrollTop = b - box.clientHeight;
    }
    if (v.preview) { const p = pane.querySelector('.s1-prev'); if (p) p.innerHTML = v.preview(i); }
    updAria();
    return changed;
  }

  function updAria() {
    const f = top();
    const vol = f.id === 'music';
    wheel.setAttribute('aria-valuemin', vol ? '0' : '1');
    wheel.setAttribute('aria-valuemax', vol ? '100' : String(Math.max(1, f.n || 1)));
    wheel.setAttribute('aria-valuenow', vol ? String(S.vol) : String((f.sel || 0) + 1));
    wheel.setAttribute('aria-valuetext', vol ? `Volume ${S.vol} percent` : f.n ? `${label(f)}, ${f.sel + 1} of ${f.n}` : V[f.id].title(f));
  }

  function syncVals() {
    const f = top(), v = V[f.id];
    if (v.vals) v.vals().forEach((txt, i) => { const s = pane.querySelector(`[data-i="${i}"] .s1-val`); if (s) s.textContent = txt; });
    if (v.preview) setSel(f.sel);
    updAria();
  }

  const push = (id, d) => { stack.push(Object.assign({ id, sel: 0 }, d)); render(1); };
  const pop = () => { if (stack.length > 1) { stack.pop(); render(-1); } };
  const goHome = () => { if (stack.length > 1) { stack = [stack[0]]; render(-1); } };
  const replaceTop = (id, d) => { stack[stack.length - 1] = Object.assign({ id, sel: 0 }, d); render(1); };

  let liveT;
  function say(msg) {
    clearTimeout(liveT);
    live.textContent = '';
    liveT = setTimeout(() => { live.textContent = msg; }, 60);
  }
  let toastT;
  function toast(msg) {
    toastEl.textContent = msg;
    toastEl.classList.add('is-on');
    clearTimeout(toastT);
    toastT = setTimeout(() => toastEl.classList.remove('is-on'), 1700);
  }

  function wakeIfNeeded() {
    if (S.asleep) { sleep(false); return true; }
    if (S.flash) { flash(false); return true; }
    return false;
  }

  function scroll(steps) {
    if (L) return;
    if (wakeIfNeeded()) return;
    const f = top(), v = V[f.id];
    if (v.wheel) { v.wheel(steps, f); tick(); return; }
    if (f.n && setSel(f.sel + steps)) tick();
  }

  function select() {
    if (L) return;
    if (wakeIfNeeded()) return;
    press();
    const f = top(), v = V[f.id];
    if (v.select) { v.select(f); return; }
    const it = v.items(f)[f.sel];
    if (it && it.act) it.act(f);
  }

  function compass(k) {
    if (L) return;
    if (wakeIfNeeded()) return;
    press();
    if (k === 'menu') pop();
    else if (k === 'play') playToggle();
    else skip(k === 'next' ? 1 : -1);
  }

  function playToggle() {
    S.playing = !S.playing;
    syncMusic();
    const msg = S.playing ? `Playing ${tr().t}` : 'Paused';
    if (top().id !== 'music') toast(msg);
    say(msg);
  }

  function skip(d) {
    if (d < 0 && S.pos > 3) S.pos = 0;
    else { S.track = (S.track + d + TRACKS.length) % TRACKS.length; S.pos = 0; }
    syncMusic(true);
    if (top().id !== 'music') toast(`${d > 0 ? 'Next' : 'Previous'}: ${tr().t}`);
    say(tr().t);
  }

  function syncMusic(full) {
    playIcon.hidden = !S.playing;
    const f = top();
    if (f.id === 'music') {
      if (full) { render(0); return; }
      const t = tr();
      pane.querySelector('.s1-np-prog i').style.width = `${(S.pos / t.len) * 100}%`;
      pane.querySelector('.s1-el').textContent = fmt(S.pos);
      pane.querySelector('.s1-rem').textContent = `-${fmt(t.len - S.pos)}`;
      pane.querySelector('.s1-np-state').textContent = S.playing ? 'Playing' : 'Paused';
    } else if (f.id === 'home') setSel(f.sel);
  }

  let volT;
  function showVol() {
    const np = pane.querySelector('.s1-np');
    if (!np) return;
    np.querySelector('.s1-np-volbar i').style.width = `${S.vol}%`;
    np.classList.add('is-vol');
    clearTimeout(volT);
    volT = setTimeout(() => np.classList.remove('is-vol'), 1500);
    updAria();
  }

  function sleep(on) {
    S.asleep = on;
    if (on) { endListen(true); if (S.flash) flash(false); }
    screen.classList.toggle('is-asleep', on);
    root.classList.toggle('is-asleep', on);
    say(on ? 'Screen off' : 'Screen on');
  }

  function flash(on) {
    S.flash = on;
    screen.classList.toggle('is-flash', on);
    root.classList.toggle('is-flash', on);
    say(on ? 'Flashlight on' : 'Flashlight off');
  }

  let L = null, thinkT;
  function currentAsk() {
    const f = top();
    if (f.id === 'siri') return f.sel;
    if (f.id === 'msg' && MSGS[f.m].from === 'Sam') return 4;
    if (f.id === 'rides' && !S.ride) return 0;
    if (f.id === 'homectl') return 3;
    if (f.id === 'music') return 5;
    const i = S.next;
    S.next = (S.next + 1) % ASKS.length;
    return i;
  }

  function setListening(on) {
    screen.classList.toggle('is-listening', on);
    root.classList.toggle('is-listening', on);
    listenEl.setAttribute('aria-hidden', String(!on));
  }

  function startListen() {
    if (S.asleep) sleep(false);
    if (S.flash) flash(false);
    clearTimeout(thinkT);
    screen.classList.remove('is-thinking');
    const i = currentAsk(), txt = ASKS[i].q;
    L = { i, n: 0 };
    heardEl.textContent = '';
    stateEl.textContent = 'Listening\u2026';
    setListening(true);
    key.classList.add('is-hot');
    chime(true);
    say('Siri is listening');
    L.timer = setInterval(() => {
      if (L && L.n < txt.length) { L.n += 1; heardEl.textContent = txt.slice(0, L.n); }
    }, rm.matches ? 15 : 55);
  }

  function endListen(cancel) {
    if (!L) return;
    clearInterval(L.timer);
    key.classList.remove('is-hot');
    const i = L.i;
    L = null;
    if (cancel) { setListening(false); return; }
    finishAsk(i);
  }

  function runAsk(i) {
    clearTimeout(thinkT);
    setListening(true);
    finishAsk(i);
  }

  function finishAsk(i) {
    heardEl.textContent = `\u201c${ASKS[i].q}\u201d`;
    stateEl.textContent = 'Working on it\u2026';
    screen.classList.add('is-thinking');
    thinkT = setTimeout(() => {
      screen.classList.remove('is-thinking');
      setListening(false);
      respond(i);
    }, rm.matches ? 300 : 900);
  }

  function respond(i) {
    const a = ASKS[i];
    if (a.music != null) {
      S.track = a.music; S.pos = 0; S.playing = true;
      playIcon.hidden = false;
      if (top().id === 'music') render(0); else push('music');
      say(`Playing ${tr().t}`);
      return;
    }
    if (a.pre) a.pre();
    const d = { i, done: false };
    if (top().id === 'card') replaceTop('card', d); else push('card', d);
    say(`${a.h}. ${a.lines.join('. ')}`);
  }

  let ac = null, noise = null;
  function audio() {
    if (ac || !S.sound) return ac;
    const C = window.AudioContext || window.webkitAudioContext;
    if (!C) return null;
    try {
      if (navigator.audioSession) navigator.audioSession.type = 'ambient';
      ac = new C();
      const n = Math.floor(ac.sampleRate * 0.006);
      noise = ac.createBuffer(1, n, ac.sampleRate);
      const d = noise.getChannelData(0);
      for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 3);
    } catch (_) { ac = null; }
    return ac;
  }
  function blip(freq, gain) {
    if (!S.sound || !audio()) return;
    if (ac.state === 'suspended') ac.resume();
    const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain();
    s.buffer = noise;
    f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = 1.1;
    g.gain.value = gain;
    s.connect(f); f.connect(g); g.connect(ac.destination);
    s.start();
  }
  function chime(up) {
    if (!S.sound || !audio()) return;
    const t = ac.currentTime, o = ac.createOscillator(), g = ac.createGain();
    o.type = 'sine';
    o.frequency.setValueAtTime(up ? 660 : 990, t);
    o.frequency.exponentialRampToValueAtTime(up ? 990 : 660, t + 0.12);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(0.05, t + 0.02);
    g.gain.exponentialRampToValueAtTime(0.0001, t + 0.3);
    o.connect(g); g.connect(ac.destination);
    o.start(t); o.stop(t + 0.32);
  }
  const vib = ms => {
    const ua = navigator.userActivation;
    if (!S.sound || !navigator.vibrate || (ua && !ua.hasBeenActive)) return;
    try { navigator.vibrate(ms); } catch (_) {}
  };
  const tick = () => { blip(3600, 0.35); vib(3); };
  const press = () => { blip(1500, 0.6); vib(8); };

  function shellUrl(ed, fin, w) { return `${ASSETS}/shell-${ed}-${fin}-${w}.webp`; }
  const shells = [q('.s1-shell')];
  const b = document.createElement('img');
  b.className = 's1-shell';
  b.alt = '';
  b.width = 800; b.height = 1000;
  b.decoding = 'async';
  b.setAttribute('aria-hidden', 'true');
  b.sizes = shells[0].sizes;
  shells[0].after(b);
  shells.push(b);
  let cur = 0, swapN = 0;
  async function swapShell() {
    const n = ++swapN, next = shells[1 - cur], prev = shells[cur];
    next.srcset = `${shellUrl(S.ed, S.fin, 480)} 480w, ${shellUrl(S.ed, S.fin, 800)} 800w`;
    next.src = shellUrl(S.ed, S.fin, 800);
    try { await next.decode(); } catch (_) {}
    if (n !== swapN) return;
    next.alt = `Siri One concept, ${ED[S.ed]} edition in ${FIN[S.fin]}`;
    next.removeAttribute('aria-hidden');
    prev.alt = '';
    prev.setAttribute('aria-hidden', 'true');
    next.classList.add('is-on');
    prev.classList.remove('is-on');
    cur = 1 - cur;
  }
  let warmed = false;
  function warm() {
    if (warmed) return;
    warmed = true;
    const w = dev.clientWidth * (window.devicePixelRatio || 1) > 520 ? 800 : 480;
    Object.keys(ED).forEach(ed => FINS.forEach(fin => { const i = new Image(); i.src = shellUrl(ed, fin, w); }));
  }

  function setEdition(ed) {
    if (S.ed === ed) return;
    S.ed = ed;
    root.dataset.edition = ed;
    qa('input[name="s1-ed"]').forEach(i => { i.checked = i.value === ed; });
    hintEl.textContent = HINT[ed];
    swapShell();
    render(0);
    setTimeout(() => setSel(top().sel), 600);
    say(`${ED[ed]} edition`);
  }
  function setFinish(fin) {
    if (S.fin === fin) return;
    S.fin = fin;
    root.dataset.finish = fin;
    qa('input[name="s1-fin"]').forEach(i => { i.checked = i.value === fin; });
    swapShell();
    syncVals();
    say(FIN[fin]);
  }
  function setSound(on) {
    S.sound = on;
    const c = q('.s1-snd input');
    if (c) c.checked = on;
    syncVals();
    if (on) press();
  }

  qa('input[name="s1-ed"]').forEach(i => i.addEventListener('change', () => i.checked && setEdition(i.value)));
  qa('input[name="s1-fin"]').forEach(i => i.addEventListener('change', () => i.checked && setFinish(i.value)));
  const snd = q('.s1-snd input');
  if (snd) snd.addEventListener('change', () => setSound(snd.checked));

  const STEP = Math.PI / 9;
  let drag = null, lastUp = 0;
  const setPa = a => wheel.style.setProperty('--pa', `${(a * 180) / Math.PI + 90}deg`);
  wheel.addEventListener('pointerdown', e => {
    if (e.button !== 0) return;
    const r = wheel.getBoundingClientRect(), cx = r.left + r.width / 2, cy = r.top + r.height / 2;
    if (Math.hypot(e.clientX - cx, e.clientY - cy) > r.width / 2) return;
    e.preventDefault();
    try { wheel.setPointerCapture(e.pointerId); } catch (_) {}
    const a = Math.atan2(e.clientY - cy, e.clientX - cx);
    drag = { id: e.pointerId, cx, cy, a, acc: 0, tot: 0 };
    setPa(a);
    wheel.classList.add('is-touch');
    warm();
  });
  wheel.addEventListener('pointermove', e => {
    if (!drag || e.pointerId !== drag.id) return;
    const a = Math.atan2(e.clientY - drag.cy, e.clientX - drag.cx);
    let da = a - drag.a;
    if (da > Math.PI) da -= 2 * Math.PI; else if (da < -Math.PI) da += 2 * Math.PI;
    drag.a = a; drag.acc += da; drag.tot += Math.abs(da);
    setPa(a);
    while (Math.abs(drag.acc) >= STEP) { const s = Math.sign(drag.acc); drag.acc -= s * STEP; scroll(s); }
  });
  const wheelUp = e => {
    if (!drag || e.pointerId !== drag.id) return;
    const d = drag;
    drag = null;
    wheel.classList.remove('is-touch');
    lastUp = performance.now();
    if (e.type === 'pointercancel' || d.tot > 0.2) return;
    const deg = (d.a * 180) / Math.PI;
    compass(deg > -135 && deg <= -45 ? 'menu' : deg > -45 && deg <= 45 ? 'next' : deg > 45 && deg <= 135 ? 'play' : 'prev');
  };
  wheel.addEventListener('pointerup', wheelUp);
  wheel.addEventListener('pointercancel', wheelUp);

  let wAcc = 0;
  const onWheel = e => {
    e.preventDefault();
    wAcc += e.deltaMode === 1 ? e.deltaY * 16 : e.deltaY;
    while (Math.abs(wAcc) >= 40) { const s = Math.sign(wAcc); wAcc -= s * 40; scroll(s); }
  };
  wheel.addEventListener('wheel', onWheel, { passive: false });
  crown.addEventListener('wheel', onWheel, { passive: false });

  wheel.addEventListener('keydown', e => {
    const k = e.key;
    const s = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1, PageDown: 4, PageUp: -4 }[k];
    if (s) { e.preventDefault(); scroll(s); return; }
    if (k === 'Home' || k === 'End') {
      e.preventDefault();
      const f = top();
      if (f.n && setSel(k === 'Home' ? 0 : f.n - 1)) tick();
      return;
    }
    if (k === 'Enter' || k === ' ') { e.preventDefault(); if (!e.repeat) select(); }
  });

  qa('.s1-cmp').forEach(btn => btn.addEventListener('click', () => {
    if (performance.now() - lastUp < 500) return;
    compass(btn.dataset.k);
  }));

  let hold = null;
  function keyDown() {
    if (hold) return;
    warm();
    key.classList.add('is-down');
    hold = { long: false };
    hold.t = setTimeout(() => { if (hold) { hold.long = true; startListen(); } }, 380);
  }
  function keyUp(cancel) {
    if (!hold) return;
    clearTimeout(hold.t);
    key.classList.remove('is-down');
    const h = hold;
    hold = null;
    if (h.long) endListen(cancel);
    else if (!cancel) select();
  }
  key.addEventListener('pointerdown', e => {
    if (e.button !== 0) return;
    e.preventDefault();
    try { key.setPointerCapture(e.pointerId); } catch (_) {}
    keyDown();
  });
  key.addEventListener('pointerup', () => keyUp(false));
  key.addEventListener('pointercancel', () => keyUp(true));
  key.addEventListener('keydown', e => {
    if (e.key !== ' ' && e.key !== 'Enter') return;
    e.preventDefault();
    if (!e.repeat) keyDown();
  });
  key.addEventListener('keyup', e => {
    if (e.key !== ' ' && e.key !== 'Enter') return;
    e.preventDefault();
    keyUp(false);
  });
  key.addEventListener('blur', () => keyUp(true));
  key.addEventListener('click', e => e.preventDefault());

  let cDrag = null;
  crown.addEventListener('pointerdown', e => {
    if (e.button !== 0) return;
    e.preventDefault();
    try { crown.setPointerCapture(e.pointerId); } catch (_) {}
    crown.classList.add('is-press');
    cDrag = { id: e.pointerId, y: e.clientY, acc: 0, moved: false };
  });
  crown.addEventListener('pointermove', e => {
    if (!cDrag || e.pointerId !== cDrag.id) return;
    cDrag.acc += e.clientY - cDrag.y;
    cDrag.y = e.clientY;
    while (Math.abs(cDrag.acc) >= 12) { const s = Math.sign(cDrag.acc); cDrag.acc -= s * 12; cDrag.moved = true; scroll(s); }
  });
  const crownUp = e => {
    if (!cDrag || e.pointerId !== cDrag.id) return;
    const moved = cDrag.moved;
    cDrag = null;
    crown.classList.remove('is-press');
    lastUp = performance.now();
    if (e.type === 'pointerup' && !moved) crownPress();
  };
  crown.addEventListener('pointerup', crownUp);
  crown.addEventListener('pointercancel', crownUp);
  crown.addEventListener('click', e => { if (e.detail === 0 && performance.now() - lastUp > 500) crownPress(); });
  function crownPress() {
    if (wakeIfNeeded()) return;
    press();
    if (L) endListen(true);
    goHome();
  }

  action.addEventListener('click', () => { press(); if (S.asleep) sleep(false); flash(!S.flash); });
  side.addEventListener('click', () => { press(); sleep(!S.asleep); });

  bodyEl.addEventListener('click', e => {
    const el = e.target.closest('[data-i]');
    if (!el || !pane.contains(el)) return;
    if (S.ed !== 'touch') return;
    setSel(+el.dataset.i);
    select();
  });
  screen.addEventListener('click', () => {
    if (S.ed !== 'wheel' || S.asleep || S.flash || L) return;
    toast('Use the wheel. Full Touch adds a touchscreen.');
  });

  dev.addEventListener('keydown', e => {
    if (e.key === 'Escape') { e.preventDefault(); if (L) { keyUp(true); endListen(true); } else compass('menu'); }
  });
  dev.addEventListener('contextmenu', e => e.preventDefault());
  root.addEventListener('pointerenter', warm, { once: true });
  root.addEventListener('focusin', warm, { once: true });

  const clockFmt = new Intl.DateTimeFormat([], { hour: 'numeric', minute: '2-digit' });
  function updClock() {
    timeEl.textContent = clockFmt.formatToParts(new Date()).filter(p => p.type !== 'dayPeriod').map(p => p.value).join('').trim();
  }
  let visible = false;
  if ('IntersectionObserver' in window) {
    new IntersectionObserver(es => { visible = es[0].isIntersecting; root.classList.toggle('is-off', !visible); }).observe(root);
  } else visible = true;
  setInterval(() => {
    if (!visible || document.hidden) return;
    updClock();
    if (!S.playing) return;
    S.pos += 1;
    if (S.pos >= tr().len) { S.track = (S.track + 1) % TRACKS.length; S.pos = 0; syncMusic(true); }
    else syncMusic();
  }, 1000);

  qa('.s1-pane', bodyEl).forEach(p => p.remove());
  hintEl.textContent = HINT[S.ed];
  updClock();
  render(0);
  root.classList.add('is-ready');
})();
