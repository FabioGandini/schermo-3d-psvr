'use strict';
const $ = id => document.getElementById(id), it = navigator.language.startsWith('it'), L = (a, b) => it ? a : b;
document.documentElement.lang = it ? 'it' : 'en';
$('go').textContent = L('Collega il visore', 'Connect the headset');
$('demo').textContent = L('Apri la pagina dimostrativa', 'Open the demo page');
$('how').textContent = L('Nella pagina dimostrativa premi "Enter VR". Muto sul cavo: breve centra, tenuto premuto per un secondo esce. Anche Esc esce.', 'On the demo page press "Enter VR". Mute on the cable: a short press centers, holding it for a second exits. Esc exits too.');
const F = { filters: [{ vendorId: 0x054c, productId: 0x09af, usagePage: 0xff01 }] };
const set = (id, ok, a, b) => { $(id).className = ok ? 'ok' : 'bad'; $(id).textContent = ok ? a : b; };
async function check() {
  let app = false; try { app = (await (await fetch('http://localhost:47853/ping', { method: 'POST', headers: { 'X-PSVR': '1' } })).json()).ok; } catch (e) {}
  set('app', app, L('Programma "Schermo 3D PSVR" aperto', '"Schermo 3D PSVR" app is open'), L('Apri il programma "Schermo 3D PSVR" dalla sua icona', 'Open the "Schermo 3D PSVR" app from its icon'));
  const hid = (await navigator.hid.getDevices()).some(d => d.vendorId === 0x054c && d.productId === 0x09af);
  set('hid', hid, L('Visore collegato all\'estensione', 'Headset connected to the extension'), L('Accendi il visore e premi "Collega il visore"', 'Turn on the headset and press "Connect the headset"'));
  const all = await chrome.system.display.getInfo(), other = all.filter(d => !d.isPrimary);
  const scr = !!(all.find(d => /SIE|HMD|PS ?VR/i.test(d.name)) || all.find(d => !d.isPrimary && d.bounds.width === 1920 && d.bounds.height === 1080) || other.length === 1);
  const seen = all.map(d => `${d.name || '?'} ${d.bounds.width}x${d.bounds.height}${d.isPrimary ? L(' principale', ' primary') : ''}`).join(' | ');
  set('scr', scr, L('Schermo del visore trovato', 'Headset display found'), L('Schermo del visore non trovato: premi Win+P e scegli Estendi', 'Headset display not found: press Win+P and choose Extend') + L('. Chrome vede: ', '. Chrome sees: ') + seen);
}
$('go').onclick = async () => { try { await navigator.hid.requestDevice(F); } catch (e) {} check(); };
check(); setInterval(check, 3000);
