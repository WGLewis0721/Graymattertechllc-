// Shared drawing helpers for the Detail Caddy storyboards: plain SVG, no dependencies.
// Person: feet at (0,0), head near (0,-470). Car: ground line at y=0, rear at x=0.

const POSES = {
  stand: {
    head: [0, -470],
    shL: [-58, -400], elL: [-84, -300], hL: [-90, -226],
    shR: [58, -400], elR: [84, -300], hR: [90, -226],
    hipL: [-28, -240], knL: [-32, -122], fL: [-34, -6],
    hipR: [28, -240], knR: [32, -122], fR: [34, -6]
  },
  reach: {
    head: [0, -470],
    shL: [-58, -400], elL: [-84, -300], hL: [-90, -226],
    shR: [58, -400], elR: [138, -386], hR: [214, -392],
    hipL: [-28, -240], knL: [-40, -122], fL: [-44, -6],
    hipR: [28, -240], knR: [40, -122], fR: [48, -6]
  },
  phone: {
    head: [0, -470],
    shL: [-58, -400], elL: [-84, -300], hL: [-90, -226],
    shR: [58, -400], elR: [106, -330], hR: [70, -362],
    hipL: [-28, -240], knL: [-32, -122], fL: [-34, -6],
    hipR: [28, -240], knR: [32, -122], fR: [34, -6]
  },
  walk: {
    head: [0, -470],
    shL: [-58, -400], elL: [-96, -332], hL: [-118, -274],
    shR: [58, -400], elR: [96, -332], hR: [118, -274],
    hipL: [-28, -240], knL: [-62, -122], fL: [-82, -6],
    hipR: [28, -240], knR: [62, -122], fR: [86, -6]
  }
};

// o: { pose, x, y, s, skin, shirt, pants, shoe, hands, cap, look }
// look: -1 eyes left (looking back over a shoulder), 0 forward.
function person(o) {
  const P = POSES[o.pose || 'stand'];
  const skin = o.skin || '#b97c52';
  const shirt = o.shirt || '#3d6f8f';
  const pants = o.pants || '#2a2d33';
  const shoe = o.shoe || '#15161a';
  const hands = o.hands || skin;
  const look = o.look || 0;
  const line = (pts, w, c) =>
    `<polyline points="${pts.map(p => p.join(',')).join(' ')}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
  const torso = [P.shL, P.shR, [P.hipR[0] + 6, P.hipR[1]], [P.hipL[0] - 6, P.hipL[1]]];
  const [hx, hy] = P.head;
  let s = '';
  s += line([P.hipL, P.knL, P.fL], 46, pants);
  s += line([P.hipR, P.knR, P.fR], 46, pants);
  s += `<ellipse cx="${P.fL[0] - 8}" cy="${P.fL[1] + 2}" rx="34" ry="13" fill="${shoe}"/>`;
  s += `<ellipse cx="${P.fR[0] + 8}" cy="${P.fR[1] + 2}" rx="34" ry="13" fill="${shoe}"/>`;
  s += `<polygon points="${torso.map(p => p.join(',')).join(' ')}" fill="${shirt}" stroke="${shirt}" stroke-width="34" stroke-linejoin="round"/>`;
  s += line([P.shL, P.elL, P.hL], 34, shirt);
  s += line([P.shR, P.elR, P.hR], 34, shirt);
  s += `<circle cx="${P.hL[0]}" cy="${P.hL[1]}" r="21" fill="${hands}"/>`;
  s += `<circle cx="${P.hR[0]}" cy="${P.hR[1]}" r="21" fill="${hands}"/>`;
  s += `<circle cx="${hx}" cy="${hy}" r="44" fill="${skin}"/>`;
  if (o.cap) {
    s += `<path d="M${hx - 48} ${hy - 6} Q${hx} ${hy - 100} ${hx + 48} ${hy - 6} Z" fill="${o.cap}"/>`;
    s += `<rect x="${hx + 8}" y="${hy - 12}" width="58" height="12" rx="6" fill="${o.cap}"/>`;
  }
  s += `<circle cx="${hx - 15 + look * 10}" cy="${hy - 4}" r="5" fill="#1b1a1f"/>`;
  s += `<circle cx="${hx + 15 + look * 10}" cy="${hy - 4}" r="5" fill="#1b1a1f"/>`;
  return `<g transform="translate(${o.x || 0},${o.y || 0}) scale(${o.s || 1})">${s}</g>`;
}

// Side view of a sedan. o: { x, y, s, color, shine }
function car(o) {
  const c = o.color || '#2c4a63';
  let s = `<path d="M0 -120 L0 -200 Q4 -250 50 -262 L170 -282 Q250 -370 380 -378 L520 -378 Q600 -372 650 -312 L712 -282 Q752 -266 758 -226 L758 -120 Z" fill="${c}"/>`;
  s += `<path d="M250 -282 Q320 -350 392 -354 L522 -354 Q580 -350 612 -296 Z" fill="#9fbccd"/>`;
  s += `<line x1="430" y1="-290" x2="430" y2="-130" stroke="rgba(0,0,0,.3)" stroke-width="4"/>`;
  s += `<rect x="455" y="-236" width="44" height="12" rx="6" fill="#d7dbe0"/>`;
  if (o.shine) {
    s += `<path d="M60 -200 L300 -262 L318 -250 L72 -188 Z" fill="rgba(255,255,255,.4)"/>`;
    s += `<path d="M420 -330 L660 -300 L652 -288 L414 -316 Z" fill="rgba(255,255,255,.4)"/>`;
  }
  s += `<circle cx="150" cy="-70" r="70" fill="#15161a"/><circle cx="150" cy="-70" r="30" fill="#9aa0a6"/>`;
  s += `<circle cx="620" cy="-70" r="70" fill="#15161a"/><circle cx="620" cy="-70" r="30" fill="#9aa0a6"/>`;
  return `<g transform="translate(${o.x || 0},${o.y || 0}) scale(${o.s || 1})">${s}</g>`;
}

// Bucket with handle. Bottom sits on y=0. o: { x, y, s }
function bucket(o) {
  return `<g transform="translate(${o.x || 0},${o.y || 0}) scale(${o.s || 1})">
    <path d="M10 -10 Q60 -95 110 -10" fill="none" stroke="#2a2d33" stroke-width="10"/>
    <path d="M0 0 L120 0 L100 -120 L20 -120 Z" fill="#2f6f9c"/>
    <rect x="14" y="-94" width="92" height="8" fill="#23567a"/>
  </g>`;
}

// A car door, flat on the wall or filling the frame. o: { x, y, s, color }
function doorPanel(o) {
  const c = o.color || '#2a2e38';
  return `<g transform="translate(${o.x || 0},${o.y || 0}) scale(${o.s || 1})">
    <path d="M60 60 Q60 0 150 -6 L840 -6 Q940 6 950 120 L960 1400 Q960 1490 870 1494 L150 1494 Q60 1486 60 1400 Z" fill="${c}"/>
    <path d="M130 120 Q132 60 190 54 L760 54 Q835 62 842 125 L842 360 L130 360 Z" fill="#0b0c10" opacity=".85"/>
    <ellipse cx="40" cy="190" rx="46" ry="30" fill="#1e2026"/>
    <rect x="760" y="700" width="120" height="28" rx="14" fill="#0b0c10"/>
  </g>`;
}

// Sky, sun and ground for outdoor scenes. kind: 'sunset' or 'dusk'. uid: unique per SVG.
function backdrop(kind, uid) {
  const dusk = kind === 'dusk';
  const c = dusk ? ['#2e2238', '#6b4a5c', '#b98a80'] : ['#e88d57', '#f6bd82', '#fbe3bd'];
  return `<defs><linearGradient id="sky${uid}" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="${c[0]}"/><stop offset=".62" stop-color="${c[1]}"/><stop offset="1" stop-color="${c[2]}"/>
    </linearGradient></defs>
    <rect width="1080" height="1920" fill="url(#sky${uid})"/>
    <circle cx="820" cy="1180" r="150" fill="${dusk ? '#ffd6a0' : '#ffe2b0'}" opacity="${dusk ? 0.3 : 0.75}"/>
    <rect y="1480" width="1080" height="440" fill="#4a3f38"/>
    <rect y="1480" width="1080" height="10" fill="#6b5a4f"/>`;
}

// Swirl marks, drawn in an 860 x 1200 box. Wrap in a transform to place them.
const SWIRL = [
  'M90 220 C250 150 360 300 520 220 S760 250 800 160',
  'M60 420 C200 360 330 470 470 400 S720 430 820 350',
  'M120 610 C260 560 380 680 540 610 S760 640 820 560',
  'M50 800 C200 740 340 860 500 790 S740 820 830 740',
  'M110 990 C240 930 390 1050 560 980 S760 1010 820 940',
  'M70 1120 C210 1080 330 1160 480 1110 S720 1130 800 1080',
  'M160 300 C280 260 330 360 420 320 S620 300 700 380',
  'M200 520 C300 480 400 560 520 500 S700 520 760 470',
  'M90 700 C190 660 300 740 430 690 S650 700 740 660',
  'M150 900 C260 850 360 930 490 880 S700 900 780 860'
];
function swirlGroup() {
  return `<g fill="none" stroke="rgba(255,255,255,.22)" stroke-width="2.6" stroke-linecap="round">${SWIRL.map(d => `<path d="${d}"/>`).join('')}</g>`;
}
