#!/usr/bin/env node
// Controprove: progetti guasti creati in una cartella temporanea; ogni controllo deve diventare rosso PER IL MOTIVO GIUSTO,
// e il progetto sano deve essere verde. Uso: GODOT=… node godot/strumenti/collaudi/controlli/prova-controlli.mjs
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const base = fs.mkdtempSync(path.join(os.tmpdir(), 'prova-controlli-'));
process.on('exit', () => fs.rmSync(base, { recursive: true, force: true }));
const inizio = Date.now();
let falliti = 0;
const controllo = (ok, nome, extra = '') => { if (!ok) falliti++; console.log(`${ok ? 'bene ' : 'MALE '} ${nome}${ok || !extra ? '' : ` → ${extra}`}`); };

// ---------- piccoli file veri ----------
function png(w, h) {
  const pezzo = (tipo, dati) => {
    const b = Buffer.concat([Buffer.from(tipo), dati]);
    const n = Buffer.alloc(4); n.writeUInt32BE(dati.length);
    const c = Buffer.alloc(4); c.writeUInt32BE(zlib.crc32(b));
    return Buffer.concat([n, b, c]);
  };
  const testa = Buffer.alloc(13);
  testa.writeUInt32BE(w, 0); testa.writeUInt32BE(h, 4); testa[8] = 8; testa[9] = 2;
  return Buffer.concat([Buffer.from('89504e470d0a1a0a', 'hex'), pezzo('IHDR', testa),
    pezzo('IDAT', zlib.deflateSync(Buffer.alloc((w * 3 + 1) * h))), pezzo('IEND', Buffer.alloc(0))]);
}
function glb(larga, alta) {
  const punti = Buffer.from(new Float32Array([0, 0, 0, 1, 0, 0, 0, 1, 0]).buffer);
  const foto = png(larga, alta);
  const bin = Buffer.concat([punti, foto, Buffer.alloc((4 - ((36 + foto.length) % 4)) % 4)]);
  const j = {
    asset: { version: '2.0' }, scene: 0, scenes: [{ nodes: [0] }], nodes: [{ mesh: 0 }],
    meshes: [{ primitives: [{ attributes: { POSITION: 0 }, material: 0 }] }],
    materials: [{ pbrMetallicRoughness: { baseColorTexture: { index: 0 } } }], textures: [{ source: 0 }],
    images: [{ bufferView: 1, mimeType: 'image/png' }],
    accessors: [{ bufferView: 0, componentType: 5126, count: 3, type: 'VEC3', min: [0, 0, 0], max: [1, 1, 0] }],
    bufferViews: [{ buffer: 0, byteOffset: 0, byteLength: 36 }, { buffer: 0, byteOffset: 36, byteLength: foto.length }],
    buffers: [{ byteLength: bin.length }],
  };
  let t = JSON.stringify(j);
  t += ' '.repeat((4 - (Buffer.byteLength(t) % 4)) % 4);
  const u = (n) => { const b = Buffer.alloc(4); b.writeUInt32LE(n); return b; };
  return Buffer.concat([Buffer.from('glTF'), u(2), u(28 + t.length + bin.length), u(t.length), Buffer.from('JSON'), Buffer.from(t), u(bin.length), Buffer.from('BIN\0'), bin]);
}
function wav() {
  const b = Buffer.alloc(44 + 200);
  b.write('RIFF', 0); b.writeUInt32LE(236, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(8000, 24); b.writeUInt32LE(16000, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(200, 40);
  return b;
}
const scena = (script, tipo = 'Node3D') => `[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="${script}" id="1"]\n\n[node name="R" type="${tipo}"]\nscript = ExtResource("1")\n`;

// ---------- il progetto sano ----------
const modello = glb(8, 8);
const sano = {
  'project.godot': `config_version=5\n\n[application]\n\nconfig/name="sano"\nconfig/features=PackedStringArray("4.8", "Mobile")\nrun/main_scene="res://scena.tscn"\n\n[autoload]\n\nStato="*res://stato.gd"\n\n[physics]\n\ncommon/physics_interpolation=true\n\n[rendering]\n\nrenderer/rendering_method="mobile"\ntextures/vram_compression/import_etc2_astc=true\n\n[shader_globals]\n\nsole={\n"type": "vec3",\n"value": Vector3(1, 0, 0)\n}\n`,
  'stato.gd': 'extends Node\n\nvar punti: int = 0\n',
  'gioco.gd': 'extends Node3D\n# un commento che nomina res://non/esiste e BoxMesh non conta\n\nfunc _ready() -> void:\n\tStato.punti = 1\n\tfor nome: String in ["mare"]:\n\t\tvar via: String = "res://%s.gdshader" % nome\n\t\tvar altra := "res://suoni/" + nome\n\t\tprint(via, altra)\n',
  'gioco.gd.uid': 'uid://bsanogioco1\n',
  'scena.tscn': '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" uid="uid://bsanogioco1" path="res://gioco.gd" id="1"]\n\n[node name="R" type="Node3D"]\nscript = ExtResource("1")\n',
  'aria.gdshaderinc': 'float due() { return 2.0; }\n',
  'mare.gdshader': 'shader_type spatial;\n#include "res://aria.gdshaderinc"\nglobal uniform vec3 sole;\nvoid fragment() { ALBEDO = sole * due(); }\n',
  'legge.gd': 'extends Node\n\nfunc quante(m: MeshInstance3D) -> int:\n\tvar maglia: ArrayMesh = m.mesh as ArrayMesh\n\treturn maglia.get_surface_count()\n',
  'onde.gd': 'extends Node\n\nfunc maglia() -> ArrayMesh:\n\treturn ArrayMesh.new()\n',
  'modelli/aereo.glb': modello,
  'modelli/RISORSE.json': JSON.stringify({ risorse: [{ file: 'aereo.glb', origine: 'Meshy', licenza: 'meshy', autore: 'prova' }] }),
  'suoni/colpo.wav': wav(),
  'RISORSE.json': JSON.stringify({ risorse: [{ file: 'suoni/*', origine: 'generato', licenza: 'cc0', autore: 'prova' }] }),
  'forse.gd': 'extends Node\n\nconst VIA: String = "res://dopo/menu.tscn"\nconst DOVE: String = "res://dopo/"\n\nfunc c_e() -> bool:\n\treturn ResourceLoader.exists(VIA)\n',
};
const permessi = path.join(base, 'permessi.json');
fs.writeFileSync(permessi, JSON.stringify({ codice3d: [{ percorso: 'res://onde.gd', perche: 'maglia del mare' }], plugin: [] }));

function giro(nome, cambi, dopo, ambiente = {}) {
  const cartella = path.join(base, nome);
  for (const [f, dati] of Object.entries({ ...sano, ...cambi })) {
    if (dati === null) continue;
    const q = path.join(cartella, f);
    fs.mkdirSync(path.dirname(q), { recursive: true });
    fs.writeFileSync(q, dati);
  }
  dopo?.(cartella);
  const foto = () => fs.readdirSync(cartella, { recursive: true }).sort().join('\n');
  const prima = foto();
  const uscita = path.join(base, `${nome}.json`);
  const r = spawnSync(process.execPath, [path.join(QUI, 'controlla-progetto.mjs'), '--progetto', cartella, '--permessi', permessi, '--json', uscita],
    { encoding: 'utf8', timeout: 240000, env: { ...process.env, ...ambiente } });
  controllo(foto() === prima, `${nome}: il progetto non è stato toccato`);
  const rapporto = fs.existsSync(uscita) ? JSON.parse(fs.readFileSync(uscita, 'utf8')) : { esito: 'nessun rapporto', righe: [] };
  return { codice: r.status, rapporto, testo: r.stdout + r.stderr };
}
function rossi(g, attesi) {
  controllo(g.codice === 1 && g.rapporto.esito === 'rosso', 'esce con 1 ed è rosso', g.testo);
  for (const [riga, motivo, cosa] of attesi) {
    const r = g.rapporto.righe.find((x) => x.nome === riga);
    controllo(r?.esito === 'rosso' && motivo.test(r.dettaglio), `${cosa} → rosso in «${riga}»`, `${r?.esito}: ${r?.dettaglio}`);
  }
}

// una sagoma finta nelle prove va bene, se l'esportazione le lascia fuori
const buono = giro('sano', {
  'prove/sagoma.gd': 'extends Node\n\nfunc f() -> BoxMesh:\n\treturn BoxMesh.new()\n',
  'export_presets.cfg': '[preset.0]\n\nname="Linux"\nplatform="Linux"\nexport_filter="all_resources"\ninclude_filter="*.json"\nexclude_filter="prove/*, uscite/*"\nexport_path=""\n\n[preset.0.options]\n\nbinary_format/architecture="x86_64"\n',
});
controllo(buono.codice === 0 && buono.rapporto.esito === 'verde', 'progetto sano: verde', buono.testo);
controllo(buono.rapporto.righe.every((r) => r.esito === 'verde'), 'progetto sano: tutte le righe verificate e verdi', buono.testo);

rossi(giro('guasto-codice', {
  'rotto.gd': 'extends Node\n\nfunc f() -> void:\n\tvar q: int = "testo"\n',
  'senzatipo.gd': 'extends Node\n\nvar a = 1\n\nfunc f() -> void:\n\tfor i in ["x"]:\n\t\tpass\n',
  'rotto.gdshader': 'shader_type spatial;\nvoid fragment() { ALBEDO = vec3(pippo); }\n',
  'orfano.gdshaderinc': 'float f() { return nulla; }\n',
  'luce.gdshader': 'shader_type spatial;\nglobal uniform float buio;\nvoid fragment() { ALBEDO = vec3(buio); }\n',
  'manca.tscn': scena('res://sparito.gd'),
  'maiuscole.gd': 'extends Node\n\nconst VIA: String = "res://Suoni/Colpo.wav"\n',
  'uid.tres': '[gd_resource type="Resource" format=3]\n\n[resource]\nmetadata/x = "uid://bnonesiste1"\n',
  'aereo.tscn': '[gd_scene load_steps=2 format=3]\n\n[sub_resource type="BoxMesh" id="m"]\n\n[node name="Aereo" type="MeshInstance3D"]\nmesh = SubResource("m")\n',
  'nave.gd': 'extends Node\n\nfunc f() -> void:\n\tvar s: SurfaceTool = SurfaceTool.new()\n\tprint(s)\n',
  'scafo.gd': 'extends Node\n\nfunc f(m: ArrayMesh, a: Array) -> void:\n\tm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)\n',
  'export_presets.cfg': '[preset.0]\n\nname="Mac"\nplatform="macOS"\ninclude_filter="*.json"\n\n[preset.1]\n\nname="Web"\nplatform="Web"\ninclude_filter="*.json"\n',
  'scheda.gd': 'extends Node\n\nfunc f() -> bool:\n\tvar r: RenderingDevice = null\n\treturn r != null\n',
  'prove/sagoma.gd': 'extends Node\n\nfunc f() -> BoxMesh:\n\treturn BoxMesh.new()\n',
  'dati/onde.comp': '#version 450\n',
  'legge_onde.gd': 'extends Node\n\nconst VIA: String = "res://dati/onde.comp"\n',
  'zitto.gd': 'extends Node\n\n@warning_ignore("untyped_declaration")\nvar z = 1\n',
  'dentro.tscn': '[gd_scene load_steps=3 format=3]\n\n[sub_resource type="Shader" id="s"]\ncode = "shader_type canvas_item;\\nvoid fragment() { COLOR.r = nascosto; }"\n\n[sub_resource type="ShaderMaterial" id="m"]\nshader = SubResource("s")\n\n[node name="R" type="ColorRect"]\nmaterial = SubResource("m")\n',
  'Doppio.txt': 'a',
  'doppio.txt': 'b',
  'rotta.png': 'questa non è una immagine',
  'rotto_via.gd': 'extends Node\n\nconst VIA: String = "res://dopo/menu.tscn"\n',
  'modelli/RISORSE.json': sano['modelli/RISORSE.json'].replace('"origine":"Meshy",', ''),
  'RISORSE.json': JSON.stringify({ risorse: [{ file: 'suoni/*', origine: 'pixabay.com', licenza: 'pixabay', autore: 'prova' }, { file: 'rotta.png', origine: 'x', licenza: 'cc-by-4.0' }] }),
}, (c) => {
  // una risorsa binaria la può scrivere solo Godot
  fs.writeFileSync(path.join(base, 'fai.gd'), 'extends SceneTree\nfunc _init() -> void:\n\tResourceSaver.save(BoxMesh.new(), "res://scafo.res")\n\tquit()\n');
  spawnSync(process.env.GODOT || 'godot', ['--headless', '--path', c, '--script', path.join(base, 'fai.gd')], { timeout: 60000 });
  fs.rmSync(path.join(c, '.godot'), { recursive: true, force: true });
}), [
  ['importazione', /rotta\.png/, 'file che non si importa'],
  ['script', /zitto\.gd: spegne/, 'avviso sui tipi spento a mano'],
  ['shader', /dentro\.tscn.*nascosto/, 'shader rotto scritto dentro una scena'],
  ['riferimenti', /due file uguali salvo le maiuscole/, 'due file che differiscono solo per le maiuscole'],
  ['3D costruito in codice', /scafo\.res usa BoxMesh/, 'solido salvato in un file binario'],
  ['modelli 3D', /aereo\.glb: in modelli\/RISORSE\.json mancano origine/, 'modello dichiarato a metà'],
  ['audio e font', /colpo\.wav: la licenza pixabay/, 'suono non usabile in un gioco venduto'],
  ['riferimenti', /riferimento rotto in rotto_via\.gd/, 'file mancante che nessuno cerca prima con exists()'],
  ['script', /scheda\.gd: nomina RenderingDevice/, 'classe che nel browser non esiste'],
  ['script', /rotto\.gd:4.*String/, 'script che non compila'],
  ['script', /senzatipo\.gd:3.*"a" has no static type/, 'variabile senza tipo'],
  ['script', /senzatipo\.gd:6.*"i" has no static type/, '«for» senza tipo'],
  ['shader', /rotto\.gdshader.*pippo/, 'shader rotto'],
  ['shader', /orfano\.gdshaderinc.*non compila/, 'include rotto che nessuno usa'],
  ['shader', /«buio», non dichiarata/, 'variabile globale non dichiarata'],
  ['scene e risorse', /manca\.tscn.*sparito\.gd/, 'scena con dipendenza mancante'],
  ['riferimenti', /maiuscole\/minuscole sbagliate in maiuscole\.gd/, 'res:// con maiuscola sbagliata'],
  ['riferimenti', /uid rotto in uid\.tres/, 'uid:// rotto'],
  ['3D costruito in codice', /aereo\.tscn usa BoxMesh/, 'aereo fatto di BoxMesh'],
  ['3D costruito in codice', /nave\.gd usa SurfaceTool/, 'nave costruita con SurfaceTool'],
  ['riferimenti', /dati\/onde\.comp: gli script lo leggono ma/, 'file letto dal gioco che non entra nell\'app esportata'],
  ['3D costruito in codice', /prove\/sagoma\.gd usa BoxMesh/, 'sagoma di prova che finirebbe nell\'app (prove/ non esclusa)'],
  ['3D costruito in codice', /scafo\.gd usa add_surface_from_arrays/, 'scafo costruito a triangoli'],
]);

// le stringhe «pericolose» sono composte a pezzi: in questo file non devono comparire intere
rossi(giro('guasto-materiale', {
  'project.godot': sano['project.godot'].replace('import_etc2_astc=true', 'import_etc2_astc=false')
    .replace('"4.8", "Mobile"', '"4.3"').replace('rendering_method="mobile"', 'rendering_method="forward_plus"'),
  'modelli/nave.glb': glb(8, 8),
  'modelli/grande.glb': glb(5000, 6),
  'addons/ignoto/plugin.cfg': '[plugin]\nname="ignoto"\n',
  'firma.p12': 'finto',
  'nota.txt': `${'gh' + 'p_'}${'a'.repeat(36)}\n${'/ho' + 'me/'}qualcuno/progetto\n`,
  'unito.txt': `${'<'.repeat(7)} HEAD\na\n${'='.repeat(7)}\nb\n${'>'.repeat(7)} altro\n`,
  'RISORSE.json': null,
}, (c) => { fs.writeFileSync(path.join(c, 'pesante.bin'), ''); fs.truncateSync(path.join(c, 'pesante.bin'), 51 * 1024 * 1024); }), [
  ['modelli 3D', /nave\.glb: provenienza non dichiarata/, 'glb senza origine'],
  ['modelli 3D', /grande\.glb: texture 0 di 5000×6, oltre 4096/, 'texture oltre 4096'],
  ['modelli 3D', /non multipla di 4/, 'texture non multipla di 4'],
  ['progetto Godot', /import_etc2_astc/, 'etc2 spento'],
  ['progetto Godot', /versione attesa 4\.8/, 'progetto di un\'altra versione'],
  ['progetto Godot', /renderer è «forward_plus»/, 'renderer da computer sul telefono'],
  ['progetto Godot', /addons\/ignoto/, 'plugin non dichiarato'],
  ['segreti', /firma\.p12/, 'file .p12'],
  ['segreti', /nota\.txt: token/, 'token in un file'],
  ['percorsi del computer', /nota\.txt/, 'percorso del computer'],
  ['conflitti git', /unito\.txt/, 'segno di conflitto'],
  ['file grandi', /pesante\.bin/, 'file oltre 50 MB'],
  ['audio e font', /colpo\.wav: provenienza non dichiarata/, 'suono senza licenza'],
]);

const senza = giro('senza-godot', {}, null, { GODOT: path.join(base, 'non-esiste') });
controllo(senza.codice === 2 && senza.rapporto.esito === 'non verificato', 'senza Godot: «non verificato» ed esce con 2, mai verde', senza.testo);

console.log(`\nControprove: ${falliti ? `${falliti} FALLITE` : 'tutte superate'} in ${Math.round((Date.now() - inizio) / 1000)} s`);
process.exit(falliti ? 1 : 0);
