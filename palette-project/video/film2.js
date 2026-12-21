/* ───────────────────────────────────────────────────────────────────────────
   PALETTE — "THE BRIDGE"   90 s · 24 fps · Three.js procedural film
   Everything is a pure function of time: setFrame(f) -> JPEG data URL.
   No video, no stock, no AI frames: geometry, PBR materials, light, post.
   ─────────────────────────────────────────────────────────────────────────── */
import * as THREE from 'three';
import {EffectComposer} from 'three/addons/postprocessing/EffectComposer.js';
import {RenderPass} from 'three/addons/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'three/addons/postprocessing/UnrealBloomPass.js';
import {ShaderPass} from 'three/addons/postprocessing/ShaderPass.js';
import {OutputPass} from 'three/addons/postprocessing/OutputPass.js';
import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {TexturePass} from 'three/addons/postprocessing/TexturePass.js';
import {FullScreenQuad} from 'three/addons/postprocessing/Pass.js';
import {HDRLoader} from 'three/addons/loaders/HDRLoader.js';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {MarchingCubes} from 'three/addons/objects/MarchingCubes.js';

const Q = new URLSearchParams(location.search);
const W = +Q.get('w') || 1920, H = Math.round(W * 9 / 16), FPS = 24, DUR = 90;
const S = W / 1920;                                   // overlay scale

/* ── math ─────────────────────────────────────────────────────────────── */
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const sm = x => { x = clamp(x); return x * x * (3 - 2 * x); };
const sm5 = x => { x = clamp(x); return x * x * x * (x * (x * 6 - 15) + 10); };
const lerp = (a, b, t) => a + (b - a) * t;
const rngf = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const hash = (x, y) => { const h = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return h - Math.floor(h); };
const vnoise = (x, y) => { const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf); return lerp(lerp(hash(xi, yi), hash(xi + 1, yi), u), lerp(hash(xi, yi + 1), hash(xi + 1, yi + 1), u), v); };
const fbm = (x, y, o = 5) => { let a = .5, s = 0; for (let i = 0; i < o; i++) { s += a * vnoise(x, y); x = x * 2 + 17; y = y * 2 + 3; a *= .5; } return s; };
const easeOut = x => 1 - Math.pow(1 - clamp(x), 3);
const elastic = x => { x = clamp(x); return x === 0 || x === 1 ? x : Math.pow(2, -9 * x) * Math.sin((x * 10 - .75) * (2 * Math.PI / 3)) + 1; };
const V3 = (x, y, z) => new THREE.Vector3(x, y, z);

const PAL = ['#2F5BEA', '#E8567C', '#3FD6A3', '#B5651D', '#E8B04B'];
const NAMES = ['Ledgerly', 'Mailwise', 'Chatterbox', 'Taskline', 'Briefcase', 'Pixelwright', 'Clipboard', 'Formfill', 'Pipelane', 'Docsmith', 'Boardroom', 'Datebook', 'Invoicely', 'Stackwise', 'Notewell', 'Cloudcart', 'Heatmap', 'Signoff', 'Queuebot', 'Metriq', 'Helpdesk', 'Linkloop', 'Syncbox', 'Parcelly'];
const PRICE = [49, 29, 19, 24, 15, 36, 12, 29, 59, 18, 35, 9, 25, 49, 12, 79, 99, 59, 79, 45, 89, 19, 22, 29];
const TOTAL = PRICE.reduce((a, b) => a + b, 0);       // the ticker counts real sum of the 24 prices

/* ── fonts (local woff2, no network) ──────────────────────────────────── */
const F = '/node_modules/@fontsource/';
const fonts = [
  ['Cormorant', `${F}cormorant-garamond/files/cormorant-garamond-latin-600-normal.woff2`, '600', 'normal'],
  ['Cormorant', `${F}cormorant-garamond/files/cormorant-garamond-latin-600-italic.woff2`, '600', 'italic'],
  ['Cormorant', `${F}cormorant-garamond/files/cormorant-garamond-latin-700-normal.woff2`, '700', 'normal'],
  ['Instr', `${F}instrument-sans/files/instrument-sans-latin-500-normal.woff2`, '500', 'normal'],
  ['Instr', `${F}instrument-sans/files/instrument-sans-latin-600-normal.woff2`, '600', 'normal'],
  ['Mono', `${F}jetbrains-mono/files/jetbrains-mono-latin-500-normal.woff2`, '500', 'normal'],
];
await Promise.all(fonts.map(async ([n, u, w, st]) => { const f = new FontFace(n, `url(${u})`, {weight: w, style: st}); await f.load(); document.fonts.add(f); }));

/* ── v2 assets: AI plates (Magnific), CC0 HDRIs (Poly Haven via three.js repo), scanned head (CC-BY) ── */
const A = {};
const loadImg = u => new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = () => rej(new Error('img ' + u)); i.src = u; });
const TL = new THREE.TextureLoader();
await Promise.all([
  ...['cave', 'studio', 'palette', 'garden', 'atelier', 'night', 'loft', 'masterpiece', 'pano'].map(async n => { A[n] = await loadImg(`/assets/plates/${n}.jpg`); }),
  ...[['hdrWarm', 'venice_sunset_1k'], ['hdrSun', 'blouberg_sunrise_2_1k'], ['hdrNight', 'moonless_golf_1k']].map(async ([k, f]) => { const h = await new HDRLoader().loadAsync(`/assets/hdr/${f}.hdr`); h.mapping = THREE.EquirectangularReflectionMapping; A[k] = h; }),
  (async () => { A.head = await new GLTFLoader().loadAsync('/assets/head/LeePerrySmith.glb'); })(),
  (async () => { A.headCol = await TL.loadAsync('/assets/head/Map-COL.jpg'); A.headCol.colorSpace = THREE.SRGBColorSpace; A.headCol.flipY = false; A.headNrm = await TL.loadAsync('/assets/head/Infinite-Level_02_Tangent_SmoothUV.jpg'); A.headNrm.flipY = false; })(),
]);

/* ── renderer / composer ──────────────────────────────────────────────── */
const renderer = new THREE.WebGLRenderer({antialias: true, preserveDrawingBuffer: true, powerPreference: 'high-performance'});
renderer.setPixelRatio(1); renderer.setSize(W, H);
renderer.toneMapping = THREE.ACESFilmicToneMapping;
document.body.appendChild(renderer.domElement);

const scene = new THREE.Scene();
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
const camera = new THREE.PerspectiveCamera(35, W / H, .05, 300);

const composer = new EffectComposer(renderer);
composer.setPixelRatio(1); composer.setSize(W, H);
const texPass = new TexturePass(null); composer.addPass(texPass);
const bloom = new UnrealBloomPass(new THREE.Vector2(W, H), .5, .7, .82);
composer.addPass(bloom);
composer.addPass(new OutputPass());
const finalPass = new ShaderPass({
  uniforms: {tDiffuse: {value: null}, seed: {value: 0}, fade: {value: 0}, flash: {value: 0}, bars: {value: 0}, ca: {value: .35}, grain: {value: .05}, vig: {value: .55}, streak: {value: 1}, dist: {value: .035}, weave: {value: new THREE.Vector2()}, res: {value: new THREE.Vector2(W, H)}},
  vertexShader: `varying vec2 vUv;void main(){vUv=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
  fragmentShader: `uniform sampler2D tDiffuse;uniform float seed,fade,flash,bars,ca,grain,vig,streak,dist;uniform vec2 res,weave;varying vec2 vUv;
  float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233))+seed*1.37)*43758.5453);}
  vec3 S(vec2 u){return texture2D(tDiffuse,u).rgb;}
  void main(){
    vec2 c=vUv-.5;float r2=dot(c,c);vec2 uv=.5+c*(1.+dist*r2)/(1.+dist*.25)+weave;   // barrel + gate weave
    float d=length(c);vec2 off=c*ca*d*d*.04;
    vec3 col=vec3(S(uv+off).r,S(uv).g,S(uv-off).b);
    vec3 hal=S(uv+vec2(.0015,0.))+S(uv-vec2(.0015,0.));col+=max(hal*.5-.78,0.)*vec3(.55,.18,.05);      // halation
    vec3 st=vec3(0.);for(int i=-14;i<=14;i++){float fi=float(i);vec3 s=S(uv+vec2(fi*.0045,0.));st+=max(s-.8,0.)*(1.-abs(fi)/15.);}
    col+=st*vec3(.3,.5,1.)*.065*streak;                                                                    // anamorphic streak
    float l=dot(col,vec3(.2126,.7152,.0722));
    col+=(1.-l)*vec3(-.006,.004,.018)+l*vec3(.02,.008,-.015);                                               // split tone
    col=col*.975+.008;                                                                                     // film black lift
    col*=1.-vig*smoothstep(.22,.9,d*1.3);
    float g=h(floor(vUv*res*.75))-.5;col+=g*grain*(1.-.5*l);
    col=mix(col,vec3(1.),flash);col*=1.-fade;
    if(vUv.y<bars||vUv.y>1.-bars)col=vec3(0.);
    gl_FragColor=vec4(col,1.);}`
});
composer.addPass(finalPass);

/* ── helpers ──────────────────────────────────────────────────────────── */
const cvs = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };
const ctex = c => { const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; };
const glowSprite = (() => { const c = cvs(64, 64), g = c.getContext('2d'), r = g.createRadialGradient(32, 32, 0, 32, 32, 32); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(.35, 'rgba(255,255,255,.45)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 64, 64); return new THREE.CanvasTexture(c); })();

function makeDust(n, box, color, size, seed, opacity = .8) {
  const r = rngf(seed), base = new Float32Array(n * 3), ph = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { base[i * 3] = (r() - .5) * box[0]; base[i * 3 + 1] = (r() - .5) * box[1]; base[i * 3 + 2] = (r() - .5) * box[2]; ph[i * 3] = r() * 6.28; ph[i * 3 + 1] = r() * 6.28; ph[i * 3 + 2] = .3 + r(); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(base), 3));
  const p = new THREE.Points(g, new THREE.PointsMaterial({map: glowSprite, color, size, transparent: true, opacity, depthWrite: false, blending: THREE.AdditiveBlending, sizeAttenuation: true}));
  p.userData = {base, ph, box}; p.frustumCulled = false; return p;
}
function updDust(p, t, drift = [0, .05, 0]) {
  const {base, ph, box} = p.userData, a = p.geometry.attributes.position.array;
  for (let i = 0; i < a.length; i += 3) {
    const k = ph[i + 2];
    a[i] = base[i] + Math.sin(t * .3 * k + ph[i]) * .25 + drift[0] * t;
    a[i + 1] = base[i + 1] + Math.cos(t * .25 * k + ph[i + 1]) * .2 + drift[1] * t;
    a[i + 2] = base[i + 2] + Math.sin(t * .2 * k + ph[i + 1]) * .2 + drift[2] * t;
    for (let j = 0; j < 3; j++) { const b = box[j]; a[i + j] = ((a[i + j] + b / 2) % b + b) % b - b / 2; }
  }
  p.geometry.attributes.position.needsUpdate = true;
}
const shaftMat = c => new THREE.ShaderMaterial({
  transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending,
  uniforms: {col: {value: new THREE.Color(c)}, k: {value: .16}},
  vertexShader: `varying vec2 vUv;varying vec3 vN,vV;void main(){vUv=uv;vec4 mv=modelViewMatrix*vec4(position,1.);vN=normalize(normalMatrix*normal);vV=normalize(-mv.xyz);gl_Position=projectionMatrix*mv;}`,
  fragmentShader: `uniform vec3 col;uniform float k;varying vec2 vUv;varying vec3 vN,vV;void main(){float f=pow(abs(dot(vN,vV)),1.6);float a=pow(1.-vUv.y,1.4)*f*k;gl_FragColor=vec4(col*a,a);}`
});

/* ── procedural textures ──────────────────────────────────────────────── */
function woodTex() {
  const c = cvs(1024, 512), g = c.getContext('2d'), r = rngf(7);
  const gr = g.createLinearGradient(0, 0, 0, 512); gr.addColorStop(0, '#8a5a2b'); gr.addColorStop(1, '#6a3f1c'); g.fillStyle = gr; g.fillRect(0, 0, 1024, 512);
  for (let i = 0; i < 320; i++) {
    const y = r() * 512; g.strokeStyle = `rgba(${30 + r() * 40 | 0},${14 + r() * 20 | 0},6,${.05 + r() * .16})`; g.lineWidth = .5 + r() * 2.6; g.beginPath(); g.moveTo(0, y);
    for (let x = 0; x <= 1024; x += 24) g.lineTo(x, y + Math.sin(x * .01 + i) * 4 + fbm(x * .008, i * .3) * 14); g.stroke();
  }
  const t = ctex(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}
function rockTex() {
  const N = 1024, c = cvs(N, N), g = c.getContext('2d'), im = g.createImageData(N, N);
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const n = fbm(x * .006, y * .006, 4) * .55 + fbm(x * .03, y * .03, 3) * .3 + vnoise(x * .15, y * .15) * .15, v = 22 + Math.pow(n, 1.35) * 330, i = (y * N + x) * 4;
    im.data[i] = v * 1.02; im.data[i + 1] = v * .8; im.data[i + 2] = v * .62; im.data[i + 3] = 255;
  }
  g.putImageData(im, 0, 0); const t = ctex(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}
function handTex() {                                   // spray-stencil ochre handprint
  const w = 1024, h = 1280, sil = cvs(w, h), g = sil.getContext('2d');
  g.fillStyle = g.strokeStyle = '#fff'; g.lineCap = g.lineJoin = 'round';
  g.beginPath(); g.roundRect(330, 650, 350, 360, 120); g.fill();
  [[400, 720, -.16, 440, 72], [488, 690, -.04, 520, 76], [580, 695, .05, 490, 74], [660, 745, .2, 390, 64]].forEach(([x, y, a, l, wd]) => { g.lineWidth = wd; g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.sin(a) * l, y - Math.cos(a) * l); g.stroke(); });
  g.lineWidth = 88; g.beginPath(); g.moveTo(360, 890); g.lineTo(175, 735); g.stroke();
  g.fillRect(400, 940, 230, 250);
  const bl = cvs(w, h), bg = bl.getContext('2d'); bg.filter = 'blur(9px)'; bg.drawImage(sil, 0, 0);
  const sd = bg.getImageData(0, 0, w, h), out = cvs(w, h), og = out.getContext('2d'), im = og.createImageData(w, h), r = rngf(11);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = (y * w + x) * 4, a = sd.data[i + 3] / 255, nz = fbm(x * .02, y * .02), hit = r() < Math.pow(a, 2.4) * (.8 + nz * .5);
    if (hit) { const wr = y > 1000 ? 1 - (y - 1000) / 280 : 1; im.data[i] = 178 + nz * 40; im.data[i + 1] = 84 + nz * 26; im.data[i + 2] = 34; im.data[i + 3] = 255 * clamp(wr) * (.82 + .18 * nz); }
  }
  og.putImageData(im, 0, 0); return ctex(out);
}
function winTex(i) {
  const c = cvs(640, 430), g = c.getContext('2d'), col = PAL[i % 5];
  g.fillStyle = '#1b1526'; g.beginPath(); g.roundRect(0, 0, 640, 430, 26); g.fill();
  g.fillStyle = col; g.beginPath(); g.roundRect(0, 0, 640, 76, [26, 26, 0, 0]); g.fill();
  g.fillStyle = '#0E0B14'; g.font = '600 38px Instr'; g.textBaseline = 'middle'; g.textAlign = 'left'; g.fillText(NAMES[i], 28, 40);
  for (let k = 0; k < 3; k++) { g.beginPath(); g.arc(560 + k * 24, 38, 7, 0, 7); g.fillStyle = 'rgba(14,11,20,.55)'; g.fill(); }
  g.fillStyle = '#F4EDE0'; g.font = '500 104px Mono'; g.textAlign = 'center'; g.fillText('$' + PRICE[i], 320, 205);
  g.font = '500 26px Mono'; g.fillStyle = '#A79FB5'; g.fillText('per month · renews Jan ' + (3 + i), 320, 278);
  g.fillStyle = '#2a2336'; g.beginPath(); g.roundRect(44, 326, 552, 18, 9); g.fill(); g.beginPath(); g.roundRect(44, 362, 380, 18, 9); g.fill();
  g.fillStyle = '#E8567C'; g.beginPath(); g.arc(606, 96, 28, 0, 7); g.fill(); g.fillStyle = '#fff'; g.font = '600 30px Mono'; g.textAlign = 'center'; g.fillText(String(1 + (i * 7) % 9), 606, 98);
  g.strokeStyle = col; g.lineWidth = 4; g.beginPath(); g.roundRect(2, 2, 636, 426, 25); g.stroke();
  return ctex(c);
}
function paintingTex() {                               // expressive generative painting (the "masterpiece")
  const c = cvs(1536, 864), g = c.getContext('2d'), r = rngf(404);
  const bg = g.createLinearGradient(0, 0, 1536, 864); bg.addColorStop(0, '#1b1230'); bg.addColorStop(.5, '#4a2a52'); bg.addColorStop(1, '#e8a85a'); g.fillStyle = bg; g.fillRect(0, 0, 1536, 864);
  g.lineCap = 'round';
  for (let i = 0; i < 1400; i++) {
    const x = r() * 1536, y = r() * 864, ang = fbm(x * .003, y * .003) * 9, len = 30 + r() * 120, k = r(), col = k < .22 ? PAL[0] : k < .4 ? PAL[1] : k < .58 ? PAL[2] : k < .78 ? PAL[4] : '#F4EDE0';
    g.strokeStyle = col; g.globalAlpha = .25 + r() * .5; g.lineWidth = 6 + r() * 26;
    g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + Math.cos(ang) * len * .5 + r() * 30, y + Math.sin(ang) * len * .5, x + Math.cos(ang) * len, y + Math.sin(ang) * len); g.stroke();
  }
  g.globalAlpha = 1; const rg = g.createRadialGradient(1100, 330, 10, 1100, 330, 190); rg.addColorStop(0, '#fff6dc'); rg.addColorStop(1, 'rgba(255,200,120,0)'); g.fillStyle = rg; g.fillRect(800, 60, 600, 560);
  return ctex(c);
}

/* ── shared lights (fixed count → no shader recompiles) ───────────────── */
const hemi = new THREE.HemisphereLight(0x8899bb, 0x221108, 0);
const key = new THREE.SpotLight(0xffffff, 0, 0, .5, .8, 2); key.target = new THREE.Object3D();
const fill = new THREE.PointLight(0xffffff, 0, 0, 2);
const rim = new THREE.DirectionalLight(0xffffff, 0);
scene.add(hemi, key, key.target, fill, rim);
let ENVK = 1, ENVX = {};
const lights = (o = {}) => {
  hemi.intensity = o.hemi ?? 0; if (o.hemiSky) hemi.color.set(o.hemiSky); if (o.hemiGround) hemi.groundColor.set(o.hemiGround);
  key.intensity = o.key ?? 0; if (o.keyCol) key.color.set(o.keyCol); if (o.keyPos) key.position.set(...o.keyPos); if (o.keyTarget) key.target.position.set(...o.keyTarget); key.angle = o.keyAngle ?? .5;
  fill.intensity = o.fill ?? 0; if (o.fillCol) fill.color.set(o.fillCol); if (o.fillPos) fill.position.set(...o.fillPos);
  rim.intensity = o.rim ?? 0; if (o.rimCol) rim.color.set(o.rimCol); if (o.rimPos) rim.position.set(...o.rimPos);
  scene.environmentIntensity = (o.env ?? .2) * ENVK; renderer.toneMappingExposure = o.exp ?? 1;
};
const bg = (c, fog = 0) => { scene.background = new THREE.Color(c); scene.fog = fog ? new THREE.FogExp2(c, fog) : null; };
const setCam = (p, l, fov = 35, roll = 0) => { camera.position.copy(p); camera.fov = fov; camera.up.set(Math.sin(roll), Math.cos(roll), 0); camera.lookAt(l); camera.updateProjectionMatrix(); camera.userData.focus = l.clone(); };

/* shared materials */
const woodMap = woodTex();
const woodMat = new THREE.MeshStandardMaterial({map: woodMap, roughness: .55, metalness: 0});
const goldMat = new THREE.MeshStandardMaterial({color: 0xE8B04B, metalness: 1, roughness: .22});
const paintMat = c => new THREE.MeshPhysicalMaterial({color: c, roughness: .32, clearcoat: 1, clearcoatRoughness: .12, metalness: 0});

/* ═════════════ WORLD 1 — CAVE (origin 0,0,0) ═════════════ */
const cave = new THREE.Group(); scene.add(cave);
const rock = rockTex();
const wallZ = (x, y) => { const d = Math.hypot(x - .3, y + .2), flat = lerp(.12, 1, sm(d / 3.6)); return ((fbm(x * .45 + 3, y * .45 + 7) - .5) * 1.5 + (fbm(x * 2.2, y * 2.2, 3) - .5) * .18) * flat; };
{
  const g = new THREE.PlaneGeometry(18, 11, 220, 140), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) p.setZ(i, wallZ(p.getX(i), p.getY(i)));
  g.computeVertexNormals();
  const m = new THREE.Mesh(g, new THREE.MeshStandardMaterial({map: rock, bumpMap: rock, bumpScale: 7, roughness: .93, color: 0xffffff})); cave.add(m);
}
const handMat = new THREE.MeshStandardMaterial({map: handTex(), transparent: true, roughness: 1, depthWrite: false, bumpMap: rock, bumpScale: 2});
const hand = (() => { const g = new THREE.PlaneGeometry(2.6, 3.25, 60, 75), p = g.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, wallZ(p.getX(i) + .3, p.getY(i) - .15) + .012); g.computeVertexNormals(); const m = new THREE.Mesh(g, handMat); m.position.set(.3, -.05, 0); cave.add(m); return m; })();
const caveDust = makeDust(260, [7, 4, 5], 0xffa060, .035, 3); caveDust.position.set(.3, 0, 3); cave.add(caveDust);

/* ═════════════ WORLD 2 — STUDIO / PALETTE HERO (origin 100,0,0) ═════════════ */
const studio = new THREE.Group(); studio.position.set(100, 0, 0); scene.add(studio);
const paletteG = new THREE.Group(); studio.add(paletteG);
{
  const s = new THREE.Shape(); s.moveTo(-1.5, .1); s.bezierCurveTo(-1.5, 1.1, -.4, 1.35, .7, 1.2); s.bezierCurveTo(1.7, 1.05, 1.95, .2, 1.35, -.5); s.bezierCurveTo(.9, -1.05, .2, -.6, -.1, -.95); s.bezierCurveTo(-.7, -1.4, -1.5, -1, -1.5, .1);
  const hole = new THREE.Path(); hole.absarc(-.72, -.12, .2, 0, Math.PI * 2, true); s.holes.push(hole);
  const geo = new THREE.ExtrudeGeometry(s, {depth: .07, bevelEnabled: true, bevelThickness: .03, bevelSize: .03, bevelSegments: 5, curveSegments: 56});
  const wm = woodMat.clone(); wm.map = woodMap.clone(); wm.map.repeat.set(.45, .45); wm.map.needsUpdate = true;
  const pm = new THREE.Mesh(geo, wm); pm.position.z = -.035; paletteG.add(pm);
}
const BLOBS = [[-1.15, .72, 1, .17], [-.55, 1.02, 4, .15], [.15, 1.08, 2, .16], [.85, .95, 0, .15], [1.4, .42, 3, .13], [1.22, -.2, 1, .15], [.72, -.56, 4, .14], [.12, -.7, 2, .12], [-.5, -.98, 0, .13]];
const blobMeshes = BLOBS.map(([x, y, c, r]) => { const m = new THREE.Mesh(new THREE.SphereGeometry(1, 40, 28), paintMat(PAL[c])); m.scale.set(r * 1.5, r * 1.2, r * .55); m.position.set(x, y, .09); paletteG.add(m); return m; });
const thumb = new THREE.Group(); {
  const skin = new THREE.MeshPhysicalMaterial({color: 0xc58a68, roughness: .55, sheen: 1, sheenColor: new THREE.Color(0xff9a7a), sheenRoughness: .4});
  const c = new THREE.Mesh(new THREE.CapsuleGeometry(.15, .8, 12, 28), skin); c.rotation.x = Math.PI / 2; c.position.set(-.72, -.12, .1); thumb.add(c);
  const nail = new THREE.Mesh(new THREE.SphereGeometry(.11, 20, 14), new THREE.MeshPhysicalMaterial({color: 0xf1d2c2, roughness: .25, clearcoat: 1})); nail.scale.set(1, 1.15, .3); nail.position.set(-.72, -.05, .53); thumb.add(nail);
  paletteG.add(thumb);
}
const brush = new THREE.Group(); {
  const h = new THREE.Mesh(new THREE.CylinderGeometry(.026, .034, 1.4, 20), new THREE.MeshStandardMaterial({color: 0x2a1a12, roughness: .35, metalness: .1})); h.position.y = 1.05;
  const f = new THREE.Mesh(new THREE.CylinderGeometry(.04, .033, .28, 20), new THREE.MeshStandardMaterial({color: 0xcfcfd6, metalness: 1, roughness: .25})); f.position.y = .26;
  const b = new THREE.Mesh(new THREE.ConeGeometry(.036, .26, 20), new THREE.MeshStandardMaterial({color: 0xe8d8b0, roughness: .8})); b.position.y = .0; b.rotation.x = Math.PI;
  const tip = new THREE.Mesh(new THREE.SphereGeometry(.036, 16, 12), paintMat(PAL[1])); tip.position.y = -.12; tip.scale.y = .8;
  brush.add(h, f, b, tip); studio.add(brush);
}
const tubes = new THREE.Group(); {
  PAL.forEach((c, i) => { const g = new THREE.Group(); const body = new THREE.Mesh(new THREE.CylinderGeometry(.09, .09, .62, 24), new THREE.MeshStandardMaterial({color: 0xd8d8de, metalness: .85, roughness: .3})); const band = new THREE.Mesh(new THREE.CylinderGeometry(.092, .092, .18, 24), new THREE.MeshStandardMaterial({color: c, roughness: .4})); band.position.y = -.2; const cap = new THREE.Mesh(new THREE.CylinderGeometry(.05, .06, .12, 20), new THREE.MeshStandardMaterial({color: 0x1a1a1f, roughness: .4})); cap.position.y = .37; g.add(body, band, cap); g.position.set(-2.2 + i * .78, -1.05 + (i % 2) * .05, 1.1 + (i % 3) * .3); g.rotation.set(1.45, .3, i * .9); tubes.add(g); });
  studio.add(tubes);
}
const easel = new THREE.Mesh(new THREE.PlaneGeometry(3.4, 2.4), new THREE.MeshStandardMaterial({map: paintingTex(), roughness: .8})); easel.position.set(1.4, .3, -2.6); easel.rotation.y = -.25; studio.add(easel);
const table = new THREE.Mesh(new THREE.BoxGeometry(14, .2, 7), new THREE.MeshStandardMaterial({map: woodMap, roughness: .5, color: 0x6a4a30})); table.position.set(0, -1.25, 0); studio.add(table);
const sBack = new THREE.Mesh(new THREE.PlaneGeometry(30, 14), new THREE.MeshStandardMaterial({color: 0x1a120c, roughness: 1})); sBack.position.set(0, 2, -4); studio.add(sBack);
const sShaft = new THREE.Mesh(new THREE.ConeGeometry(2.2, 9, 48, 1, true), shaftMat(0xffcf95)); sShaft.geometry.translate(0, -4.5, 0); studio.add(sShaft);
const studioDust = makeDust(420, [9, 5, 6], 0xffd9a0, .022, 5, .85); studio.add(studioDust);

/* ═════════════ WORLD 3 — DESK (origin 200,0,0) ═════════════ */
const desk = new THREE.Group(); desk.position.set(200, 0, 0); scene.add(desk);
const monC = cvs(1280, 720), monG = monC.getContext('2d'), monTex = ctex(monC);
{
  const dm = new THREE.Mesh(new THREE.BoxGeometry(9, .12, 3.6), new THREE.MeshStandardMaterial({map: woodMap, color: 0x5a3c26, roughness: .45})); dm.position.set(0, -.07, 1); desk.add(dm);
  const wall = new THREE.Mesh(new THREE.PlaneGeometry(30, 12), new THREE.MeshStandardMaterial({color: 0x120d1a, roughness: 1})); wall.position.set(0, 2, -1.2); desk.add(wall);
  const bez = new THREE.Mesh(new RoundedBoxGeometry(3.5, 2.05, .12, 4, .05), new THREE.MeshStandardMaterial({color: 0x0b0b10, metalness: .8, roughness: .35})); bez.position.set(0, 1.2, 0); desk.add(bez);
  const scr = new THREE.Mesh(new THREE.PlaneGeometry(3.3, 1.86), new THREE.MeshBasicMaterial({map: monTex, toneMapped: false})); scr.position.set(0, 1.2, .066); desk.add(scr);
  const st = new THREE.Mesh(new THREE.CylinderGeometry(.08, .1, .75, 20), new THREE.MeshStandardMaterial({color: 0x15151a, metalness: .9, roughness: .3})); st.position.set(0, .35, -.05); desk.add(st);
  const base = new THREE.Mesh(new THREE.CylinderGeometry(.5, .55, .05, 40), st.material); base.position.set(0, .03, .05); desk.add(base);
  const kb = new THREE.Mesh(new RoundedBoxGeometry(1.5, .05, .5, 3, .02), new THREE.MeshStandardMaterial({color: 0x1b1b22, roughness: .5, metalness: .4})); kb.position.set(0, .03, 1.0); desk.add(kb);
  const mug = new THREE.Mesh(new THREE.CylinderGeometry(.14, .12, .26, 32), new THREE.MeshStandardMaterial({color: 0xE8B04B, roughness: .4, metalness: .3})); mug.position.set(-1.9, .13, .9); desk.add(mug);
  const lampB = new THREE.Mesh(new THREE.SphereGeometry(.12, 24, 16), new THREE.MeshBasicMaterial({color: 0xffc77a, toneMapped: false})); lampB.position.set(-2.4, 1.2, .3); desk.add(lampB);
}
const person = new THREE.Group(); {
  const dark = new THREE.MeshStandardMaterial({color: 0x15121c, roughness: .85}), skin = new THREE.MeshStandardMaterial({color: 0x8a5d46, roughness: .6});
  const torso = new THREE.Mesh(new THREE.CapsuleGeometry(.42, .6, 12, 28), dark); torso.scale.set(1.15, 1, .75); torso.position.set(0, .82, 0);
  const head = new THREE.Mesh(new THREE.SphereGeometry(.25, 32, 24), skin); head.scale.set(.92, 1.08, 1); head.position.set(0, 1.62, 0);
  const hair = new THREE.Mesh(new THREE.SphereGeometry(.262, 32, 24, 0, Math.PI * 2, 0, Math.PI * .58), new THREE.MeshStandardMaterial({color: 0x120d0a, roughness: .9})); hair.scale.set(.92, 1.08, 1); hair.position.copy(head.position); hair.position.y += .015;
  const neck = new THREE.Mesh(new THREE.CylinderGeometry(.1, .12, .22, 16), skin); neck.position.set(0, 1.38, 0);
  const sh = new THREE.Mesh(new THREE.CapsuleGeometry(.14, .55, 8, 16), dark); sh.rotation.z = Math.PI / 2; sh.position.set(0, 1.2, 0);
  [-1, 1].forEach(sd => { const arm = new THREE.Mesh(new THREE.CapsuleGeometry(.09, .55, 8, 14), dark); arm.position.set(sd * .52, .92, .1); arm.rotation.z = sd * .22; arm.rotation.x = -.2; person.add(arm); const fore = new THREE.Mesh(new THREE.CapsuleGeometry(.075, .42, 8, 14), dark); fore.position.set(sd * .6, .55, .35); fore.rotation.x = -1.0; fore.rotation.z = sd * .1; person.add(fore); });
  person.add(torso, head, hair, neck, sh); person.position.set(-1.0, 0, 2.6); desk.add(person);
}
const deskDust = makeDust(220, [8, 4, 6], 0x9fc4ff, .02, 9, .5); deskDust.position.set(0, 1.4, 1.5); desk.add(deskDust);

/* ═════════════ WORLD 4 — VOID: windows · ring · icon · app · hub (origin 300,0,0) ═════════════ */
const voidG = new THREE.Group(); voidG.position.set(300, 0, 0); scene.add(voidG);
const panels = Array.from({length: 24}, (_, i) => {
  const g = new THREE.Group(), tex = winTex(i);
  const m = new THREE.Mesh(new THREE.PlaneGeometry(1.6, 1.07), new THREE.MeshBasicMaterial({map: tex, toneMapped: false, transparent: true}));
  const glow = new THREE.Mesh(new THREE.PlaneGeometry(1.72, 1.19), new THREE.MeshBasicMaterial({color: PAL[i % 5], transparent: true, opacity: .22, blending: THREE.AdditiveBlending, depthWrite: false})); glow.position.z = -.01;
  g.add(m, glow); g.userData = {m, glow}; voidG.add(g); return g;
});
const ringG = new THREE.Group(); voidG.add(ringG);
const ringWood = woodMat.clone(); ringWood.map = woodMap.clone(); ringWood.map.repeat.set(8, 1); ringWood.map.needsUpdate = true; ringWood.roughness = .4;
const ring = new THREE.Mesh(new THREE.TorusGeometry(2.2, .3, 56, 200), ringWood); ringG.add(ring);
const ringGold = new THREE.Mesh(new THREE.TorusGeometry(2.2, .035, 16, 200), goldMat); ringGold.position.z = .0; ringGold.scale.set(1.17, 1.17, 1); ringG.add(ringGold);
const dabs = Array.from({length: 24}, (_, i) => { const m = new THREE.Mesh(new THREE.SphereGeometry(1, 36, 24), paintMat(PAL[i % 5])); const a = i / 24 * Math.PI * 2; m.userData.a = a; m.position.set(Math.cos(a) * 2.2, Math.sin(a) * 2.2, .24); m.scale.set(0, 0, 0); ringG.add(m); return m; });
const iconG = new THREE.Group(); voidG.add(iconG);
{
  const body = new THREE.Mesh(new RoundedBoxGeometry(6.2, 6.2, .8, 8, 1.35), new THREE.MeshPhysicalMaterial({color: 0x17121F, roughness: .28, metalness: .15, clearcoat: 1, clearcoatRoughness: .1})); body.position.z = -.5;
  const gold = new THREE.Mesh(new RoundedBoxGeometry(6.45, 6.45, .78, 8, 1.45), goldMat); gold.position.z = -.56;
  iconG.add(gold, body);
}
const sheen = new THREE.Mesh(new THREE.PlaneGeometry(7, 7), new THREE.MeshBasicMaterial({color: 0xfff1cf, transparent: true, opacity: 0, blending: THREE.AdditiveBlending, depthWrite: false})); sheen.position.z = .2; iconG.add(sheen);
const appC = cvs(2048, 1152), appG = appC.getContext('2d'), appTex = ctex(appC);
const appPlane = new THREE.Mesh(new THREE.PlaneGeometry(9.6, 5.4), new THREE.MeshBasicMaterial({map: appTex, toneMapped: false, transparent: true})); appPlane.position.z = -6; voidG.add(appPlane);
const floor = new THREE.Mesh(new THREE.PlaneGeometry(80, 80), new THREE.MeshStandardMaterial({color: 0x040306, roughness: .14, metalness: .65})); floor.rotation.x = -Math.PI / 2; floor.position.y = -.0; voidG.add(floor);
const goldDrop = new THREE.Mesh(new THREE.SphereGeometry(.2, 40, 28), goldMat); goldDrop.scale.y = 1.35; voidG.add(goldDrop);
const splash = new THREE.Mesh(new THREE.TorusGeometry(1, .02, 12, 96), new THREE.MeshBasicMaterial({color: 0xffd58a, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false})); splash.rotation.x = Math.PI / 2; voidG.add(splash);
const puddle = new THREE.Mesh(new THREE.CylinderGeometry(1, 1, .02, 64), goldMat); voidG.add(puddle);
const droplets = Array.from({length: 46}, (_, i) => { const m = new THREE.Mesh(new THREE.SphereGeometry(.035, 12, 8), goldMat); voidG.add(m); const r = rngf(100 + i); m.userData = {a: r() * 6.28, v: 1 + r() * 2.2, up: 1.6 + r() * 2.6, s: .5 + r()}; return m; });
const wallBack = new THREE.Mesh(new THREE.PlaneGeometry(120, 60), new THREE.MeshBasicMaterial({color: 0x07050c})); wallBack.position.z = -40; voidG.add(wallBack);
/* hub */
const AG = [0, 1, 2, 3, 4, 0].map((c, i) => {
  const geos = [new THREE.OctahedronGeometry(.34), new THREE.IcosahedronGeometry(.32), new THREE.BoxGeometry(.5, .5, .5), new THREE.TorusKnotGeometry(.22, .07, 80, 12), new THREE.ConeGeometry(.32, .6, 5), new THREE.DodecahedronGeometry(.34)];
  const m = new THREE.Mesh(geos[i], new THREE.MeshPhysicalMaterial({color: PAL[c], emissive: PAL[c], emissiveIntensity: .55, roughness: .25, clearcoat: 1}));
  const halo = new THREE.Mesh(new THREE.RingGeometry(.46, .5, 64), new THREE.MeshBasicMaterial({color: PAL[c], transparent: true, opacity: .7, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false}));
  const lineG = new THREE.BufferGeometry().setFromPoints([V3(0, 0, 0), V3(1, 0, 0)]); const line = new THREE.Line(lineG, new THREE.LineBasicMaterial({color: 0xE8B04B, transparent: true, opacity: .8, blending: THREE.AdditiveBlending, toneMapped: false}));
  const pulses = [0, 1, 2].map(() => { const p = new THREE.Mesh(new THREE.SphereGeometry(.06, 12, 8), new THREE.MeshBasicMaterial({color: 0xfff1cf, toneMapped: false})); voidG.add(p); return p; });
  voidG.add(m, halo, line); return {m, halo, line, pulses};
});
const meterC = cvs(1024, 220), meterG = meterC.getContext('2d'), meterTex = ctex(meterC);
const meterPlane = new THREE.Mesh(new THREE.PlaneGeometry(4.6, .99), new THREE.MeshBasicMaterial({map: meterTex, toneMapped: false, transparent: true})); voidG.add(meterPlane);
/* terminals + montage + big meter share one dynamic screen */
const scrC = cvs(2048, 1152), scrG = scrC.getContext('2d'), scrTex = ctex(scrC);
const scrPlane = new THREE.Mesh(new RoundedBoxGeometry(9.6, 5.4, .1, 3, .04), [0, 1, 2, 3, 4, 5].map(i => i === 4 ? new THREE.MeshBasicMaterial({map: scrTex, toneMapped: false}) : new THREE.MeshStandardMaterial({color: 0x0b0b10, metalness: .8, roughness: .35}))); voidG.add(scrPlane);
const voidDust = makeDust(300, [26, 14, 26], 0xffe0a8, .03, 21, .7); voidG.add(voidDust);
const wallBackdrop = (() => { const c = cvs(512, 512), g = c.getContext('2d'), r = g.createRadialGradient(256, 256, 20, 256, 256, 360); r.addColorStop(0, '#2a1d3c'); r.addColorStop(1, '#07050c'); g.fillStyle = r; g.fillRect(0, 0, 512, 512); const m = new THREE.Mesh(new THREE.PlaneGeometry(70, 70), new THREE.MeshBasicMaterial({map: ctex(c), toneMapped: false})); m.position.z = -30; voidG.add(m); return m; })();

/* ═════════════ WORLD 5 — LOFT (origin 400,0,0) ═════════════ */
const loft = new THREE.Group(); loft.position.set(400, 0, 0); scene.add(loft);
const paintScreen = new THREE.Mesh(new RoundedBoxGeometry(6.4, 3.8, .12, 3, .05), [0, 1, 2, 3, 4, 5].map(i => i === 4 ? new THREE.MeshBasicMaterial({map: paintingTex(), toneMapped: false}) : new THREE.MeshStandardMaterial({color: 0x0b0b10, metalness: .8, roughness: .35}))); paintScreen.position.set(1.2, 2.2, -2.2); loft.add(paintScreen);
{
  const fl = new THREE.Mesh(new THREE.PlaneGeometry(40, 30), new THREE.MeshStandardMaterial({map: woodMap, color: 0x8a6a4a, roughness: .38, metalness: .05})); fl.rotation.x = -Math.PI / 2; loft.add(fl);
  const bw = new THREE.Mesh(new THREE.PlaneGeometry(40, 16), new THREE.MeshStandardMaterial({color: 0x2c2230, roughness: .95})); bw.position.set(0, 8, -2.6); loft.add(bw);
  const win = new THREE.Mesh(new THREE.PlaneGeometry(3, 5), new THREE.MeshBasicMaterial({color: 0xffe3b0, toneMapped: false})); win.position.set(-6.5, 3, -2.5); loft.add(win);
}
const loftShaft = new THREE.Mesh(new THREE.ConeGeometry(2.4, 13, 48, 1, true), shaftMat(0xffd9a0)); loftShaft.geometry.translate(0, -6.5, 0); loftShaft.material.uniforms.k.value = .2; loft.add(loftShaft);
const maker = person.clone(); loft.add(maker); maker.position.set(0, 0, 2.2); maker.scale.setScalar(1.15);
const loftDust = makeDust(500, [14, 6, 10], 0xffe2b0, .025, 33, .8); loftDust.position.set(0, 2.5, 0); loft.add(loftDust);

/* ═════════════ 2-D screens (drawn each frame) ═════════════ */
const rr = (g, x, y, w, h, r) => { g.beginPath(); g.roundRect(x, y, w, h, r); };
function drawMonitor(t) { if (SUB > 0) return;                              // desk monitor, shots 4-6
  const g = monG, w = 1280, h = 720;
  const gr = g.createLinearGradient(0, 0, w, h); gr.addColorStop(0, '#1d3f78'); gr.addColorStop(1, '#3a2063'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
  g.fillStyle = 'rgba(255,255,255,.06)'; for (let i = 0; i < 8; i++) { g.beginPath(); g.arc(200 + i * 140, 360 + Math.sin(i) * 120, 140, 0, 7); g.fill(); }
  g.fillStyle = 'rgba(14,11,20,.7)'; g.fillRect(0, h - 46, w, 46);
  if (t < 28) { // blank + cursor
    if (Math.floor(t * 1.6) % 2 === 0 || t < 20.5) { g.fillStyle = '#F4EDE0'; g.fillRect(196, 336, 5, 44); }
    g.fillStyle = '#A79FB5'; g.font = '500 30px Mono'; g.textAlign = 'left'; g.font = '500 44px Mono'; g.fillText('New project', 76, 372);
  } else { // windows pop: 1, 2, 4
    const sched = [[28.15, 0, 90, 90], [29.35, 1, 600, 60], [30.3, 2, 120, 330], [30.65, 3, 640, 360]];
    sched.forEach(([t0, i, x, y]) => { const k = elastic((t - t0) / .45); if (k <= 0) return; g.save(); g.translate(x + 280 * .5, y + 190 * .5); g.scale(k, k); g.globalAlpha = clamp(k); g.drawImage(winTex_c[i], -280 * .5 * 1.0, -190 * .5 * 1.0, 560 * .5, 372 * .5 * 1.0); g.restore(); });
  }
}
const winTex_c = Array.from({length: 24}, (_, i) => winTex(i).image);
const CODE = ['## Skill: gmail.send', '- POST /v1/messages/send', 'headers: { auth: Bearer ... }', 'body: { to, subject, html }', '- rate limit: 250 / s', '## Skill: gmail.search', '- GET /v1/messages?q=', 'params: { q, labelIds, max }', '## Notes', 'Always confirm recipient first.', 'Retry on 429 with backoff.', '## Skill: calendar.create', '- POST /v3/events', 'tools: [ list, get, insert ]', 'schema: {"type":"object","props"', '  "name":"send_message","descr', '  "inputSchema":{"type":"obj', '  "required":["to","subject"]', '  "properties":{"to":{"type":"s'];
function drawTerminals(t) { if (SUB > 0) return;
  const g = scrG, w = 2048, h = 1152; g.fillStyle = '#07050c'; g.fillRect(0, 0, w, h);
  const speed = 60 + (t - 38) * 80;
  g.font = '500 22px Mono'; g.textBaseline = 'top'; g.textAlign = 'left';
  for (let col = 0; col < 2; col++) {
    const x0 = col * 1030 + 10;
    for (let k = 0; k < 5; k++) {
      const y0 = 14 + k * 226, cc = PAL[k % 5]; if (col === 1) { g.fillStyle = '#0c0911'; } else g.fillStyle = '#0d0a14';
      rr(g, x0 + (col ? 0 : 0), y0, 1000, 212, 10); g.fill(); g.strokeStyle = '#2a2336'; g.lineWidth = 2; g.stroke();
      if (col === 0) { g.fillStyle = cc; rr(g, x0, y0, 1000, 34, [10, 10, 0, 0]); g.fill(); g.fillStyle = '#0E0B14'; g.font = '600 20px Instr'; g.fillText(['agent-1 · claude', 'agent-2 · codex', 'agent-3 · gemini', 'agent-4 · grok', 'agent-5 · local'][k] + '  ·  rewriting skill_gmail.md', x0 + 14, y0 + 7); g.font = '500 22px Mono'; }
      else { g.fillStyle = '#E8567C'; g.font = '500 18px Mono'; g.fillText('tool_schema #' + (k + 1) + '  ·  ' + (12000 + Math.floor(t * 900 + k * 3300)) + ' tokens', x0 + 14, y0 + 8); g.font = '500 22px Mono'; }
      g.save(); g.beginPath(); g.rect(x0, y0 + 40, 1000, 168); g.clip();
      const off = (t * speed * (1 + k * .13)) % 2000, lh = 28;
      for (let L = 0; L < 8; L++) { const li = (Math.floor(off / lh) + L + k * 3) % CODE.length, yy = y0 + 46 + L * lh - (off % lh); g.fillStyle = col === 0 ? (li % 5 === 0 ? cc : '#cfc8dc') : (li % 3 === 0 ? '#E8B04B' : '#8d86a0'); g.fillText((col ? '' : '') + CODE[li], x0 + 14, yy); }
      g.restore();
    }
  }
  g.fillStyle = 'rgba(7,5,12,.35)'; for (let y = 0; y < h; y += 4) g.fillRect(0, y, w, 1);
  scrTex.needsUpdate = true;
}
function drawBigMeter(t) { if (SUB > 0) return;                             // shot 9
  const g = scrG, w = 2048, h = 1152, u = clamp((t - 44) / 2.2), val = 1 - sm5(u), hit = t >= 46.3;
  g.fillStyle = '#0a0710'; g.fillRect(0, 0, w, h);
  g.fillStyle = '#A79FB5'; g.font = '500 44px Mono'; g.textAlign = 'left'; g.fillText('CONTEXT WINDOW', 150, 250);
  g.fillStyle = '#221b2d'; rr(g, 150, 380, 1748, 190, 95); g.fill();
  const col = val > .5 ? '#3FD6A3' : val > .2 ? '#E8B04B' : '#E8567C';
  if (val > .005) { g.fillStyle = col; rr(g, 150, 380, Math.max(190, 1748 * val), 190, 95); g.fill(); }
  g.fillStyle = hit ? '#E8567C' : '#F4EDE0'; g.font = '500 190px Mono'; g.textAlign = 'center'; g.fillText(Math.round(val * 200).toLocaleString() + 'k', 1024, 800);
  g.font = '500 40px Mono'; g.fillStyle = '#A79FB5'; g.fillText('tokens remaining', 1024, 880);
  if (hit) { const a = 1 - clamp((t - 46.3) / .12) * 0; g.fillStyle = `rgba(232,86,124,${.18 + .1 * Math.sin(t * 40)})`; g.fillRect(0, 0, w, h); g.fillStyle = '#E8567C'; rr(g, 380, 930, 1288, 120, 14); g.fill(); g.fillStyle = '#0E0B14'; g.font = '600 56px Instr'; g.fillText('Context limit reached.', 1024, 990); }
  scrTex.needsUpdate = true;
}
function drawMontage(t) { if (SUB > 0) return;                              // shot 15 (76-81), five 1-second beats
  const g = scrG, w = 2048, h = 1152, k = Math.min(4, Math.floor(t - 76)), lt = (t - 76) - k, col = PAL[k];
  g.fillStyle = '#0f0b17'; g.fillRect(0, 0, w, h); g.fillStyle = '#17121F'; g.fillRect(0, 0, w, 90); g.fillStyle = col; g.fillRect(0, 86, w, 4);
  g.fillStyle = '#A79FB5'; g.font = '500 36px Mono'; g.textAlign = 'left'; g.fillText(['Sheet · bulk edit', 'Design · export', 'Scheduler · queue', 'Ledger · reconcile', 'Studio · render'][k], 50, 56);
  const prog = .12 + .88 * sm(lt / .7);
  if (k === 0) { for (let r = 0; r < 12; r++) for (let c = 0; c < 8; c++) { const x = 60 + c * 240, y = 130 + r * 78, on = (r * 8 + c) / 96 < prog; g.fillStyle = on ? 'rgba(63,214,163,.25)' : '#1b1526'; g.fillRect(x, y, 228, 66); g.fillStyle = on ? '#3FD6A3' : '#5a5170'; g.font = '500 30px Mono'; g.fillText(on ? String(100 + (r * 31 + c * 17) % 900) : '···', x + 14, y + 40); } }
  if (k === 1) { g.fillStyle = '#1b1526'; rr(g, 120, 160, 1100, 800, 20); g.fill(); [[300, 360, 260, PAL[1]], [620, 520, 210, PAL[0]], [850, 340, 170, PAL[4]]].forEach(([x, y, s, c], i) => { g.fillStyle = c; g.globalAlpha = clamp(prog * 3 - i); if (i === 1) { g.beginPath(); g.arc(x, y, s / 2, 0, 7); g.fill(); } else { rr(g, x - s / 2, y - s / 2, s, s, 28); g.fill(); } g.globalAlpha = 1; }); g.fillStyle = '#F4EDE0'; g.font = '600 56px Instr'; g.fillText('Export  →  png · svg · pdf', 1300, 520); g.fillStyle = '#3FD6A3'; rr(g, 1300, 600, 640 * prog, 28, 14); g.fill(); }
  if (k === 2) { for (let d = 0; d < 7; d++) { g.fillStyle = '#2a2040'; rr(g, 60 + d * 280, 150, 260, 800, 14); g.fill(); g.fillStyle = '#A79FB5'; g.font = '500 30px Mono'; g.fillText(['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d], 80 + d * 280, 200); const on = prog * 7 > d; if (on) { g.fillStyle = PAL[d % 5]; rr(g, 76 + d * 280, 240 + (d % 3) * 140, 228, 110, 14); g.fill(); } } }
  if (k === 3) { for (let r = 0; r < 8; r++) { const y = 150 + r * 112, on = prog * 8 > r; g.fillStyle = '#1b1526'; rr(g, 60, y, 1928, 92, 12); g.fill(); g.fillStyle = '#cfc8dc'; g.font = '500 34px Mono'; g.fillText('INV-' + (2041 + r) + '    ' + NAMES[(r * 3) % 24], 90, y + 56); g.textAlign = 'right'; g.fillText('$' + (240 + r * 57) + '.00', 1860, y + 56); g.textAlign = 'left'; if (on) { g.strokeStyle = '#E8B04B'; g.lineWidth = 9; g.lineCap = 'round'; g.beginPath(); g.moveTo(1895, y + 48); g.lineTo(1915, y + 68); g.lineTo(1950, y + 28); g.stroke(); } } }
  if (k === 4) { const gr = g.createLinearGradient(260, 160, 1800, 900); gr.addColorStop(0, '#2F5BEA'); gr.addColorStop(.5, '#E8567C'); gr.addColorStop(1, '#E8B04B'); g.fillStyle = gr; rr(g, 260, 160, 1528, 760, 24); g.fill(); g.fillStyle = 'rgba(14,11,20,.55)'; g.fillRect(260, 740, 1528, 180); g.fillStyle = '#3FD6A3'; g.fillRect(300, 820, (1448) * prog, 20); g.fillStyle = '#F4EDE0'; g.font = '500 40px Mono'; g.fillText('Rendering  ' + Math.round(prog * 100) + '%', 300, 790); }
  const ck = sm((lt - .55) / .25); if (ck > 0) { g.fillStyle = 'rgba(232,176,75,.95)'; g.beginPath(); g.arc(1810, 150, 78 * ck, 0, 7); g.fill(); g.strokeStyle = '#0E0B14'; g.lineWidth = 14; g.lineCap = 'round'; g.beginPath(); g.moveTo(1770, 150); g.lineTo(1800, 180); g.lineTo(1855, 120); g.stroke(); }
  scrTex.needsUpdate = true;
}
function drawApp(t) { if (SUB > 0) return;
  const g = appG, w = 2048, h = 1152; g.fillStyle = '#100c18'; g.fillRect(0, 0, w, h);
  g.fillStyle = '#17121F'; g.fillRect(0, 0, w, 96); g.fillStyle = '#E8B04B'; g.font = '600 54px Cormorant'; g.textAlign = 'left'; g.textBaseline = 'middle'; g.fillText('Palette', 56, 50);
  g.fillStyle = '#12372c'; rr(g, 1500, 26, 480, 46, 23); g.fill(); g.fillStyle = '#3FD6A3'; g.font = '500 26px Mono'; g.fillText('24 outlets healthy', 1530, 50);
  g.fillStyle = '#17121F'; g.fillRect(0, 96, 300, h - 96); ['Palette', 'Token budget', 'Ledger', 'Agents', 'Receipts'].forEach((s, i) => { g.fillStyle = i === 0 ? '#E8B04B' : '#A79FB5'; g.font = '500 30px Instr'; g.fillText(s, 44, 170 + i * 70); });
  const r = rngf(5);
  for (let i = 0; i < 24; i++) { const a = i * 2.399, rad = 70 + (i % 6) * 24 + (24 - i) * 3.5, x = 1170 + Math.cos(a) * i * 26 + Math.sin(t * .8 + i) * 6, y = 610 + Math.sin(a) * i * 17 + Math.cos(t * .7 + i) * 6, sz = 40 + (r() * 60), k = clamp((t - 64.2 - i * .02) / .5); if (k <= 0) continue; g.fillStyle = PAL[i % 5]; g.beginPath(); g.arc(x, y, sz * clamp(k), 0, 7); g.fill(); g.fillStyle = 'rgba(14,11,20,.8)'; g.font = '600 22px Instr'; g.textAlign = 'center'; if (sz > 60) g.fillText(NAMES[i], x, y); g.textAlign = 'left'; }
  const gl = .5 + .5 * Math.sin(t * 3); g.shadowColor = '#E8B04B'; g.shadowBlur = 30 + gl * 30; g.fillStyle = '#1d1728'; rr(g, 360, 980, 420, 100, 20); g.fill(); g.shadowBlur = 0; g.strokeStyle = '#E8B04B'; g.lineWidth = 3; g.stroke();
  g.fillStyle = '#E8B04B'; g.font = '500 40px Mono'; g.fillText('~/Palette', 400, 1031);
  appTex.needsUpdate = true;
}
function drawMeter(t) { if (SUB > 0) return;                                // hub shot, calm token meter
  const g = meterG, u = sm5((t - 71) / 4), val = lerp(.92, .29, u);
  g.clearRect(0, 0, 1024, 220); g.fillStyle = 'rgba(14,11,20,.85)'; rr(g, 0, 0, 1024, 220, 26); g.fill(); g.strokeStyle = '#2a2336'; g.lineWidth = 3; g.stroke();
  g.fillStyle = '#A79FB5'; g.font = '500 30px Mono'; g.textAlign = 'left'; g.fillText('TOKENS THIS WEEK  (illustrative)', 36, 56);
  g.fillStyle = '#221b2d'; rr(g, 36, 92, 952, 40, 20); g.fill();
  const c = g.createLinearGradient(36, 0, 988, 0); c.addColorStop(0, '#E8567C'); c.addColorStop(1, '#3FD6A3'); g.fillStyle = val > .5 ? '#E8567C' : c; rr(g, 36, 92, 952 * val, 40, 20); g.fill();
  g.fillStyle = '#3FD6A3'; g.font = '500 44px Mono'; g.fillText(Math.round((1 - val) / .92 * 71 + 0) > 0 ? '−' + Math.round(clamp((1 - val / .92)) * 100 * 71 / 68.5) + '%' : '0%', 36, 184);
  meterTex.needsUpdate = true;
}

/* ═════════════ SHOT TABLE ═════════════ */
const groups = [cave, studio, desk, voidG, loft];
const roomEnv0 = scene.environment;
const showWorld = w => { groups.forEach(g => g.visible = g === w); scene.environment = w === cave ? roomEnv0 : w === studio ? ENVX.warm : w === desk ? ENVX.night : w === loft ? ENVX.sun : ENVX.pano; ENVK = w === cave ? 1 : w === studio ? 1.6 : w === desk ? 3 : w === loft ? 1.3 : 2.2; scene.backgroundBlurriness = 0; scene.backgroundIntensity = 1; };
const bits = (...a) => voidG.children.forEach(c => c.visible = false) || a.forEach(x => (Array.isArray(x) ? x : [x]).forEach(o => o.visible = true));
const hideVoid = () => voidG.children.forEach(c => c.visible = false);
const show = (...a) => a.flat().forEach(o => o.visible = true);
const panelsHome = i => { const c = i % 6, r = Math.floor(i / 6); return V3((c - 2.5) * 1.85, (1.5 - r) * 1.28 + 2.6, 0); };

const SH = [];
const shot = (a, b, name, fn) => SH.push({a, b, name, fn});

/* 1 · CAVE */
shot(0, 5, 'cave', t => {
  showWorld(cave); bg(0x060302, .03);
  const u = t / 5, d = lerp(6.4, 2.0, 1 - Math.pow(1 - u, 2));
  setCam(V3(lerp(.7, .3, u), lerp(.3, -.08, u), d), V3(.3, -.15, 0), 36, .012 * Math.sin(t * .6));
  const f = .72 + .28 * vnoise(t * 8, 1.3) + .12 * Math.sin(t * 21);
  lights({hemi: .05, hemiSky: 0x302018, key: 0, fill: 58 * f, fillCol: 0xff8a3a, fillPos: [-2.4 + .15 * Math.sin(t * 7), -2.0, 2.6], rim: .35 * f, rimCol: 0xff6a1a, rimPos: [4, 2, 5], env: .02, exp: 1.05});
  const o = sm((t - 1.35) / .55); handMat.opacity = o; hand.scale.setScalar(1 + .045 * (1 - o)); hand.position.z = -.12 * (1 - o);
  updDust(caveDust, t, [0, .08, 0]); caveDust.position.set(.3, 0, d - 2.5);
  bloom.strength = .55; bloom.threshold = .7;
});
/* 2 · STUDIO macro */
const paletteTilt = (t, spin) => { paletteG.rotation.set(-.5 + .03 * Math.sin(t * .4), spin * .5, .16); paletteG.position.set(0, -.1, 0); paletteG.updateMatrixWorld(true); };
const studioLights = (c = 0xffcf95, k = 260, extra = {}) => { lights({hemi: .06, hemiSky: 0x443322, hemiGround: 0x0c0806, key: k, keyCol: c, keyPos: [100 - 4.2, 4.6, 3], keyTarget: [100, -.4, 0], keyAngle: .55, fill: 4, fillCol: 0xff9a50, fillPos: [100 + 2.5, .5, 2], rim: 1.2, rimCol: 0xffb070, rimPos: [100 + 4, 3, -3], env: .12, exp: 1.1, ...extra}); sShaft.position.set(-4.2, 4.6, 3); sShaft.lookAt(studio.position.clone().add(V3(0, -.4, 0))); sShaft.rotateX(Math.PI / 2); sShaft.material.uniforms.k.value = .16; };
shot(5, 9, 'studio', t => {
  showWorld(studio); show(); bg(0x0a0605, .04); thumb.visible = true; brush.visible = true; tubes.visible = false; easel.visible = false; sShaft.visible = true;
  paletteTilt(t, .35 + (t - 5) * .02); studioLights();
  const u = (t - 5) / 4;
  setCam(V3(100 + lerp(-1.4, -.45, sm(u)), lerp(.75, .4, sm(u)), lerp(3.6, 2.35, sm(u))), V3(100 - .1, -.12, 0), lerp(34, 28, u), -.03 + .02 * u);
  // brush dips into the rose blob (index 0) between 6.9s and 8.6s
  const tgt = paletteG.localToWorld(blobMeshes[1].position.clone()).sub(studio.position), k = sm((t - 6.6) / 1.0) * (1 - sm((t - 8.4) / .5));
  const hover = tgt.clone().add(V3(.35, .55, .15)), dir = V3(.45, .85, .22).normalize();
  const tip = tgt.clone().add(V3(0, .03, 0)).lerp(hover, 1 - k).add(V3(Math.sin(t * 6) * .015 * k, 0, Math.cos(t * 6) * .015 * k));
  brush.quaternion.setFromUnitVectors(V3(0, 1, 0), dir); brush.position.copy(tip.clone().add(dir.clone().multiplyScalar(.12)));
  brush.visible = t > 6.2;
  updDust(studioDust, t, [.02, .03, 0]); bloom.strength = .6; bloom.threshold = .78;
});
/* 3 · palette hero, three dissolving looks */
shot(9, 14, 'hero', t => {
  showWorld(studio); thumb.visible = false; brush.visible = false; sShaft.visible = true;
  const phase = t < 11.2 ? 0 : t < 12.7 ? 1 : 2; tubes.visible = phase === 1; easel.visible = phase === 2;
  const look = [[0xd9e68a, 0x0d1a0b, 0x203318], [0xfff0d0, 0x160a14, 0x2a1626], [0xffc27a, 0x1a0e08, 0x3a2412]][phase];
  bg(look[1], .035);
  paletteG.rotation.set(-.28 + .05 * Math.sin(t * .6), .12 + .18 * Math.sin((t - 9) * .6), .1); paletteG.position.set(0, .05, 0); paletteG.updateMatrixWorld(true);
  studioLights(look[0], 240, {hemiSky: look[2]});
  const u = (t - 9) / 5, a = -.5 + u * .8;
  setCam(V3(100 + Math.sin(a) * lerp(5.6, 4.0, u), lerp(.8, .4, u), Math.cos(a) * lerp(5.6, 4.0, u)), V3(100, .55, 0), 34, .02 * Math.sin(t));
  updDust(studioDust, t, [0, .04, 0]); bloom.strength = .7; bloom.threshold = .75;
});
/* 4+5 · DESK */
const deskLights = (sc = 1) => lights({hemi: .07, hemiSky: 0x223355, hemiGround: 0x0b0710, key: 90 * sc, keyCol: 0xffc77a, keyPos: [200 - 3.6, 2.6, 1.8], keyTarget: [200 - .6, .6, 1.8], keyAngle: .9, fill: 14 * sc, fillCol: 0x6fa8ff, fillPos: [200, 1.2, 1.0], rim: 1.4, rimCol: 0x6f8fff, rimPos: [200 + 3, 3, -3], env: .08, exp: 1.1});
shot(14, 20, 'desk-pull', t => {
  showWorld(desk); bg(0x07060c, .03); deskLights(); drawMonitor(t); monTex.needsUpdate = true;
  const u = sm5((t - 14) / 6);
  setCam(V3(200 + lerp(-1.65, .75, u), lerp(1.55, 1.9, u), lerp(.9, 5.4, u)), V3(200, lerp(1.2, 1.1, u), 0), lerp(32, 34, u), lerp(.12, 0, u));
  person.visible = u > .02; updDust(deskDust, t, [0, .02, 0]); bloom.strength = .55; bloom.threshold = .8;
});
shot(20, 28, 'desk-push', t => {
  showWorld(desk); bg(0x07060c, .03); deskLights(); drawMonitor(t); monTex.needsUpdate = true; person.visible = true;
  const u = sm((t - 20) / 8);
  setCam(V3(200 + lerp(.75, .5, u), lerp(1.9, 1.6, u), lerp(5.4, 4.0, u)), V3(200, 1.18, 0), lerp(34, 30, u), 0);
  person.position.set(-1.0, 0, 2.6); updDust(deskDust, t, [0, .02, 0]); bloom.strength = .6; bloom.threshold = .78;
});
shot(28, 32, 'desk-windows', t => {
  showWorld(desk); bg(0x07060c, .03); deskLights(); drawMonitor(t); monTex.needsUpdate = true; person.visible = false;
  const u = (t - 28) / 4; setCam(V3(200, 1.2, lerp(2.55, 2.0, u)), V3(200, 1.2, 0), 36, 0); lights({hemi: .02, fill: 6, fillCol: 0x6fa8ff, fillPos: [200, 1.2, 1.6], env: .02, exp: 1.1}); bloom.strength = .5; bloom.threshold = .85;
});
/* 7 · WALL of 24 */
const voidBase = (c = 0x07050c) => { showWorld(voidG); scene.fog = null; hideVoid(); show(voidDust); scene.background = PANO_BG; scene.backgroundBlurriness = .5; scene.backgroundIntensity = .16; scene.backgroundRotation.set(0, 1.2, 0); };
shot(32, 38, 'wall', t => {
  voidBase(); show(panels); lights({env: .05, exp: 1.1});
  const u = (t - 32) / 6;
  panels.forEach((p, i) => {
    const h = panelsHome(i), z = ((i * 53) % 17) / 17 * 5 - 3.2, k = elastic((t - 32 - i * .09) / .5);
    const ping = Math.max(0, 1 - ((t * 3.1 + i * .37) % 3) * 3) * (t > 33 ? 1 : 0);
    p.position.set(h.x * (1 + .12 * Math.sign(z)), h.y + Math.sin(t * 1.3 + i) * .05, z); p.scale.setScalar(Math.max(.0001, k) * (1 + ping * .1));
    p.rotation.set(0, Math.sin(t * .4 + i) * .06, 0); p.userData.m.material.opacity = clamp(k); p.userData.glow.material.opacity = .18 + ping * .5; p.userData.glow.visible = true;
  });
  const d = lerp(8.5, 15.5, sm5(u)), fov = 2 * Math.atan(Math.tan(lerp(40, 40, 0) * Math.PI / 360) * 8.5 / d) * 180 / Math.PI * 1.0;
  setCam(V3(300, 3.2, d), V3(300, 3.1, 0), fov, 0); camera.position.x += 0; updDust(voidDust, t, [0, .02, 0]); bloom.strength = .6; bloom.threshold = .8;
});
/* 8 · SPLIT */
shot(38, 44, 'terminals', t => {
  voidBase(); show(scrPlane); drawTerminals(t); lights({env: .05, exp: 1.1});
  scrPlane.position.set(300 + 0, 3.1, 0); scrPlane.position.set(0, 3.1, 0); scrPlane.rotation.y = Math.sin(t * .3) * .03;
  const u = (t - 38) / 6; setCam(V3(300 + lerp(.4, -.3, u), lerp(3.2, 3.1, u), lerp(9.6, 6.4, sm(u))), V3(300, 3.1, 0), 36, 0); bloom.strength = .5; bloom.threshold = .85;
});
/* 9 · METER */
shot(44, 48, 'meter', t => {
  voidBase(); show(scrPlane); drawBigMeter(t); lights({env: .05, exp: 1.1}); scrPlane.rotation.y = 0; scrPlane.position.set(0, 3.1, 0);
  const hit = t >= 46.3, shake = hit ? Math.max(0, 1 - (t - 46.3) * 2.2) : 0, u = (t - 44) / 4;
  setCam(V3(300 + (hash(t * 90, 1) - .5) * .25 * shake, 3.1 + (hash(t * 90, 2) - .5) * .25 * shake, lerp(9.0, 6.8, sm(u))), V3(300, 3.0, 0), 36, (hash(t * 90, 3) - .5) * .05 * shake); bloom.strength = hit ? .9 : .5; bloom.threshold = .8;
});
/* 10 · BLACK + GOLD DROP */
shot(48, 52, 'drop', t => {
  voidBase(0x000000); wallBackdrop.visible = false; wallBack.visible = false; show(floor, goldDrop, splash, puddle, droplets); scene.fog = null;
  lights({hemi: .02, key: 260, keyCol: 0xffd9a0, keyPos: [300 - 1.5, 5, 2], keyTarget: [300, 0, 0], keyAngle: .5, rim: 1.2, rimCol: 0xffc070, rimPos: [300 + 2, 3, -3], env: .15, exp: 1.1});
  const T0 = 49.55, fall = clamp((t - 48.5) / (T0 - 48.5)), y = lerp(4.2, .24, fall * fall), hit = t - T0;
  goldDrop.visible = hit < .06; goldDrop.position.set(0, y, 0); goldDrop.scale.set(1, 1.35 - .35 * fall, 1);
  const s = hit > 0 ? easeOut(hit / 1.8) * 2.4 : 0; splash.visible = hit > 0; splash.scale.set(s + .001, s + .001, s + .001); splash.material.opacity = Math.max(0, 1 - hit / 1.6); splash.position.y = .02;
  puddle.visible = hit > 0; const ps = hit > 0 ? easeOut(hit / 2.4) * 1.1 : 0; puddle.scale.set(ps + .001, 1, ps + .001); puddle.position.y = .011;
  droplets.forEach(m => { const d = m.userData; m.visible = hit > 0 && hit < 2.2; const tt = Math.max(0, hit); m.position.set(Math.cos(d.a) * d.v * tt * .8, Math.max(.02, d.up * tt - 4.2 * tt * tt), Math.sin(d.a) * d.v * tt * .8); m.scale.setScalar(d.s * (1 - clamp(tt / 2.2))); });
  setCam(V3(300, lerp(.5, .3, (t - 48) / 4), lerp(3.2, 2.4, (t - 48) / 4)), V3(300, lerp(1.4, .12, sm((t - 48) / 1.6)), 0), 32, 0); bloom.strength = .9; bloom.threshold = .6;
});
/* 11 · COLLAPSE */
const collapseP = i => sm5(clamp((time_ - 52.5 - i * .1) / 5.0));
let time_ = 0;
const ringPose = t => { const k = easeOut(clamp((t - 52.6) / 1.8)); ringG.visible = k > .001; ringG.scale.setScalar(Math.max(.001, k)); ringG.position.set(0, 0, 0); ringG.rotation.set(-1.15 + .1 * Math.sin(t * .5), t * .9, 0); };
shot(52, 60, 'collapse', t => {
  time_ = t; voidBase(0x05030a); show(panels, ringG); floor.visible = false;
  lights({hemi: .05, key: 200, keyCol: 0xffd9a0, keyPos: [300 + 2, 7, 5], keyTarget: [300, 0, 0], keyAngle: .8, rim: 2, rimCol: 0x8fb0ff, rimPos: [300 - 4, 3, -4], fill: 4, fillCol: 0xffb060, fillPos: [300, 1.2, 1.6], env: .2, exp: 1.05});
  ringPose(t);
  panels.forEach((p, i) => {
    const h = panelsHome(i), z = ((i * 53) % 17) / 17 * 5 - 3.2, pr = collapseP(i), home = V3(h.x * (1 + .12 * Math.sign(z)), h.y, z), r0 = Math.hypot(home.x, home.z), th0 = Math.atan2(home.z, home.x), a = th0 + pr * Math.PI * 3.2, r = lerp(Math.max(r0, 3), 2.2, pr);
    const y = lerp(home.y - 2.6, 0, pr) + Math.sin(pr * Math.PI) * 1.2; p.position.set(Math.cos(a) * r, y + 2.6 * (1 - pr) * 0, Math.sin(a) * r); p.position.y = y;
    p.rotation.set(pr * 5 * (i % 2 ? 1 : -1), -a + Math.PI / 2, pr * 3); p.scale.setScalar(Math.max(.0001, lerp(1, .0, Math.pow(pr, 1.6))));
    p.userData.m.material.opacity = 1 - Math.pow(pr, 3); p.userData.glow.material.opacity = .22 + pr * .5; p.visible = pr < .99;
    const dab = dabs[i]; const dk = elastic((t - (52.5 + i * .1 + 4.65)) / .6); dab.scale.setScalar(Math.max(0, dk) * .2);
  });
  const orb = 52 + (t - 52) * .35 + 1.0 * sm5((t - 55) / 4) + .12 * (t - 52); const rad = lerp(10.5, 7.6, sm((t - 52) / 8));
  setCam(V3(300 + Math.sin(orb) * rad, lerp(3.2, 4.4, sm((t - 52) / 8)), Math.cos(orb) * rad), V3(300, .0, 0), lerp(38, 33, sm((t - 52) / 8)), 0);
  updDust(voidDust, t, [0, .02, 0]); bloom.strength = .4 + .55 * sm((t - 58.3) / 1.7); bloom.threshold = .88;
});
/* 12 · ICON */
const iconPose = (t, e) => {
  ringG.visible = true; ringG.scale.setScalar(lerp(1, .98, e)); ringG.position.z = .05;
  const y0 = (60 * .9) % (Math.PI * 2), yy = y0 > Math.PI ? y0 - Math.PI * 2 : y0;
  ringG.rotation.set(lerp(-1.15, 0, e), lerp(yy, 0, e), 0); dabs.forEach((d, i) => d.scale.setScalar(.2));
  iconG.visible = e > .02; const k = elastic(e); iconG.scale.setScalar(lerp(1.5, 1, clamp(k, 0, 1.15)) * 1.0); iconG.position.z = lerp(-1.2, 0, e);
  iconG.children.forEach(c => { if (c.material && c !== sheen) { c.material.transparent = true; c.material.opacity = clamp(e * 1.6); } });
};
shot(60, 64, 'icon', t => {
  voidBase(0x05030a); show(ringG, iconG, floor); floor.visible = false; time_ = 99;
  panels.forEach(p => p.visible = false);
  const e = sm5((t - 60) / 1.6); iconPose(t, e);
  lights({hemi: .06, key: 300, keyCol: 0xfff0d0, keyPos: [300 - 6 + Math.sin(t) * 2, 5, 6], keyTarget: [300, 0, 0], keyAngle: .7, rim: 2.4, rimCol: 0xffc070, rimPos: [300 + 4, 3, 2], fill: 0, fillCol: 0x8fb0ff, fillPos: [300 - 6, 3, 5], env: .14, exp: 1.0});
  sheen.material.opacity = .22 * Math.max(0, 1 - Math.abs(t - 61.7) / .5);
  setCam(V3(300 + Math.sin(t * .4) * .3, lerp(.8, 0, sm((t - 60) / 2)), lerp(13, 11, sm((t - 60) / 4))), V3(300, 0, 0), 28, 0);
  finalPass.uniforms.flash.value = .55 * Math.max(0, 1 - (t - 60) / .22) * (t >= 60 ? 1 : 0);
  bloom.strength = .75 - .2 * sm((t - 60) / 3); bloom.threshold = .75;
});
/* 13 · PUSH THROUGH THE ICON INTO THE APP */
shot(64, 70, 'app', t => {
  voidBase(0x05030a); show(appPlane, iconG, ringG); floor.visible = false; iconPose(t, 1); drawApp(t);
  const u = sm5((t - 64) / 2.3), z = lerp(11, -.55, u), fade = 1 - sm((z - 1.8) / -1.8 * 0 + (1 - clamp((z + .4) / 2.4)) * 1.0);
  const op = clamp((z - .2) / 1.6); iconG.children.forEach(c => { if (c.material && c !== sheen) { c.material.opacity = op; } }); ringG.visible = op > .01; dabs.forEach(d => d.visible = op > .01); ring.material.transparent = true; ring.material.opacity = op; ringGold.material.transparent = true; ringGold.material.opacity = op;
  appPlane.material.opacity = sm((t - 64.7) / .5); appPlane.position.z = -6;
  lights({hemi: .1, key: 200, keyCol: 0xfff0d0, keyPos: [300 - 3, 5, 8], keyTarget: [300, 0, 0], keyAngle: .7, rim: 1.2, env: .3, exp: 1.05});
  const zz = t < 66.4 ? z : lerp(-.55, -1.15, sm((t - 66.4) / 3.6));
  setCam(V3(300, 0, zz), V3(300, 0, -6), lerp(30, 40, u), 0); bloom.strength = .5; bloom.threshold = .85;
  ring.material.opacity = op; if (t > 66) { ring.material.opacity = 1; ringGold.material.opacity = 1; }
});
/* 14 · HUB */
shot(70, 76, 'hub', t => {
  voidBase(0x05030a); show(ringG, floor); floor.visible = false; panels.forEach(p => p.visible = false); iconG.visible = false;
  ring.material.opacity = 1; ringGold.material.opacity = 1; ring.material.transparent = false; ringGold.material.transparent = false; ring.visible = true;
  ringG.scale.setScalar(.55); ringG.position.set(0, 0, 0); ringG.rotation.set(0, t * .6, 0); dabs.forEach((d, i) => { d.scale.setScalar(.2); d.visible = true; });
  drawMeter(t); meterPlane.visible = true; meterPlane.position.set(-5.9, -3.2, 0); meterPlane.scale.setScalar(.8);
  lights({hemi: .08, key: 320, keyCol: 0xfff0d0, keyPos: [300 - 3, 5, 8], keyTarget: [300, 0, 0], keyAngle: .8, rim: 1.6, rimCol: 0xffc070, rimPos: [300 + 4, 3, 2], fill: 40, fillCol: 0xffb060, fillPos: [300, 0, 3], env: .3, exp: 1.05});
  AG.forEach((a, i) => {
    const ap = elastic((t - (70.3 + i * .38)) / .7), ang = i / 6 * Math.PI * 2 + t * .35 + .3, R = 3.7, pos = V3(Math.cos(ang) * R * 1.35, Math.sin(ang) * R * .75, Math.sin(ang * 2) * .8);
    a.m.position.copy(pos); a.m.scale.setScalar(Math.max(.001, ap)); a.m.rotation.set(t * .8 + i, t * .6, 0); a.m.visible = ap > .01;
    a.halo.position.copy(pos); a.halo.scale.setScalar(Math.max(.001, ap) * (1 + .1 * Math.sin(t * 4 + i))); a.halo.lookAt(camera.position); a.halo.visible = ap > .01;
    const pa = a.line.geometry.attributes.position; pa.setXYZ(0, 0, 0, 0); pa.setXYZ(1, pos.x, pos.y, pos.z); pa.needsUpdate = true; a.line.visible = ap > .3; a.line.material.opacity = clamp(ap - .3);
    a.pulses.forEach((p, j) => { const q = ((t * .55 + i * .17 + j / 3) % 1); p.position.set(lerp(0, pos.x, 1 - q), lerp(0, pos.y, 1 - q), lerp(0, pos.z, 1 - q)); p.visible = ap > .6; p.scale.setScalar(.8 + .5 * Math.sin(q * 3.14)); });
  });
  setCam(V3(300, .1, lerp(12.5, 10.6, sm((t - 70) / 6))), V3(300, -.5, 0), 36, 0); updDust(voidDust, t, [0, .02, 0]); bloom.strength = .8; bloom.threshold = .72;
});
/* 15 · MONTAGE — five hard cuts, five camera angles */
shot(76, 81, 'montage', t => {
  voidBase(0x05030a); show(scrPlane, floor); floor.visible = false; drawMontage(t); lights({env: .05, exp: 1.1});
  const k = Math.min(4, Math.floor(t - 76)), lt = t - 76 - k, A = [[-.3, 3.1, 8.5, -.12, 0], [.4, 3.4, 8.0, .18, .02], [-.2, 2.6, 7.4, -.08, -.03], [.2, 3.0, 8.8, .25, .04], [0, 3.1, 7.0, 0, 0]][k];
  scrPlane.position.set(0, 3.1, 0); scrPlane.rotation.set(0, A[3] * .5, 0);
  setCam(V3(300 + A[0] + lt * .6, A[1], A[2] - lt * .8), V3(300, 3.1, 0), 36, A[4]); bloom.strength = .55; bloom.threshold = .85; updDust(voidDust, t, [0, .02, 0]);
});
/* 16 · LOFT golden hour, arc */
shot(81, 86, 'loft', t => {
  showWorld(loft); show(); bg(0x1a1018, .02); const u = (t - 81) / 5;
  lights({hemi: .45, hemiSky: 0xffd9a8, hemiGround: 0x3a2418, key: 900, keyCol: 0xffd09a, keyPos: [400 - 7, 4.5, -1.2], keyTarget: [400 + 1, 1.2, 1.2], keyAngle: .9, fill: 18, fillCol: 0xffb070, fillPos: [400 + 1, 2.4, -.4], rim: 2.6, rimCol: 0xffc690, rimPos: [400 - 6, 3, 2], env: .35, exp: 1.1});
  loftShaft.position.set(-6.5, 4.8, -1.5); loftShaft.lookAt(V3(400 + 1, 0, 1.5)); loftShaft.rotateX(Math.PI / 2);
  const a = lerp(-.2, .16, sm5(u));
  setCam(V3(400 + .6 + Math.sin(a) * 7.0, lerp(1.45, 1.75, u), Math.cos(a) * 7.0 - .4), V3(400 + .6, 1.7, -.6), 30, 0);
  maker.position.set(-.2, 0, 1.0); maker.rotation.y = lerp(.12, -.06, u) + Math.PI * 0; maker.position.y = 0;
  updDust(loftDust, t, [0, .02, 0]); bloom.strength = .6; bloom.threshold = .8;
});
/* 17 · END CARD */
shot(86, 90, 'end', t => {
  voidBase(0x05030a); show(ringG, iconG, floor); floor.visible = false; panels.forEach(p => p.visible = false); iconPose(t, 1);
  ring.material.transparent = false; ringGold.material.transparent = false; iconG.children.forEach(c => { if (c.material && c !== sheen) { c.material.opacity = 1; c.material.transparent = false; } });
  lights({hemi: .06, key: 480, keyCol: 0xfff0d0, keyPos: [300 - 3 + Math.sin(t * .7) * 2, 5, 8], keyTarget: [300, 0, 0], keyAngle: .7, rim: 2.2, rimCol: 0xffc070, rimPos: [300 + 4, 3, 2], fill: 0, fillCol: 0x8fb0ff, fillPos: [300 - 6, 3, 5], env: .2, exp: 1.0});
  const u = (t - 86) / 4, s = lerp(.56, .5, sm5(u)); iconG.scale.setScalar(s); ringG.scale.setScalar(s * .98);
  iconG.position.set(0, lerp(2.2, 2.45, sm5(u)), 0); ringG.position.set(0, iconG.position.y, .05);
  setCam(V3(300, 1.2, 12), V3(300, 1.1, 0), 30, 0); bloom.strength = .6; bloom.threshold = .7;
  iconG.visible = true; ringG.visible = true; dabs.forEach(d => d.visible = true); ring.visible = true; sheen.material.opacity = .1 * Math.max(0, 1 - Math.abs(t - 86.6) / .5);
});

/* ═════════════ OVERLAY: subtitles, titles, ticker, end card ═════════════ */
const out = cvs(W, H), og = out.getContext('2d');
const VO = [[1.3, 3.8, 'Before there were masterpieces...'], [5.2, 9.05, '...there was always one thing between the artist and the work.'], [9.6, 11.2, 'The palette.'], [14.5, 19.3, 'It never made the art. It made the art possible.'], [20.8, 24, 'And now your brushes can think.'], [28.4, 31.2, 'But every brush came with a bill.'], [32.7, 34.4, 'Twenty-four tools...'], [38.5, 42.7, '...five agents, each learning the same tools from scratch.'], [44.1, 48.15, "And somehow, you're out of tokens by noon."], [52.4, 54.4, 'What if all of it...'], [60.6, 62.35, '...lived in one place?'], [64.6, 68.25, 'Palette. One folder every agent can read.'], [69.9, 77.4, 'Your agents, and your own open models. They all read the same skills. Nothing rewritten. Nothing wasted.'], [77.6, 82.95, 'Every feature of the tools you pay for. Not just the slice an MCP can reach.'], [83.4, 85.75, 'The palette was never the art.'], [87.0, 88.6, "It's the bridge."]];
function wrap(g, text, maxW) { const w = text.split(' '), L = []; let l = ''; w.forEach(x => { const n = l ? l + ' ' + x : x; if (g.measureText(n).width > maxW && l) { L.push(l); l = x; } else l = n; }); L.push(l); return L; }
function overlay(t) {
  og.drawImage(renderer.domElement, 0, 0, W, H);
  og.save(); og.scale(S, S); const w = 1920, h = 1080;
  // subtitles
  const v = VO.find(([a, b]) => t >= a && t < b);
  if (v) { const al = Math.min(1, (t - v[0]) / .3, (v[1] - t) / .3); og.globalAlpha = clamp(al); og.font = '500 38px Instr'; og.textAlign = 'center'; og.textBaseline = 'alphabetic'; const L = wrap(og, v[2], 1300), y0 = (t < 28 || t >= 76 ? 1000 : 1005) - (L.length - 1) * 50; L.forEach((l, i) => { og.fillStyle = 'rgba(0,0,0,.55)'; og.fillText(l, w / 2 + 2, y0 + i * 50 + 3); og.fillStyle = '#F4EDE0'; og.fillText(l, w / 2, y0 + i * 50); }); og.globalAlpha = 1; }
  // "PALETTE" title, shot 3
  if (t >= 10.2 && t < 14) { const a = clamp((t - 10.2) / 1.0) * (1 - clamp((t - 13.5) / .5)); og.globalAlpha = a; og.fillStyle = '#E8B04B'; og.font = '600 120px Cormorant'; og.textAlign = 'center'; og.letterSpacing = '36px'; og.fillText('PALETTE', w / 2 + 18, 190); og.letterSpacing = '0px'; og.globalAlpha = 1; }
  // running total
  if (t >= 32.4 && t < 44.5) { const k = sm((t - 32.4) / 3.2), a = clamp((t - 32.4) / .4) * (1 - clamp((t - 44) / .5)); og.globalAlpha = a; og.textAlign = 'right'; og.font = '500 54px Mono'; og.fillStyle = '#E8567C'; og.shadowColor = '#E8567C'; og.shadowBlur = 22; og.fillText('$' + Math.round(TOTAL * k).toLocaleString() + ' / month', w - 70, 96); og.shadowBlur = 0; og.globalAlpha = 1; }
  // shot 8 caption chips
  if (t >= 38 && t < 44) { og.globalAlpha = .8; og.font = '500 26px Mono'; og.textAlign = 'left'; og.fillStyle = '#A79FB5'; og.fillText('skill_gmail.md   ×5 agents   ×every session', 70, 96); og.globalAlpha = 1; }
  // ~/Palette
  if (t >= 66.2 && t < 70) { const a = sm((t - 66.2) / .6) * (1 - sm((t - 69.4) / .5)); og.globalAlpha = a; og.textAlign = 'center'; og.font = '500 44px Mono'; og.fillStyle = '#E8B04B'; og.fillText('~/Palette', w / 2, 120); og.globalAlpha = 1; }
  if (t >= 70.4 && t < 76) { const a = sm((t - 70.4) / .6) * (1 - sm((t - 75.4) / .5)); og.globalAlpha = a; og.textAlign = 'center'; og.font = '600 74px Cormorant'; og.fillStyle = '#F4EDE0'; og.fillText('One interface. Every agent.', w / 2, 150); og.globalAlpha = 1; }
  if (t >= 76.2 && t < 81) { const a = sm((t - 76.2) / .4) * (1 - sm((t - 80.6) / .4)); og.globalAlpha = a; og.textAlign = 'left'; og.font = '500 30px Mono'; og.fillStyle = '#E8B04B'; og.fillText('Full outlet coverage · scored per outlet', 70, 96); og.globalAlpha = 1; }
  // end card
  if (t >= 86.3) {
    const a = sm((t - 86.3) / .9); og.globalAlpha = a; og.textAlign = 'center'; og.fillStyle = '#E8B04B'; og.font = '600 150px Cormorant'; og.letterSpacing = '38px'; const word = 'PALETTE', y = 790;
    og.shadowColor = 'rgba(232,176,75,.55)'; og.shadowBlur = 40; og.fillText(word, w / 2 + 19, y); og.shadowBlur = 0; og.letterSpacing = '0px';
    og.font = 'italic 600 56px Cormorant'; og.fillStyle = '#F4EDE0'; og.globalAlpha = sm((t - 87.1) / .8); og.fillText('The bridge to your magnum opus.', w / 2, 880);
    og.font = '500 30px Mono'; og.fillStyle = '#A79FB5'; og.globalAlpha = sm((t - 87.7) / .8); og.fillText('palette.app  ·  coming soon', w / 2, 950);
    // the button: a gold drip leaves the last "E"
    og.globalAlpha = 1; og.letterSpacing = '38px'; og.font = '600 150px Cormorant'; const full = og.measureText(word).width - 38, ex = w / 2 + 19 - full / 2 + full - 42; og.letterSpacing = '0px';
    const dt = t - 88.35; if (dt > 0) { const len = easeOut(dt / .5) * 60, fall = dt > .5 ? Math.pow((dt - .5) / .7, 2) * 130 : 0; og.fillStyle = '#E8B04B'; og.shadowColor = '#E8B04B'; og.shadowBlur = 18; og.beginPath(); og.roundRect(ex - 5, y + 8, 10, len, 5); og.fill(); og.beginPath(); og.ellipse(ex, y + 8 + len + fall, 11 * (1 - clamp(fall / 160) * .3), 15, 0, 0, 7); og.fill(); og.shadowBlur = 0; }
  }
  og.restore();
}

/* ═════════════ V2 UPGRADES ═════════════ */
let SUB = 0;
renderer.shadowMap.enabled = true; renderer.shadowMap.autoUpdate = false; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.0004; key.shadow.normalBias = .02; key.shadow.camera.near = .3; key.shadow.camera.far = 60;

/* image-based lighting */
ENVX.warm = pmrem.fromEquirectangular(A.hdrWarm).texture;
ENVX.sun = pmrem.fromEquirectangular(A.hdrSun).texture;
ENVX.night = pmrem.fromEquirectangular(A.hdrNight).texture;
const PANO_BG = new THREE.Texture(A.pano); PANO_BG.colorSpace = THREE.SRGBColorSpace; PANO_BG.mapping = THREE.EquirectangularReflectionMapping; PANO_BG.needsUpdate = true;
ENVX.pano = pmrem.fromEquirectangular(PANO_BG).texture;

/* plate helpers */
function imgTex(img, blur = 0) { const c = cvs(img.width, img.height), g = c.getContext('2d'); if (blur) { g.filter = `blur(${blur}px)`; const m = blur * 3; g.drawImage(img, -m, -m, img.width + 2 * m, img.height + 2 * m); } else g.drawImage(img, 0, 0); return ctex(c); }
// Rebuild a photo as geometry seen from a level reference camera at height h:
// pixels below the floor line land on the y=0 floor plane, pixels above it on a vertical back wall.
function roomPlate(tex, {h = 1.6, vWall = .3, fov = 60, gain = 1.4, near = .8} = {}) {
  const asp = 16 / 9, th = Math.tan(fov * Math.PI / 360), g = new THREE.PlaneGeometry(1, 1, 160, 120), p = g.attributes.position, uv = g.attributes.uv, dWall = h / (-(2 * vWall - 1) * th);
  for (let i = 0; i < p.count; i++) { const u = uv.getX(i), v = uv.getY(i), nx = 2 * u - 1, ny = 2 * v - 1; let d = v < vWall ? h / (-ny * th) : dWall; d = Math.max(near, Math.min(d, dWall)); p.setXYZ(i, nx * th * asp * d, h + ny * th * d, -d); }
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({map: tex, fog: false, color: new THREE.Color(gain, gain, gain)})); m.frustumCulled = false; m.userData.noShadow = true; return m;
}
const flatPlate = (tex, w, gain = 1) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, w * 9 / 16), new THREE.MeshBasicMaterial({map: tex, fog: false, color: new THREE.Color(gain, gain, gain)})); m.userData.noShadow = true; return m; };
function normalFromImg(img, k = 3.2) {
  const w = img.width, h = img.height, c = cvs(w, h), g = c.getContext('2d'); g.drawImage(img, 0, 0);
  const d = g.getImageData(0, 0, w, h).data, L = new Float32Array(w * h); for (let i = 0; i < w * h; i++) L[i] = (d[i * 4] * .3 + d[i * 4 + 1] * .59 + d[i * 4 + 2] * .11) / 255;
  const o = g.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const l = L[y * w + Math.max(0, x - 1)], r = L[y * w + Math.min(w - 1, x + 1)], u = L[Math.max(0, y - 1) * w + x], dn = L[Math.min(h - 1, y + 1) * w + x], nx = (l - r) * k, ny = (dn - u) * k, n = Math.hypot(nx, ny, 1), i = (y * w + x) * 4; o.data[i] = (nx / n * .5 + .5) * 255; o.data[i + 1] = (ny / n * .5 + .5) * 255; o.data[i + 2] = (1 / n * .5 + .5) * 255; o.data[i + 3] = 255; }
  g.putImageData(o, 0, 0); return {tex: new THREE.CanvasTexture(c), L, w, h};
}

/* ── CAVE: real rock photo + derived normals; the handprint is painted INTO the rock shader ── */
const HU = {value: 0};
{
  const wall = cave.children[0], col = imgTex(A.cave), nm = normalFromImg(A.cave);
  [col, nm.tex].forEach(t => { t.wrapS = t.wrapT = THREE.MirroredRepeatWrapping; t.repeat.set(2, 2.17); });
  const p = wall.geometry.attributes.position, uv = wall.geometry.attributes.uv, mir = x => { const f = x % 2; return f < 1 ? f : 2 - f; };
  for (let i = 0; i < p.count; i++) { const u = mir(uv.getX(i) * 2), v = mir(uv.getY(i) * 2.17), px = Math.min(nm.w - 1, u * nm.w | 0), py = Math.min(nm.h - 1, (1 - v) * nm.h | 0); p.setZ(i, p.getZ(i) + (nm.L[py * nm.w + px] - .5) * .32); }
  wall.geometry.computeVertexNormals();
  const mat = new THREE.MeshStandardMaterial({map: col, normalMap: nm.tex, normalScale: new THREE.Vector2(1.5, 1.5), roughness: .9, color: 0xc8b8a4});
  mat.onBeforeCompile = sh => {
    Object.assign(sh.uniforms, {handMap: {value: handMat.map}, handOp: HU, handRect: {value: new THREE.Vector4(.4444, .3477, .1444, .2955)}});
    sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\nvarying vec2 vHUv;').replace('#include <uv_vertex>', '#include <uv_vertex>\nvHUv = uv;');
    sh.fragmentShader = sh.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec2 vHUv;uniform sampler2D handMap;uniform float handOp;uniform vec4 handRect;')
      .replace('#include <map_fragment>', `#include <map_fragment>
      vec2 huv=(vHUv-handRect.xy)/handRect.zw;
      if(huv.x>0.&&huv.x<1.&&huv.y>0.&&huv.y<1.){vec4 hc=texture2D(handMap,huv);diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*.3+hc.rgb*vec3(.78,.62,.55),hc.a*handOp);}`);
  };
  wall.material = mat; hand.visible = false; hand.userData.hide = true;
}

/* ── STUDIO: the palette IS the photo (traced to its outline), rooms are projected plates ── */
{
  const pm = paletteG.children[0], pts = [], cx = 397, cy = 395, rx = 312, ry = 246;
  for (let i = 0; i <= 180; i++) { const a = i / 180 * Math.PI * 2, deg = a * 180 / Math.PI; let x = cx + Math.cos(a) * rx; const y = cy + Math.sin(a) * ry; if (deg > 150 && deg < 205) x += 125 * Math.pow(Math.sin(Math.PI * (deg - 150) / 55), 1.2); pts.push(new THREE.Vector2((x - 400) / 250, -(y - 400) / 250)); }
  const s = new THREE.Shape(pts), hole = new THREE.Path(); hole.absarc((272 - 400) / 250, (400 - 315) / 250, 45 / 250, 0, Math.PI * 2, true); s.holes.push(hole);
  pm.geometry = new THREE.ExtrudeGeometry(s, {depth: .06, bevelEnabled: true, bevelThickness: .02, bevelSize: .02, bevelSegments: 4, curveSegments: 48});
  const pt = imgTex(A.palette); pt.repeat.set(.3125, .3125); pt.offset.set(.5, .5);
  pm.material = [new THREE.MeshPhysicalMaterial({map: pt, roughness: .5, clearcoat: .45, clearcoatRoughness: .35}), new THREE.MeshStandardMaterial({color: 0x6a4222, roughness: .6})];
  blobMeshes.forEach(b => b.visible = false); blobMeshes[1].position.set(.48, .68, .07);   // brush dips into the photo's blue
  thumb.position.set(-.512 + .72, .34 + .12, 0); thumb.visible = false; thumb.userData.hide = true;
  table.visible = false; sBack.visible = false; easel.visible = false;
}
const studioPlate = roomPlate(imgTex(A.studio, 3), {h: 2.0, vWall: .236, fov: 55, gain: 1.55}); studioPlate.position.set(.3, -1.6, 4.4); studio.add(studioPlate);
const atelierPlate = roomPlate(imgTex(A.atelier, 4), {h: 2.0, vWall: .3, fov: 55, gain: 1.35}); atelierPlate.position.set(.3, -1.6, 4.4); studio.add(atelierPlate);
const gardenPlate = flatPlate(imgTex(A.garden, 6), 18, 1.25); gardenPlate.position.set(0, .8, -7); studio.add(gardenPlate);

/* ── DESK: night-room plate + a scanned human face lit by the screen ── */
const nightPlate = roomPlate(imgTex(A.night, 2), {h: 2.2, vWall: .31, fov: 60, gain: 1.7}); nightPlate.position.set(0, -.8, 6.5); desk.add(nightPlate);
desk.children[1].visible = false; desk.children[1].userData.hide = true;      // v1 back wall
const headG = new THREE.Group(); desk.add(headG);
{
  const hm = A.head.scene;
  hm.traverse(o => { if (o.isMesh) o.material = new THREE.MeshPhysicalMaterial({map: A.headCol, color: 0xffcdb0, normalMap: A.headNrm, roughness: .46, sheen: .6, sheenColor: new THREE.Color(0xff9e80), sheenRoughness: .45, clearcoat: .12, clearcoatRoughness: .5}); });
  const box = new THREE.Box3().setFromObject(hm), sz = box.getSize(V3(0, 0, 0)), c = box.getCenter(V3(0, 0, 0)), k = .24 / sz.x;
  hm.scale.setScalar(k); hm.position.copy(c.multiplyScalar(-k)); headG.add(hm);
  headG.position.set(-1.0, 1.6, 2.6); headG.rotation.set(.08, 2.78, 0); headG.updateMatrixWorld(true);
  headG.userData.c = new THREE.Box3().setFromObject(headG).getCenter(V3(0, 0, 0)); headG.visible = false;
}

/* ── VOID: glass UI slabs, liquid metaball paint on the ring ── */
panels.forEach(p => { const body = new THREE.Mesh(new RoundedBoxGeometry(1.68, 1.15, .05, 3, .05), new THREE.MeshPhysicalMaterial({color: 0x0d0a14, roughness: .06, metalness: .3, clearcoat: 1, clearcoatRoughness: .04})); body.position.z = -.035; p.add(body); p.userData.m.position.z = .002; p.userData.glow.position.z = -.07; });
wallBackdrop.visible = false; wallBack.visible = false;
const COLS = PAL.map(c => new THREE.Color(c));
const goo = new MarchingCubes(76, new THREE.MeshPhysicalMaterial({vertexColors: true, roughness: .18, clearcoat: 1, clearcoatRoughness: .06}), false, true, 90000);
goo.scale.setScalar(2.75); ringG.add(goo);
function updateGoo(t) {
  goo.reset();
  dabs.forEach((d, i) => { const s = d.scale.x / .2; if (s <= .01) return; const a = d.userData.a + Math.sin(t * .9 + i) * .035, rr = 2.2 + Math.sin(t * 1.3 + i * 2.1) * .06, z = .27 + Math.sin(t * 2 + i) * .03;
    goo.addBall(Math.cos(a) * rr / 5.5 + .5, Math.sin(a) * rr / 5.5 + .5, z / 5.5 + .5, .27 * Math.min(s, 1.35), 40, COLS[i % 5]);
    if (s > .5) goo.addBall(Math.cos(a + .11) * rr / 5.5 + .5, Math.sin(a + .11) * rr / 5.5 + .5, (z - .05) / 5.5 + .5, .1 * Math.min(s, 1), 40, COLS[i % 5]); });
  goo.update();
}

{ const c = cvs(512, 512), g = c.getContext('2d'), gr = g.createLinearGradient(0, 0, 512, 512); gr.addColorStop(0, 'rgba(255,255,255,0)'); gr.addColorStop(.46, 'rgba(255,255,255,0)'); gr.addColorStop(.5, 'rgba(255,250,235,1)'); gr.addColorStop(.54, 'rgba(255,255,255,0)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 512, 512);
  const gt = new THREE.CanvasTexture(c); gt.wrapS = gt.wrapT = THREE.ClampToEdgeWrapping; sheen.material.map = gt; sheen.material.needsUpdate = true; sheen.scale.setScalar(.8); }
const glint = t => { const k = clamp((t - 61.1) / 1.1); sheen.material.map.offset.set(lerp(-.7, .7, k), 0); sheen.material.opacity = k > 0 && k < 1 ? .22 * Math.sin(k * Math.PI) : 0; };

/* ── LOFT: golden-hour plate, the masterpiece, a shadow catcher ── */
{
  loft.children.forEach(o => { if (o !== paintScreen && o !== maker && o !== loftShaft && o !== loftDust) { o.visible = false; o.userData.hide = true; } });
  const lp = roomPlate(imgTex(A.loft, 1.5), {h: 1.7, vWall: .34, fov: 60, gain: 1.5}); lp.position.set(.6, 0, 8); loft.add(lp);
  const mt = imgTex(A.masterpiece); paintScreen.material[4] = new THREE.MeshStandardMaterial({map: mt, roughness: .75, emissive: 0xffffff, emissiveMap: mt, emissiveIntensity: .35});
  paintScreen.position.set(1.0, 1.85, -.7); paintScreen.scale.setScalar(.62);
  const catcher = new THREE.Mesh(new THREE.PlaneGeometry(30, 30), new THREE.ShadowMaterial({opacity: .55})); catcher.rotation.x = -Math.PI / 2; catcher.position.y = .002; catcher.receiveShadow = true; catcher.userData.noShadow = true; loft.add(catcher); catcher.userData.catcher = true;
}

/* shadows: only lit surfaces cast/receive */
scene.traverse(o => { if (o.isMesh && !o.userData.noShadow) { const m = Array.isArray(o.material) ? o.material[0] : o.material; const lit = m && (m.isMeshStandardMaterial || m.isMeshPhysicalMaterial); o.castShadow = lit; o.receiveShadow = lit; } });
goo.castShadow = true; goo.receiveShadow = true;

/* ── shot overrides (wrap v1 choreography) ── */
const reshot = (name, wrap) => { const s = SH.find(x => x.name === name); s.fn = wrap(s.fn); };
const plates = [studioPlate, atelierPlate, gardenPlate];
reshot('studio', f => t => { f(t); thumb.visible = false; plates.forEach(p => p.visible = false); studioPlate.visible = true; table.visible = sBack.visible = easel.visible = false; bg(0x0a0605); scene.fog = null; });
reshot('hero', f => t => { f(t); const ph = t < 11.2 ? 0 : t < 12.7 ? 1 : 2; plates.forEach(p => p.visible = false); [gardenPlate, studioPlate, atelierPlate][ph].visible = true; easel.visible = table.visible = sBack.visible = false; scene.fog = null; });
const deskCommon = () => { nightPlate.visible = true; headG.visible = false; scene.fog = null; };
['desk-pull', 'desk-windows'].forEach(n => reshot(n, f => t => { f(t); deskCommon(); }));
reshot('desk-push', f => t => {
  f(t); deskCommon();
  if (t < 24.5) {                                     // the face: "and now your brushes can think"
    person.visible = false; headG.visible = true; nightPlate.visible = false; bg(0x04060c);
    const u = sm((t - 20) / 4.5), F = V3(Math.sin(2.78), 0, Math.cos(2.78)), Sd = V3(-F.z, 0, F.x), anc = headG.userData.c.clone().add(V3(200, 0, 0)).addScaledVector(F, .07).add(V3(0, .055, 0));
    setCam(anc.clone().addScaledVector(F, lerp(.36, .28, u)).addScaledVector(Sd, lerp(.26, .2, u)).add(V3(0, .025, 0)), anc, 26, .015);
    lights({hemi: .02, hemiSky: 0x223355, key: 110, keyCol: 0xffb35a, keyPos: [200 - 2.6, 2.0, 3.6], keyTarget: [200 - 1, 1.6, 2.6], keyAngle: .5, fill: 9, fillCol: 0xc8dcff, fillPos: [200 - .2, 1.3, .6], rim: .25, rimCol: 0x6f8fff, rimPos: [200 + 3, 3, -3], env: .05, exp: 1.15});
  }
});
reshot('icon', f => t => { f(t); glint(t); key.intensity = 110; if (Q.get('dbg') === 'env0') scene.environmentIntensity = 0; if (Q.get('dbg') === 'nolight') { key.intensity = 0; rim.intensity = 0; } if (Q.get('dbg') === 'nosheen') sheen.visible = false; if (Q.get('dbg') === 'nobody') iconG.children[1].visible = false; if (Q.get('dbg') === 'nobg') scene.background = new THREE.Color(0); });
reshot('end', f => t => { f(t); sheen.material.opacity = 0; });
reshot('drop', f => t => { f(t); scene.background = new THREE.Color(0); scene.backgroundBlurriness = 0; });
reshot('loft', f => t => {
  f(t); loft.children.forEach(o => { if (o.userData.hide) o.visible = false; });
  maker.visible = false;
  lights({hemi: .35, hemiSky: 0xffd9a8, hemiGround: 0x3a2418, key: 700, keyCol: 0xffc888, keyPos: [400 + 4.5, 5, -6.5], keyTarget: [400 - .3, 1, 1.4], keyAngle: .7, fill: 10, fillCol: 0xffb070, fillPos: [400 - 2, 2.4, 3], rim: 2.2, rimCol: 0xffc690, rimPos: [400 + 3, 4, -6], env: .3, exp: 1.05});
  loftShaft.position.set(3.5, 5, -5.5); loftShaft.lookAt(V3(400 - 1, 0, 2)); loftShaft.rotateX(Math.PI / 2); scene.fog = null;
});

/* ═════════════ timeline driver: subframe accumulation ═════════════ */
const APS = {cave: .02, studio: .022, hero: .03, 'desk-pull': .02, 'desk-push': .008, 'desk-windows': .004, wall: .05, terminals: .006, meter: .006, drop: .018, collapse: .04, icon: .012, app: 0, hub: .03, montage: .004, loft: .03, end: .008};
const NSUB = +Q.get('n') || 6, SHUT = .5 / FPS;
const rtScene = new THREE.WebGLRenderTarget(W, H, {type: THREE.HalfFloatType}), rtAcc = new THREE.WebGLRenderTarget(W, H, {type: THREE.HalfFloatType});
const accQuad = new FullScreenQuad(new THREE.ShaderMaterial({uniforms: {tex: {value: null}, w: {value: 1}}, vertexShader: `varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}`, fragmentShader: `uniform sampler2D tex;uniform float w;varying vec2 vUv;void main(){gl_FragColor=vec4(texture2D(tex,vUv).rgb*w,w);}`, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneFactor, depthTest: false, depthWrite: false}));
const halton = (i, b) => { let f = 1, r = 0; while (i > 0) { f /= b; r += f * (i % b); i = Math.floor(i / b); } return r; };
const vog = (k, n) => { const r = Math.sqrt((k + .5) / n), a = k * 2.39996; return [r * Math.cos(a), r * Math.sin(a)]; };
const _setCam = setCam;
const softCuts = [[5, .22], [9, .3], [11.2, .35], [12.7, .35], [14, .25], [24.5, .22], [52, .3], [70, .25], [81, .35], [86, .35]];
const barsAt = t => { const k = t < 27.6 ? 1 : t < 28.3 ? 1 - sm((t - 27.6) / .7) : t < 75.5 ? 0 : t < 76.2 ? sm((t - 75.5) / .7) : 1; return k * .105; };
const camR = V3(0, 0, 0), camU = V3(0, 0, 0);
window.setFrame = f => {
  const t = f / FPS, s = SH.find(s => t >= s.a && t < s.b) || SH[SH.length - 1], ap = APS[s.name] ?? .01;
  renderer.setRenderTarget(rtAcc); renderer.setClearColor(0x000000, 0); renderer.clear();
  let flash = 0;
  for (let k = 0; k < NSUB; k++) {
    SUB = k; const ts = Math.min(s.b - 1e-4, Math.max(s.a, t + ((k + .5) / NSUB - .5) * SHUT)); time_ = ts;
    finalPass.uniforms.flash.value = 0; groups.forEach(g => g.visible = false); person.visible = true; dabs.forEach(d => d.visible = true);
    camera.userData.focus = null;
    s.fn(ts);
    flash = Math.max(flash, finalPass.uniforms.flash.value);
    HU.value = handMat.opacity; hand.visible = false;
    const gooOn = ringG.visible && dabs.some(d => d.visible && d.scale.x > .002); dabs.forEach(d => d.visible = false);
    goo.visible = gooOn; if (gooOn && k === 0) updateGoo(ts);
    goo.material.transparent = ring.material.transparent; goo.material.opacity = ring.material.transparent ? ring.material.opacity : 1;
    // thin-lens aperture sample around the focus point + sub-pixel jitter + area-light jitter
    const [vx, vy] = vog(k, NSUB), foc = camera.userData.focus;
    if (foc && ap > 0) { camera.updateMatrixWorld(); camR.setFromMatrixColumn(camera.matrixWorld, 0); camU.setFromMatrixColumn(camera.matrixWorld, 1); camera.position.addScaledVector(camR, vx * ap).addScaledVector(camU, vy * ap); camera.lookAt(foc); }
    camera.setViewOffset(W, H, halton(k + 1, 2) - .5, halton(k + 1, 3) - .5, W, H);
    renderer.shadowMap.needsUpdate = k === 0;
    renderer.setRenderTarget(rtScene); renderer.setClearColor(0x000000, 1); renderer.clear(); renderer.render(scene, camera);
    camera.clearViewOffset();
    accQuad.material.uniforms.tex.value = rtScene.texture; accQuad.material.uniforms.w.value = 1 / NSUB;
    const ac = renderer.autoClear; renderer.autoClear = false; renderer.setRenderTarget(rtAcc); accQuad.render(renderer); renderer.autoClear = ac;
  }
  SUB = 0; time_ = t;
  let fade = 0;
  softCuts.forEach(([c, w]) => { if (w > 0) fade = Math.max(fade, 1 - clamp(Math.abs(t - c) / w)); });
  if (t < .7) fade = Math.max(fade, 1 - t / .7);
  if (t > 48 && t < 49.2) fade = 1;
  if (t >= 47.85 && t < 48) fade = 1;
  if (t > 89.3) fade = Math.max(fade, sm((t - 89.3) / .7));
  if (t >= 60 && t < 60.25) flash = Math.max(flash, .6 * (1 - (t - 60) / .25));
  const U = finalPass.uniforms;
  U.flash.value = flash; U.fade.value = fade; U.bars.value = barsAt(t); U.seed.value = f * .731 % 97;
  U.ca.value = .35 + (t >= 60 && t < 61 ? 3 * (1 - (t - 60)) : 0) + (t >= 46.3 && t < 46.8 ? 4 : 0);
  U.weave.value.set(Math.sin(f * 1.7) * .00025 + Math.sin(f * .31) * .0002, Math.cos(f * 2.3) * .0003);
  U.streak.value = (t >= 28 && t < 48) ? .6 : 1;
  renderer.setRenderTarget(null); texPass.map = rtAcc.texture; composer.render();
  overlay(t);
  return out.toDataURL('image/jpeg', .93);
};
// every shot's setCam also records the focus point for the thin-lens sampler
window.FILM = {FPS, DUR, W, H, NSUB, shots: SH.map(s => [s.a, s.b, s.name])};
window.__ready = true;
