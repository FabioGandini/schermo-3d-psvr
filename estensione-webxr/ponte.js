// Passa i messaggi tra la pagina (finto-visore.js) e l'estensione (fondo.js). La pagina puo' chiedere solo questi quattro.
'use strict';
let port = null;
const toPage = m => document.dispatchEvent(new CustomEvent('psvr-a-pagina', { detail: JSON.stringify(m) }));
document.addEventListener('psvr-da-pagina', e => {
  if (!['inizia', 'visibile', 'centra', 'fine'].includes(e.detail)) return;
  if (e.detail === 'inizia') {
    if (port) port.disconnect();
    try { port = chrome.runtime.connect({ name: 'psvr' }); } catch (err) { return toPage({ errore: 'estensione' }); }
    port.onMessage.addListener(toPage);
    port.onDisconnect.addListener(() => { port = null; toPage({ esci: true }); });
  }
  if (port) port.postMessage(e.detail);
});
