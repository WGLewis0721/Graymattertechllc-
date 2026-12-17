"""Builds film2.js (v2 renderer) from film.js (v1 choreography).
v2 adds: subframe accumulation (true DOF, shutter motion blur, AA, area-light soft shadows),
AI-generated plates projected onto room geometry (2.5D), photo-mapped palette, HDRI/panorama IBL,
scanned human head, metaball liquid paint, glass UI panels, anamorphic lens + grade, real VO captions."""
import re
src = open('film.js').read()

def rep(a, b, count=1):
    global src
    assert a in src, 'ANCHOR NOT FOUND: ' + a[:90]
    src = src.replace(a, b, count)

def rep_re(pat, b):
    global src
    new, n = re.subn(pat, lambda m: b, src, count=1, flags=re.S)
    assert n == 1, 'REGEX NOT FOUND: ' + pat[:90]
    src = new

# ── imports ─────────────────────────────────────────────────────────
rep("import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';",
"""import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {TexturePass} from 'three/addons/postprocessing/TexturePass.js';
import {FullScreenQuad} from 'three/addons/postprocessing/Pass.js';
import {HDRLoader} from 'three/addons/loaders/HDRLoader.js';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {MarchingCubes} from 'three/addons/objects/MarchingCubes.js';""")

# ── asset loading right after fonts ─────────────────────────────────
rep("""await Promise.all(fonts.map(async ([n, u, w, st]) => { const f = new FontFace(n, `url(${u})`, {weight: w, style: st}); await f.load(); document.fonts.add(f); }));""",
"""await Promise.all(fonts.map(async ([n, u, w, st]) => { const f = new FontFace(n, `url(${u})`, {weight: w, style: st}); await f.load(); document.fonts.add(f); }));

/* ── v2 assets: AI plates (Magnific), CC0 HDRIs (Poly Haven via three.js repo), scanned head (CC-BY) ── */
const A = {};
const loadImg = u => new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = () => rej(new Error('img ' + u)); i.src = u; });
const TL = new THREE.TextureLoader();
await Promise.all([
  ...['cave', 'studio', 'palette', 'garden', 'atelier', 'night', 'loft', 'masterpiece', 'pano'].map(async n => { A[n] = await loadImg(`/assets/plates/${n}.jpg`); }),
  ...[['hdrWarm', 'venice_sunset_1k'], ['hdrSun', 'blouberg_sunrise_2_1k'], ['hdrNight', 'moonless_golf_1k']].map(async ([k, f]) => { const h = await new HDRLoader().loadAsync(`/assets/hdr/${f}.hdr`); h.mapping = THREE.EquirectangularReflectionMapping; A[k] = h; }),
  (async () => { A.head = await new GLTFLoader().loadAsync('/assets/head/LeePerrySmith.glb'); })(),
  (async () => { A.headCol = await TL.loadAsync('/assets/head/Map-COL.jpg'); A.headCol.colorSpace = THREE.SRGBColorSpace; A.headCol.flipY = false; A.headNrm = await TL.loadAsync('/assets/head/Infinite-Level_02_Tangent_SmoothUV.jpg'); A.headNrm.flipY = false; })(),
]);""")

# ── env intensity multiplier per world ──────────────────────────────
rep("const lights = (o = {}) => {", "let ENVK = 1, ENVX = {};\nconst lights = (o = {}) => {")
rep("scene.environmentIntensity = o.env ?? .2;", "scene.environmentIntensity = (o.env ?? .2) * ENVK;")
rep("const showWorld = w => groups.forEach(g => g.visible = g === w);",
"""const roomEnv0 = scene.environment;
const showWorld = w => { groups.forEach(g => g.visible = g === w); scene.environment = w === cave ? roomEnv0 : w === studio ? ENVX.warm : w === desk ? ENVX.night : w === loft ? ENVX.sun : ENVX.pano; ENVK = w === cave ? 1 : w === studio ? 1.6 : w === desk ? 3 : w === loft ? 1.3 : 2.2; scene.backgroundBlurriness = 0; scene.backgroundIntensity = 1; };""")

# ── composer: accumulation buffer replaces the direct scene render ──
rep("composer.addPass(new RenderPass(scene, camera));", "const texPass = new TexturePass(null); composer.addPass(texPass);")

# ── final lens/grade pass ───────────────────────────────────────────
rep_re(r"const finalPass = new ShaderPass\(\{.*?\n\}\);\ncomposer\.addPass\(finalPass\);",
r"""const finalPass = new ShaderPass({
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
composer.addPass(finalPass);""")

# ── 2D screens: redraw only on the first subframe of a frame ────────
for fn in ['drawMonitor', 'drawTerminals', 'drawBigMeter', 'drawMontage', 'drawApp', 'drawMeter']:
    rep(f"function {fn}(t) {{", f"function {fn}(t) {{ if (SUB > 0) return;")

rep("camera.lookAt(l); camera.updateProjectionMatrix(); };", "camera.lookAt(l); camera.updateProjectionMatrix(); camera.userData.focus = l.clone(); };")

# ── studio framing tuned for the photo palette and the plate behind it ──
rep("const paletteTilt = (t, spin) => { paletteG.rotation.set(-1.0 + .05 * Math.sin(t * .4), spin, .22); paletteG.position.set(0, -.55, 0); paletteG.updateMatrixWorld(true); };",
    "const paletteTilt = (t, spin) => { paletteG.rotation.set(-.5 + .03 * Math.sin(t * .4), spin * .5, .16); paletteG.position.set(0, -.1, 0); paletteG.updateMatrixWorld(true); };")
rep("setCam(V3(100 + lerp(-1.9, -.7, sm(u)), lerp(1.0, .55, sm(u)), lerp(3.7, 2.55, sm(u))), V3(100 - .15, -.55, 0), lerp(36, 30, u), -.04 + .03 * u);",
    "setCam(V3(100 + lerp(-1.4, -.45, sm(u)), lerp(.75, .4, sm(u)), lerp(3.6, 2.35, sm(u))), V3(100 - .1, -.12, 0), lerp(34, 28, u), -.03 + .02 * u);")
# loft camera: a shorter arc keeps the projected plate honest
rep("const a = lerp(-.7, .55, sm5(u));\n  setCam(V3(400 + Math.sin(a) * 7.5, lerp(1.5, 1.9, u), Math.cos(a) * 7.5 + 1.0), V3(400 + .6, 1.8, -.4), 32, 0);",
    "const a = lerp(-.2, .16, sm5(u));\n  setCam(V3(400 + .6 + Math.sin(a) * 7.0, lerp(1.45, 1.75, u), Math.cos(a) * 7.0 - .4), V3(400 + .6, 1.7, -.6), 30, 0);")
rep("voidBase = (c = 0x07050c) => { showWorld(voidG); bg(c, .012); hideVoid(); show(voidDust, wallBackdrop, wallBack); };",
    "voidBase = (c = 0x07050c) => { showWorld(voidG); scene.fog = null; hideVoid(); show(voidDust); scene.background = PANO_BG; scene.backgroundBlurriness = .5; scene.backgroundIntensity = .16; scene.backgroundRotation.set(0, 1.2, 0); };")

# ── VO captions follow the recorded ElevenLabs lines ────────────────
rep_re(r"const VO = \[\[1\.5.*?\]\];", """const VO = [[1.3, 3.8, 'Before there were masterpieces...'], [5.2, 9.05, '...there was always one thing between the artist and the work.'], [9.6, 11.2, 'The palette.'], [14.5, 19.3, 'It never made the art. It made the art possible.'], [20.8, 24, 'And now your brushes can think.'], [28.4, 31.2, 'But every brush came with a bill.'], [32.7, 34.4, 'Twenty-four tools...'], [38.5, 42.7, '...five agents, each learning the same tools from scratch.'], [44.1, 48.15, "And somehow, you're out of tokens by noon."], [52.4, 54.4, 'What if all of it...'], [60.6, 62.35, '...lived in one place?'], [64.6, 68.25, 'Palette. One folder every agent can read.'], [69.9, 77.4, 'Your agents, and your own open models. They all read the same skills. Nothing rewritten. Nothing wasted.'], [77.6, 82.95, 'Every feature of the tools you pay for. Not just the slice an MCP can reach.'], [83.4, 85.75, 'The palette was never the art.'], [87.0, 88.6, "It's the bridge."]];""")

# ── v2 world upgrades + accumulation driver (replace the v1 driver) ─
rep_re(r"/\* ═════════════ timeline driver ═════════════ \*/.*$", open('v2_block.js').read())
open('film2.js', 'w').write(src)
print('film2.js written', len(src), 'bytes')
