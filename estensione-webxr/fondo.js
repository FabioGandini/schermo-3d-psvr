// Parte centrale dell'estensione: legge i sensori del visore, manda i comandi al programma "Schermo 3D PSVR"
// (avvia.ps1, che deve essere aperto) e sposta la finestra di Chrome sullo schermo del visore.
'use strict';
const BASE = 'http://localhost:47853/', VID = 0x054c, PID = 0x09af;
const ask = async (name, method = 'POST') => (await fetch(BASE + name, { method, headers: { 'X-PSVR': '1' } })).json();
const wait = ms => new Promise(r => setTimeout(r, ms));
let cur = null;   // visione in corso: { port, dev, win, saved, timer }

/* ---------- Orientamento della testa (come nella pagina dell'app) ---------- */
let q, q0, bias = [0, 0, 0], omega, lastTick, still, started, packets, lastButtons, muteSince;
const qmul = (a, b) => [a[0]*b[0]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3], a[0]*b[1]+a[1]*b[0]+a[2]*b[3]-a[3]*b[2], a[0]*b[2]-a[1]*b[3]+a[2]*b[0]+a[3]*b[1], a[0]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[0]];
const qinv = a => [a[0], -a[1], -a[2], -a[3]];
const qnorm = a => { const n = Math.hypot(...a) || 1; return a.map(v => v / n); };
const qrot = (a, v) => qmul(qmul(a, [0, ...v]), qinv(a)).slice(1);
const qaxis = (v, ang) => { const n = Math.hypot(...v); if (n < 1e-9) return [1, 0, 0, 0]; const s = Math.sin(ang / 2) / n; return [Math.cos(ang / 2), v[0]*s, v[1]*s, v[2]*s]; };
function resetSensors() { q = [1, 0, 0, 0]; q0 = [1, 0, 0, 0]; omega = [0, 0, 0]; lastTick = null; still = 0; started = false; packets = 0; lastButtons = 0; muteSince = 0; }
// davanti = dove guardi adesso; si azzera solo la rotazione orizzontale, cosi' l'orizzonte resta vero
const recenter = () => { const f = qrot(q, [0, 0, -1]); q0 = qaxis([0, 1, 0], Math.atan2(-f[0], -f[2])); };

function fuse(gyro, acc, dt) {
  const w = omega = gyro.map((v, i) => v - bias[i]);
  const speed = Math.hypot(...w), an = Math.hypot(...acc);
  still = Math.hypot(...gyro) < 0.06 && Math.abs(an - 1) < 0.06 ? still + dt : 0;
  if (still > 0.7) bias = bias.map((b, i) => b + (gyro[i] - b) * Math.min(1, dt * 0.8));
  q = qmul(q, qaxis(w, speed * dt));
  if (an > 0.8 && an < 1.2) {
    const g = qrot(q, acc.map(v => v / an)), axis = [-g[2], 0, g[0]], ang = Math.atan2(Math.hypot(...axis), g[1]);
    q = qmul(qaxis(axis, started ? ang * Math.min(1, dt * 0.5) : ang), q);
    if (!started) { started = true; recenter(); }
  }
  q = qnorm(q);
}
function onReport(e) {
  let v = e.data;
  if (v.byteLength === 63 && e.reportId) { const b = new Uint8Array(64); b[0] = e.reportId; b.set(new Uint8Array(v.buffer, v.byteOffset, 63), 1); v = new DataView(b.buffer); }
  if (v.byteLength !== 64) return;
  packets++;
  for (const o of [16, 32]) {
    const tick = v.getUint32(o, true) & 0xffffff;
    let dt = lastTick === null ? 500 : (tick - lastTick) & 0xffffff;
    if (dt < 100 || dt > 20000) dt = 500;
    lastTick = tick;
    const s = i => v.getInt16(o + 4 + i * 2, true);
    fuse([s(1) * 0.00105, s(0) * 0.00105, -s(2) * 0.00105], [s(4) / 16384, s(3) / 16384, -s(5) / 16384], dt * 1e-6);
  }
  const b = v.getUint8(0);   // tasto microfono sul cavo: breve centra, tenuto premuto esce
  if ((b & 8) && !(lastButtons & 8)) { recenter(); muteSince = Date.now(); }
  if (!(b & 8)) muteSince = 0;
  else if (muteSince && Date.now() - muteSince > 1000) { muteSince = 0; if (cur) say(cur, { esci: true }); }
  lastButtons = b;
  if (cur && cur.ready && packets % 4 === 0) say(cur, { q: qmul(qinv(q0), q), w: omega, t: Date.now() });
}

/* ---------- Inizio e fine della visione ---------- */
const say = (s, m) => { try { s.port.postMessage(m); } catch (e) {} };
const sensors = async () => (await navigator.hid.getDevices()).find(d => d.vendorId === VID && d.productId === PID && d.collections.some(c => c.usagePage === 0xff01));
const headsetDisplay = async () => { const all = await chrome.system.display.getInfo(); const other = all.filter(d => !d.isPrimary); return all.find(d => /SIE|HMD|PS ?VR/i.test(d.name)) || all.find(d => !d.isPrimary && d.bounds.width === 1920 && d.bounds.height === 1080) || (other.length === 1 ? other[0] : undefined); };

async function start(port) {
  if (cur) await stop(cur);
  const s = cur = { port }, fail = why => { say(s, { errore: why }); return stop(s); };
  try { await ask('ping'); } catch (e) { return fail('programma'); }
  s.dev = await sensors(); if (!s.dev) return fail('permesso');
  resetSensors();
  try { if (!s.dev.opened) await s.dev.open(); } catch (e) { return fail('occupato'); }
  s.dev.oninputreport = onReport;
  if (!(await ask('accendi')).ok) return fail('comandi');
  for (let i = 0; i < 20 && packets < 20; i++) await wait(100);
  if (packets < 20) return fail('spento');
  const d = await headsetDisplay(); if (!d) return fail('schermo');
  let set = {}; try { set = (await ask('impostazioni', 'GET')).valori || {}; } catch (e) {}
  if (cur !== s) return;
  s.win = port.sender.tab.windowId;
  const w = await chrome.windows.get(s.win); s.saved = w;
  if (w.state !== 'normal') await chrome.windows.update(s.win, { state: 'normal' });
  const { left, top, width, height } = d.bounds; await chrome.windows.update(s.win, { left, top, width, height });
  s.timer = setInterval(() => ask('ping').catch(() => {}), 20000);
  s.ready = true; say(s, { pronto: true, occhi: set.occhi || 63 });
}
async function visible(s) {
  if (!s.ready) return;
  if ((await chrome.windows.get(s.win)).state !== 'fullscreen') await chrome.windows.update(s.win, { state: 'fullscreen' });
  const r = await ask('vr/on').catch(() => ({})); if (!r.ok) { say(s, { errore: 'comandi' }); return stop(s); }
  setTimeout(() => { if (cur === s) recenter(); }, 1500);
}
async function stop(s) {
  if (s.done) return; s.done = true; if (cur === s) cur = null;
  clearInterval(s.timer);
  if (s.ready) await ask('vr/off').catch(() => {});
  if (s.dev) { s.dev.oninputreport = null; await s.dev.close().catch(() => {}); }
  if (s.saved) try {   // la finestra torna dov'era
    const { left, top, width, height, state } = s.saved;
    await chrome.windows.update(s.win, { state: 'normal' });
    if (state === 'normal') await chrome.windows.update(s.win, { left, top, width, height });
    else { const p = (await chrome.system.display.getInfo()).find(d => left + width / 2 >= d.bounds.left && left + width / 2 < d.bounds.left + d.bounds.width); if (p) await chrome.windows.update(s.win, { left: p.workArea.left + 60, top: p.workArea.top + 40, width: 1200, height: 800 }); if (state === 'maximized') await chrome.windows.update(s.win, { state }); }
  } catch (e) {}
}
chrome.runtime.onConnect.addListener(port => {
  let mine = null;
  port.onMessage.addListener(async m => {
    if (m === 'inizia') { const p = start(port); mine = cur; try { await p; } catch (e) { console.error(e); if (mine) { say(mine, { errore: 'interno' }); stop(mine); } } mine = mine || cur; }
    else if (cur && cur.port === port) { if (m === 'visibile') visible(cur); else if (m === 'centra') recenter(); else if (m === 'fine') stop(cur); }
  });
  port.onDisconnect.addListener(() => { if (cur && cur.port === port) stop(cur); });
});
const openPage = () => chrome.runtime.openOptionsPage();
chrome.action.onClicked.addListener(openPage);
chrome.runtime.onInstalled.addListener(e => { if (e.reason === 'install') openPage(); });
