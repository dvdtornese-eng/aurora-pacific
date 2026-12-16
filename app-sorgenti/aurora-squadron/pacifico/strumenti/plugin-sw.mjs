// Plugin di Vite: scrive sw.js accanto a index.html (16/12, caricamento più veloce). Il «service worker» tiene in memoria del
// browser i file di assets/ (modelli, suoni, codice: hanno il nome con l'impronta, quindi non cambiano mai): dalla seconda
// visita partono senza chiedere niente al server. Non tocca la pagina, i dati, l'accesso né la musica a flusso (richieste Range).
// A ogni compilazione sa l'elenco esatto dei file: quando si attiva toglie dalla memoria quelli che non esistono più.
export function serviceWorker() {
  return {
    name: 'service-worker-pacifico',
    apply: 'build',
    generateBundle(_, bundle) {
      const file = Object.keys(bundle).filter(n => n.startsWith('assets/'));
      const sorgente = `// generato da strumenti/plugin-sw.mjs: non si modifica a mano
const MEMORIA = 'pacifico-assets';
const FILE = new Set(${JSON.stringify(file)});
const nome = u => { const i = u.pathname.indexOf('/assets/'); return i < 0 ? '' : u.pathname.slice(i + 1); };
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil((async () => {
  const m = await caches.open(MEMORIA);
  for (const r of await m.keys()) if (!FILE.has(nome(new URL(r.url)))) await m.delete(r);
  await self.clients.claim();
})()));
self.addEventListener('fetch', e => {
  const q = e.request, u = new URL(q.url);
  // solo i file di assets/ di questa compilazione; la musica a flusso (Range) e tutto il resto passano dritti
  if (q.method !== 'GET' || u.origin !== location.origin || q.headers.has('range') || !FILE.has(nome(u))) return;
  e.respondWith((async () => {
    const m = await caches.open(MEMORIA);
    const dentro = await m.match(q.url);
    if (dentro) return dentro;
    const r = await fetch(q);
    // si tiene solo un file vero: non la pagina d'accesso (HTML) al posto del file se la sessione è scaduta
    if (r.ok && r.status === 200 && r.type === 'basic' && !/text\\/html/.test(r.headers.get('content-type') || '')) m.put(q.url, r.clone()).catch(() => {});
    return r;
  })());
});
`;
      this.emitFile({ type: 'asset', fileName: 'sw.js', source: sorgente });
    },
  };
}
