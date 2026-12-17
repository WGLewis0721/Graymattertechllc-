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
