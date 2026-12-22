#!/usr/bin/env node
// Controprove degli script delle piattaforme che si possono fare senza un Mac né un telefono:
// si leggono tutti, e installa-su-iphone.sh capisce l'account e il telefono da dati finti.
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url));
let falliti = 0;
const controllo = (ok, nome, extra = '') => { if (!ok) falliti++; console.log(`${ok ? 'bene ' : 'MALE '} ${nome}${ok || !extra ? '' : ` → ${extra}`}`); };

for (const f of fs.readdirSync(QUI).filter((n) => /\.(sh|command)$/.test(n))) {
  const r = spawnSync('bash', ['-n', path.join(QUI, f)], { encoding: 'utf8' });
  controllo(r.status === 0, `${f} si legge`, r.stderr);
}

/** Il programmino Python scritto dentro installa-su-iphone.sh, così com'è. */
const script = fs.readFileSync(path.join(QUI, 'installa-su-iphone.sh'), 'utf8');
const pezzo = (nome) => script.split(`${nome} <<'P' || true\n`)[1].split('\nP\n')[0];
const python = (nome, dati, ...altro) => { const r = spawnSync('python3', ['-c', pezzo(nome), ...altro], { input: dati, encoding: 'utf8' }); return r.stdout.trim() || r.stderr.trim().split('\n').pop(); };

const plist = (dentro) => `<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0"><dict>${dentro}</dict></plist>\n`;
const squadra = (id, libera) => `<dict><key>teamID</key><string>${id}</string><key>isFreeProvisioningTeam</key><${libera}/></dict>`;
const letto = python('LEGGI_TEAM', plist(`<key>IDEProvisioningTeams</key><dict><key>finto</key><array>${squadra('PAGATO0000', false)}${squadra('GRATIS0000', true)}</array></dict>`));
controllo(letto === 'GRATIS0000', 'account in Xcode: trovato, prima quello gratuito', letto);
const nessuno = python('LEGGI_TEAM', plist(''));
controllo(nessuno === '', 'nessun account in Xcode: vuoto', nessuno);

const file = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'prova-piattaforme-')), 'telefoni.json');
const telefono = (udid, tunnelState, reality = 'physical', pairingState = 'paired', developerModeStatus = 'enabled') => ({ hardwareProperties: { platform: 'iOS', reality, udid, deviceType: 'iPhone' }, connectionProperties: { tunnelState, pairingState }, deviceProperties: { developerModeStatus } });
fs.writeFileSync(file, JSON.stringify({ result: { devices: [telefono('SPENTO', 'unavailable'), telefono('FINTO', 'connected', 'virtual'), telefono('VERO', 'disconnected')] } }));
const trovato = python('LEGGI_TELEFONI', '', file);
controllo(trovato === 'VERO niente iPhone', 'iPhone collegato: trovato quello vero', trovato);
for (const [atteso, che, ...stato] of [['VERO accoppiare iPhone', 'iPhone che non conosce il Mac: lo dice', 'unpaired', 'disabled'], ['VERO modalita iPhone', 'iPhone senza Modalità sviluppatore: lo dice', 'paired', 'disabled']]) {
  fs.writeFileSync(file, JSON.stringify({ result: { devices: [telefono('VERO', 'disconnected', 'physical', ...stato)] } }));
  const visto = python('LEGGI_TELEFONI', '', file);
  controllo(visto === atteso, che, visto);
}
fs.writeFileSync(file, JSON.stringify({ result: { devices: [] } }));
const vuoto = python('LEGGI_TELEFONI', '', file);
controllo(vuoto === '- - -', 'nessun telefono: vuoto', vuoto);
fs.rmSync(path.dirname(file), { recursive: true, force: true });

// texture in due misure: quella grande non entra nelle app per telefono, e in quella per computer resta
const finto = fs.mkdtempSync(path.join(os.tmpdir(), 'prova-peso-'));
const peso = (...altro) => spawnSync(process.execPath, [path.join(QUI, 'peso-telefono.mjs'), '--progetto', finto, ...altro], { encoding: 'utf8' });
const filtri = () => [...fs.readFileSync(path.join(finto, 'export_presets.cfg'), 'utf8').matchAll(/exclude_filter="(.*)"/g)].map((m) => m[1]);
fs.writeFileSync(path.join(finto, 'export_presets.cfg'), ['Mac', 'iPhone e iPad'].map((n, i) => `[preset.${i}]\n\nname="${n}"\nplatform="x"\nexclude_filter="prove/*"\n`).join('\n'));
for (const n of ['ala.webp', 'ala_telefono.webp', 'sola.webp']) fs.writeFileSync(path.join(finto, n), 'x');
controllo(peso().status === 1, 'texture da computer nell\'app per telefono → rosso');
controllo(peso('--scrivi').status === 0 && peso().status === 0 && filtri().join('|') === 'prove/*|prove/*, ala.webp', 'texture da computer tolta solo dal telefono', filtri().join('|'));
fs.rmSync(path.join(finto, 'ala_telefono.webp'));
controllo(peso().status === 1, 'texture esclusa senza la misura da telefono → rosso');
fs.rmSync(finto, { recursive: true, force: true });

console.log(`\nControprove delle piattaforme: ${falliti ? `${falliti} FALLITE` : 'tutte superate'}`);
process.exitCode = falliti ? 1 : 0;
