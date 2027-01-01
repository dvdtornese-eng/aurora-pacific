// Da dove la pagina prende i dati e dove li mette. Qui: il server del laboratorio (lab.mjs), sul nostro computer.
// Su tornil.it al suo posto c'è online/fonte.mjs, con le stesse funzioni.
const DATI = '../godot/dati/';
const via = f => f.startsWith('bozze/') ? f : DATI + f;
const prendi = async v => {
  const r = await fetch(v, { cache: 'no-store' });
  if (!r.ok) throw new Error(`non trovo ${v}`);
  return r;
};
export const gioca = null, torna = null, suGitHub = null, missioniPubblicate = null;   // si possono solo online, dove pagina e gioco stanno sullo stesso sito

export async function elenco() {
  const vivo = await fetch('/api/elenco').then(r => r.ok ? r.json() : null).catch(() => null);
  return { ...(vivo || await (await prendi('elenco.json')).json()), scrive: !!vivo };
}
export const testo = async file => (await prendi(via(file))).text();
export const dato = async p => (await prendi(DATI + p)).json();
export const binario = async p => (await prendi(DATI + p)).arrayBuffer();
/** ritorna il nome del file scritto */
export async function salva(file, contenuto, nuovo) {
  const r = await fetch(`/salva?file=${encodeURIComponent(file)}${nuovo ? '&nuovo=1' : ''}`, { method: 'PUT', body: contenuto });
  if (!r.ok) throw new Error(await r.text());
  return file;
}
export async function controlla(doc, base, come) {
  const r = await fetch('/controlla', { method: 'POST', body: JSON.stringify({ doc, base, come }) });
  if (!r.ok) throw new Error('il controllo non ha risposto');
  return r.json();
}
