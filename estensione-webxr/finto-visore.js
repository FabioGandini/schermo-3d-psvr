// Gira dentro la pagina e risponde al posto di un visore WebXR. La pagina disegna i due occhi nella propria tela;
// qui l'immagine viene copiata, corretta per le lenti del PSVR e mostrata a schermo intero.
'use strict';
(() => {
  const native = navigator.xr, NativeLayer = window.XRWebGLLayer, Rigid = window.XRRigidTransform;
  if (!native || !NativeLayer || !Rigid || window.__psvr) return;
  Object.defineProperty(window, '__psvr', { value: true });
  const raf = window.requestAnimationFrame.bind(window), it = navigator.language.startsWith('it');
  const TX = 1.1, TY = 1.2, EW = 1424, EH = 1552;   // campo visivo (tangenti) e pixel disegnati per ogni occhio
  const AHEAD = 25;                                  // ms: anticipa il movimento della testa per compensare il ritardo dello schermo
  const FLOOR = 1.6;                                 // altezza degli occhi: il PSVR non misura la posizione
  const ERR = {
    estensione: ['L\'estensione è stata aggiornata: ricarica la pagina.', 'The extension was updated: reload the page.'],
    programma: ['Apri prima il programma "Schermo 3D PSVR" dalla sua icona.', 'Open the "Schermo 3D PSVR" app from its icon first.'],
    permesso: ['Manca il permesso per il visore: clicca l\'icona dell\'estensione e premi "Collega il visore".', 'Headset permission is missing: click the extension icon and press "Connect the headset".'],
    occupato: ['Il visore è occupato da un altro programma.', 'The headset is in use by another program.'],
    comandi: ['Il visore non accetta comandi: spegnilo, riaccendilo e riprova.', 'The headset does not accept commands: turn it off and on, then try again.'],
    spento: ['I sensori non rispondono: controlla che il visore sia acceso.', 'The sensors are not responding: check that the headset is on.'],
    schermo: ['Non vedo lo schermo del visore: premi Win+P e scegli Estendi.', 'I cannot find the headset display: press Win+P and choose Extend.'],
    interno: ['Errore dell\'estensione.', 'Extension error.'],
  };
  const tell = m => document.dispatchEvent(new CustomEvent('psvr-da-pagina', { detail: m }));
  function toast(text) {
    const d = document.createElement('div'); d.textContent = text; d.setAttribute('role', 'alert');
    d.style.cssText = 'position:fixed;left:50%;top:24px;transform:translateX(-50%);z-index:2147483647;max-width:90vw;background:#1c212b;color:#fff;border:1px solid #ff8d7a;border-radius:10px;padding:14px 18px;font:16px/1.5 "Segoe UI",sans-serif';
    (document.body || document.documentElement).append(d); setTimeout(() => d.remove(), 9000);
  }

  /* ---------- Posizioni: p = punto, q = rotazione [w, x, y, z] ---------- */
  const qmul = (a, b) => [a[0]*b[0]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3], a[0]*b[1]+a[1]*b[0]+a[2]*b[3]-a[3]*b[2], a[0]*b[2]-a[1]*b[3]+a[2]*b[0]+a[3]*b[1], a[0]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[0]];
  const qinv = a => [a[0], -a[1], -a[2], -a[3]];
  const qrot = (a, v) => qmul(qmul(a, [0, ...v]), qinv(a)).slice(1);
  const mul = (a, b) => ({ p: qrot(a.q, b.p).map((v, i) => v + a.p[i]), q: qmul(a.q, b.q) });
  const inv = a => { const q = qinv(a.q); return { p: qrot(q, a.p).map(v => -v), q }; };
  const ID = { p: [0, 0, 0], q: [1, 0, 0, 0] };
  const rigid = a => new Rigid({ x: a.p[0], y: a.p[1], z: a.p[2] }, { x: a.q[1], y: a.q[2], z: a.q[3], w: a.q[0] });
  const fromRigid = r => ({ p: [r.position.x, r.position.y, r.position.z], q: [r.orientation.w, r.orientation.x, r.orientation.y, r.orientation.z] });
  let last = { q: [1, 0, 0, 0], w: [0, 0, 0], t: 0 }, ipd = 63;
  function head() {
    const sp = Math.hypot(...last.w), a = sp * Math.min(80, Math.max(0, Date.now() - last.t) + AHEAD) / 1000;
    if (sp < 0.02) return { p: [0, 0, 0], q: last.q };
    const s = Math.sin(a / 2) / sp; return { p: [0, 0, 0], q: qmul(last.q, [Math.cos(a / 2), last.w[0]*s, last.w[1]*s, last.w[2]*s]) };
  }

  /* ---------- Oggetti WebXR ---------- */
  const handlers = (cls, names) => { for (const n of names) { const k = Symbol(n); Object.defineProperty(cls.prototype, 'on' + n, { get() { return this[k] || null; }, set(f) { if (this[k]) this.removeEventListener(n, this[k]); this[k] = typeof f === 'function' ? f : null; if (this[k]) this.addEventListener(n, this[k]); } }); } };
  const event = (name, props) => Object.assign(new Event(name), props);
  class Space extends EventTarget {
    #kind; #off;
    constructor(kind, off = ID) { super(); this.#kind = kind; this.#off = off; }
    getOffsetReferenceSpace(r) { return new Space(this.#kind, mul(this.#off, fromRigid(r))); }
    _at(h) { return mul(this.#kind === 'viewer' ? h : this.#kind === 'local-floor' ? { p: [0, -FLOOR, 0], q: ID.q } : ID, this.#off); }
  }
  handlers(Space, ['reset']);
  class Frame {
    constructor(session, h, now) { this.session = session; this.predictedDisplayTime = now; this._h = h; this._on = true; }
    _check() { if (!this._on) throw new DOMException('XRFrame is not active', 'InvalidStateError'); }
    getPose(space, base) { this._check(); return { transform: rigid(mul(inv(base._at(this._h)), space._at(this._h))), emulatedPosition: true, linearVelocity: null, angularVelocity: null }; }
    getViewerPose(base) {
      this._check(); const v = mul(inv(base._at(this._h)), this._h), { depthNear: n, depthFar: f } = this.session.renderState;
      const inf = !isFinite(f), P = new Float32Array([1 / TX, 0, 0, 0, 0, 1 / TY, 0, 0, 0, 0, inf ? -1 : -(f + n) / (f - n), -1, 0, 0, inf ? -2 * n : -2 * f * n / (f - n), 0]);
      const views = ['left', 'right'].map((eye, i) => ({ eye, projectionMatrix: P, transform: rigid(mul(v, { p: [(i - 0.5) * ipd / 1000, 0, 0], q: ID.q })), recommendedViewportScale: null, requestViewportScale() {} }));
      return { transform: rigid(v), emulatedPosition: true, linearVelocity: null, angularVelocity: null, views };
    }
  }
  class Layer extends EventTarget {
    constructor(session, gl, o = {}) {
      super();
      if (session._over) throw new DOMException('Session ended', 'InvalidStateError');
      this._c = gl.canvas; this._old = [this._c.width, this._c.height]; this._fit();
      Object.assign(this, { antialias: o.antialias !== false, ignoreDepthValues: true, fixedFoveation: null, framebuffer: null, framebufferWidth: 2 * EW, framebufferHeight: EH });
    }
    _fit() { if (this._c.width !== 2 * EW) this._c.width = 2 * EW; if (this._c.height !== EH) this._c.height = EH; }
    getViewport(view) { return { x: view.eye === 'right' ? EW : 0, y: 0, width: EW, height: EH }; }
  }
  class Session extends EventTarget {
    constructor(screen) {
      super(); this._screen = screen; this._cb = new Map(); this._id = 0; this._over = false; this._first = true;
      this.renderState = { baseLayer: null, depthNear: 0.1, depthFar: 1000, inlineVerticalFieldOfView: null };
      Object.assign(this, { visibilityState: 'visible', environmentBlendMode: 'opaque', interactionMode: 'world-space', enabledFeatures: ['viewer', 'local', 'local-floor'], isSystemKeyboardSupported: false });
      // sguardo + clic del mouse o barra spaziatrice, come i visori senza controller
      this._gaze = { handedness: 'none', targetRayMode: 'gaze', targetRaySpace: new Space('viewer'), gripSpace: null, profiles: ['generic-button'], gamepad: null, hand: null };
      this.inputSources = [];
      const step = t => { if (this._over) return; raf(step); this._frame(t); }; raf(step);
    }
    updateRenderState(s = {}) { this._alive(); this.renderState = { ...this.renderState, ...Object.fromEntries(Object.entries(s).filter(([, v]) => v !== undefined)) }; }
    async requestReferenceSpace(k) { this._alive(); if (!['viewer', 'local', 'local-floor'].includes(k)) throw new DOMException('Reference space not supported: ' + k, 'NotSupportedError'); return new Space(k); }
    requestAnimationFrame(f) { if (this._over) return 0; this._cb.set(++this._id, f); return this._id; }
    cancelAnimationFrame(id) { this._cb.delete(id); }
    _alive() { if (this._over) throw new DOMException('Session ended', 'InvalidStateError'); }
    _frame(t) {
      if (this._first) { this._first = false; this.inputSources = [this._gaze]; this.dispatchEvent(event('inputsourceschange', { session: this, added: [this._gaze], removed: [] })); }
      const layer = this.renderState.baseLayer; if (!layer || !this._cb.size) return;
      layer._fit();
      const list = this._cb, f = new Frame(this, head(), t); this._cb = new Map();
      for (const cb of list.values()) try { cb(t, f); } catch (e) { reportError(e); }
      f._on = false; if (!this._over) this._screen.show(layer._c);
    }
    _select(name) { if (this._over) return; const f = new Frame(this, head(), performance.now()); this.dispatchEvent(event(name, { frame: f, inputSource: this._gaze })); f._on = false; }
    async end() {
      if (this._over) return; this._over = true; const l = this.renderState.baseLayer;
      tell('fine'); this._screen.close(); if (active === this) active = null;
      if (l) [l._c.width, l._c.height] = l._old;
      this.visibilityState = 'hidden'; this.dispatchEvent(event('end', { session: this }));
    }
  }
  handlers(Session, ['end', 'select', 'selectstart', 'selectend', 'squeeze', 'squeezestart', 'squeezeend', 'inputsourceschange', 'visibilitychange', 'frameratechange']);

  /* ---------- Schermo del visore: correzione delle lenti (parametri del progetto Monado) ---------- */
  const VS = '#version 300 es\nvoid main(){ vec2 p = vec2((gl_VertexID<<1)&2, gl_VertexID&2); gl_Position = vec4(p*2.0-1.0,0,1); }';
  const FS = `#version 300 es
precision highp float; uniform sampler2D tex; uniform float ipd; out vec4 color;
const vec2 RES = vec2(1920.0, 1080.0), FOV = vec2(${TX.toFixed(3)}, ${TY.toFixed(3)});
vec4 eyeTex(vec2 t, float eye){
  vec2 uv = t / FOV * 0.5 + 0.5; float in_ = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
  uv = clamp(uv, 0.001, 0.999); return texture(tex, vec2((uv.x + (eye > 0.0 ? 1.0 : 0.0)) * 0.5, uv.y)) * in_;
}
void main(){
  vec2 p = gl_FragCoord.xy; float half_ = RES.x * 0.5, eye = p.x < half_ ? -1.0 : 1.0;
  vec2 r = (vec2(mod(p.x, half_), p.y) - vec2(half_, RES.y) * 0.5) / (RES.y * 1.1);
  float m = length(r), m2 = m * m;
  vec2 t = r * (0.75 - 0.01 * m + 0.75 * m2 + 3.8 * m2 * m2) * 2.199;
  t.x -= eye * (ipd - 63.0) * 0.001745;
  color = vec4(eyeTex(t * 0.999, eye).r, eyeTex(t * 1.008, eye).g, eyeTex(t * 1.018, eye).b, 1.0);
}`;
  class Screen {
    constructor() {
      this.box = document.createElement('div'); this.box.style.cssText = 'position:fixed;inset:0;z-index:2147483647;background:#000;cursor:none';
      const c = document.createElement('canvas'); c.width = 1920; c.height = 1080; c.style.cssText = 'display:block;width:100%;height:100%'; this.box.append(c);
      const gl = this.gl = c.getContext('webgl2', { alpha: false, antialias: false, desynchronized: true, powerPreference: 'high-performance' });
      const p = gl.createProgram();
      for (const [k, s] of [[gl.VERTEX_SHADER, VS], [gl.FRAGMENT_SHADER, FS]]) { const o = gl.createShader(k); gl.shaderSource(o, s); gl.compileShader(o); if (!gl.getShaderParameter(o, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(o)); gl.attachShader(p, o); }
      gl.linkProgram(p); gl.useProgram(p); gl.bindVertexArray(gl.createVertexArray()); this.ipd = gl.getUniformLocation(p, 'ipd');
      gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
      for (const k of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, k, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true); gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
      this.frames = 0;
    }
    async open() { document.documentElement.append(this.box); try { await this.box.requestFullscreen({ navigationUI: 'hide' }); this.full = true; } catch (e) { this.full = false; } }
    show(canvas) {
      const gl = this.gl; gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, canvas);
      gl.viewport(0, 0, 1920, 1080); gl.uniform1f(this.ipd, ipd); gl.drawArrays(gl.TRIANGLES, 0, 3); this.frames++;
    }
    close() { if (document.fullscreenElement === this.box) document.exitFullscreen().catch(() => {}); this.box.remove(); const x = this.gl.getExtension('WEBGL_lose_context'); if (x) x.loseContext(); }
  }

  /* ---------- Dialogo con l'estensione ---------- */
  let active = null, waiting = null, busy = false;
  document.addEventListener('psvr-a-pagina', e => {
    const m = JSON.parse(e.detail);
    if (m.q) last = m;
    else if (m.pronto) { ipd = m.occhi; if (waiting) waiting(null); }
    else if (m.errore || m.esci) { if (waiting) waiting(m.errore || 'interno'); else { if (m.errore) toast((ERR[m.errore] || ERR.interno)[it ? 0 : 1]); if (active) active.end(); } }
  });
  const leave = () => { if (active && active._screen.full && document.fullscreenElement !== active._screen.box) active.end(); };
  document.addEventListener('fullscreenchange', leave);
  document.addEventListener('visibilitychange', () => { if (document.hidden && active) active.end(); });
  const inside = (type, name) => window.addEventListener(type, e => { if (!active) return; if (type.startsWith('key')) { if (e.key === 'r' || e.key === 'R') { if (type === 'keydown' && !e.repeat) tell('centra'); } else if (e.key !== ' ' || e.repeat) return; else active._select(name); } else if (e.button === 0) active._select(name); e.preventDefault(); e.stopImmediatePropagation(); if ((type === 'keyup' && e.key === ' ') || type === 'pointerup') active && active._select('selectend'); }, true);
  inside('pointerdown', 'selectstart'); inside('pointerup', 'select'); inside('keydown', 'selectstart'); inside('keyup', 'select');

  async function immersive(init = {}) {
    if (active || busy) throw new DOMException('There is already an immersive session', 'InvalidStateError');
    for (const f of init.requiredFeatures || []) if (!['viewer', 'local', 'local-floor'].includes(f)) throw new DOMException('Feature not supported: ' + f, 'NotSupportedError');
    busy = true;
    try {
      const why = await new Promise(r => { waiting = r; tell('inizia'); setTimeout(r, 12000, 'interno'); }); waiting = null;
      if (why) { toast((ERR[why] || ERR.interno)[it ? 0 : 1]); tell('fine'); throw new DOMException('PSVR: ' + why, 'NotSupportedError'); }
      const s = new Screen(); await s.open(); tell('visibile');
      return active = new Session(s);
    } finally { busy = false; waiting = null; }
  }
  class System extends EventTarget {
    isSessionSupported(m) { return m === 'immersive-vr' ? Promise.resolve(true) : native.isSessionSupported(m); }
    requestSession(m, init) { return m === 'immersive-vr' ? immersive(init) : native.requestSession(m, init); }
  }
  handlers(System, ['devicechange']);
  const system = new System();
  Object.defineProperty(navigator, 'xr', { configurable: true, enumerable: true, get: () => system });
  // le sessioni "inline" (anteprima nella pagina) restano quelle vere di Chrome
  function XRWebGLLayer(session, gl, o) { return session instanceof Session ? new Layer(session, gl, o) : new NativeLayer(session, gl, o); }
  XRWebGLLayer.prototype = NativeLayer.prototype; XRWebGLLayer.getNativeFramebufferScaleFactor = s => s instanceof Session ? 1 : NativeLayer.getNativeFramebufferScaleFactor(s);
  window.XRWebGLLayer = XRWebGLLayer; window.XRWebGLBinding = undefined;
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) if (C) C.prototype.makeXRCompatible = async () => {};
})();
