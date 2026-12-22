#!/usr/bin/env node
// Controprove del motore di collaudo: un piccolo progetto sano deve passare, lo stesso progetto guastato deve diventare rosso
// PER OGNI guasto. Uso: node godot/strumenti/collaudi/prova-motore.mjs
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { QUI, USCITE, LAVORO, lancia, leggiJson } from './comune.mjs';

const base = fs.mkdtempSync(path.join(os.tmpdir(), 'prova-motore-'));
const nomi = ['controprova-sano', 'controprova-guasto', 'controprova-svelto', 'controprova-fitto'];
process.on('exit', () => {
  fs.rmSync(base, { recursive: true, force: true });
  for (const n of nomi) for (const v of [path.join(USCITE, n), path.join(LAVORO, n), path.join(LAVORO, `${n}.elenco.json`), path.join(LAVORO, `dati-${n}-iphone-lato`)]) fs.rmSync(v, { recursive: true, force: true });
});
let falliti = 0;
const controllo = (ok, nome, extra = '') => { if (!ok) falliti++; console.log(`${ok ? 'bene ' : 'MALE '} ${nome}${ok || !extra ? '' : ` → ${extra}`}`); };

const scena = (guasto) => `extends Control

static var aperta: bool = false
var nata: int = 0
var punti: int = 0
var aiuti: int = 0
var a_tocco: bool = false
var secondi: float = 0.0
var _voce: AudioStreamPlayer
var _tela: SubViewport


func _ready() -> void:
	# la schermata d'attesa del gioco: copre tutto per un paio di secondi, solo all'apertura. Il collaudo deve aspettare che se ne vada
	if not aperta:
		aperta = true
		nata = Time.get_ticks_msec()
		var attesa: Node = Node.new()
		attesa.name = "Attesa"
		add_child(attesa)
	a_tocco = DisplayServer.is_touchscreen_available()
	var onda: AudioStreamWAV = AudioStreamWAV.new()
	var dati: PackedByteArray = []
	for i: int in 8000:
		dati.append(${guasto ? '0' : '100 if i % 40 < 20 else 156'})
	onda.data = dati
	onda.mix_rate = 8000
	onda.loop_mode = AudioStreamWAV.LOOP_FORWARD
	onda.loop_end = 7900   # non proprio alla fine: Godot legge qualche campione oltre e lì si sentiva un tic
	_voce = AudioStreamPlayer.new()
	_voce.stream = onda
	add_child(_voce)
	_voce.play()
	_tasto("Fuoco", Rect2(300, 200, 90, 90))
	_scritta("Quota", "1200 m", Rect2(300, 80, 200, 40))
	# una tela con 60 disegni che non si uniscono: il progetto sano la fa una volta sola, il guasto la rifà a ogni fotogramma
	_tela = SubViewport.new()
	_tela.size = Vector2i(120, 8)
	_tela.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_tela)
	for i: int in 60:
		var q: ColorRect = ColorRect.new()
		var m: CanvasItemMaterial = CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if i % 2 == 0 else CanvasItemMaterial.BLEND_MODE_MIX
		q.material = m
		q.position = Vector2(i * 2, 0)
		q.size = Vector2(2, 8)
		_tela.add_child(q)
${guasto ? `	_tasto("Piccolo", Rect2(420, 200, 20, 20))
	_tasto("Sopra", Rect2(340, 240, 90, 90))
	_tasto("Tacca", Rect2(5, 100, 60, 60))
	_scritta("Lunga", "Equipaggiamento di bordo", Rect2(560, 80, 60, 40))
	push_error("guasto voluto")
	var niente: Node = get_node_or_null("NonEsiste")
	niente.queue_free()
` : ''}

func _process(delta: float) -> void:
	secondi += delta
	if has_node(^"Attesa") and Time.get_ticks_msec() - nata > 3000:   # tempo vero, non fotogrammi
		$Attesa.queue_free()
	# il disegno pesa sempre, gli script solo nel progetto guasto: la misura deve distinguerli
	OS.delay_usec(${guasto ? 25000 : 100})
${guasto ? '	_tela.render_target_update_mode = SubViewport.UPDATE_ONCE\n' : ''}

func _tasto(nome: String, r: Rect2) -> void:
	var b: Button = Button.new()
	b.name = nome
	b.position = r.position
	b.size = r.size
	b.button_down.connect(func() -> void: punti += 1)
	add_child(b)


func _scritta(nome: String, testo: String, r: Rect2) -> void:
	var l: Label = Label.new()
	l.name = nome
	l.text = testo
	l.clip_text = true
	l.position = r.position
	l.size = r.size
	add_child(l)
`;
const tappe = (guasto) => [
  { nome: 'apertura', scena: 'res://scena.tscn', attesa: 40, suono: true, verifica: [{ nodo: '.', campo: 'secondi', almeno: 0.6 }] },
  { nome: 'tocco', azioni: [{ su: 'Fuoco', tocco: [0.2, 0.2] }, { su: 'Fuoco', tocco: [0.2, 0.2], premi: false }], attesa: 5, verifica: [{ nodo: '.', campo: 'punti', uguale: guasto ? 7 : 1 }] },
  { nome: 'aiutante', azioni: [{ prova: guasto ? 'res://sparito.gd' : 'res://aiuto.gd', metodo: 'metti', argomenti: [3] }], attesa: 2, ...(guasto ? {} : { pesi: 'res://pesi.gd' }),
    verifica: guasto ? [] : [{ nodo: '.', campo: 'aiuti', uguale: 3 }, { nodo: '.', campo: 'a_tocco', uguale: true }] },
  ...(guasto ? [{ nome: 'manca', azioni: [{ su: 'Inesistente', tocco: [0.5, 0.5] }, { chiama: 'Boh', metodo: 'x' }], attesa: 2 }] : []),
];

async function giro(nome, guasto, ...altro) {
  const c = path.join(base, nome);
  fs.mkdirSync(path.join(c, 'collaudo'), { recursive: true });
  fs.writeFileSync(path.join(c, 'project.godot'), 'config_version=5\n\n[application]\n\nconfig/name="controprova"\nconfig/features=PackedStringArray("4.8", "Mobile")\nrun/main_scene="res://scena.tscn"\n\n[autoload]\n\nImpostazioni="*res://impostazioni.gd"\n\n[input_devices]\n\npointing/emulate_mouse_from_touch=true\n\n[rendering]\n\nrenderer/rendering_method="mobile"\ntextures/vram_compression/import_etc2_astc=true\n');
  fs.writeFileSync(path.join(c, 'scena.gd'), scena(guasto));
  // come nel gioco: la grafica la decide un nodo automatico, e il progetto guasto ignora quella chiesta
  fs.writeFileSync(path.join(c, 'impostazioni.gd'), `extends Node\n\n\nfunc profilo_grafico() -> Resource:\n\tvar p: Profilo = Profilo.new()\n\tp.nome = &"${guasto ? 'high' : 'mobile'}"\n\treturn p\n\n\nclass Profilo:\n\textends Resource\n\tvar nome: StringName\n`);
  fs.writeFileSync(path.join(c, 'aiuto.gd'), 'extends RefCounted\n\n\nfunc metti(quanti: int) -> void:\n\tawait (Engine.get_main_loop() as SceneTree).process_frame\n\t(Engine.get_main_loop() as SceneTree).current_scene.set("aiuti", quanti)\n');
  fs.writeFileSync(path.join(c, 'scena.tscn'), '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scena.gd" id="1"]\n\n[node name="Scena" type="Control"]\nlayout_mode = 3\nanchors_preset = 15\nanchor_right = 1.0\nanchor_bottom = 1.0\nscript = ExtResource("1")\n');
  fs.writeFileSync(path.join(c, 'collaudo/piano.json'), JSON.stringify({ tappe: tappe(guasto), lunga: 'res://lunga.gd', attesa_di: guasto ? '' : 'Attesa' }));
  // i pesi: l'aiutante spegne una parte e chiede la misura
  fs.writeFileSync(path.join(c, 'pesi.gd'), 'extends RefCounted\n\n\nfunc pesa(misura: Callable, assesta: int) -> Array[Dictionary]:\n\tvar m: Dictionary = await misura.call()\n\tm.merge({"parte": "prova", "risparmio_ms": float(assesta)})\n\treturn [m]\n');
  // la prova lunga: metà dei fotogrammi sono di caricamento (un decimo di secondo l'uno) e non devono contare
  fs.writeFileSync(path.join(c, 'lunga.gd'), 'extends RefCounted\n\nvar in_gioco: bool = false\nvar partite: int = 0\n\n\nfunc comincia() -> void:\n\tpartite = 1\n\t(Engine.get_main_loop() as SceneTree).process_frame.connect(_giro)\n\n\nfunc _giro() -> void:\n\tin_gioco = not in_gioco\n\tif not in_gioco:\n\t\tpartite += 1\n\t\tOS.delay_msec(100)\n');
  const r = await lancia([process.execPath, path.join(QUI, 'collauda.mjs'), 'foto', '--progetto', c, '--formati', 'iphone-lato', ...altro], { limite: 240000 });
  const via = path.join(USCITE, nome);
  const sistema = fs.existsSync(via) ? fs.readdirSync(via)[0] : '';
  const file = path.join(via, sistema, 'iphone-lato/rapporto.json');
  return { r, rapporto: fs.existsSync(file) ? leggiJson(file) : null, foto: (n) => fs.existsSync(path.join(via, sistema, 'iphone-lato', `${n}.png`)) };
}

// «svelto» finge uno schermo a 240: un'attesa contata solo in fotogrammi durerebbe un quarto
// «fitto» finge un Mac Retina (due pixel per punto) e in più fa la prova lunga, con minuti da un secondo
const [sano, guasto, svelto, fitto] = await Promise.all([giro(nomi[0], false), giro(nomi[1], true), giro(nomi[2], false, '--passo', '240'),
  giro(nomi[3], false, '--scala', '2', '--lunga', '2', '--minuto', '1')]);
controllo(sano.r.stato === 0 && sano.rapporto?.finito, 'progetto sano: verde', sano.r.testo.slice(-1500));
controllo(svelto.r.stato === 0, 'schermo veloce: l\'attesa dura lo stesso tempo', svelto.r.testo.slice(-600));
controllo(sano.rapporto?.attesa_ms > 200 && guasto.rapporto?.attesa_ms === undefined, 'schermata d\'attesa: le tappe cominciano quando se ne va', `${sano.rapporto?.attesa_ms} ${guasto.rapporto?.attesa_ms}`);
controllo(sano.foto('apertura') && sano.foto('tocco'), 'progetto sano: le foto ci sono');
controllo(sano.rapporto?.tappe[0].audio_db > -20, 'progetto sano: il suono si sente', sano.rapporto?.tappe[0].audio_db);
const schermo = (g) => Math.max(...(g.rapporto?.tappe || []).map((t) => t.chiamate_schermo));
controllo(schermo(sano) > 0 && schermo(sano) < 60, 'tela disegnata una volta sola: non conta a ogni fotogramma', schermo(sano));
controllo(schermo(guasto) >= 60, 'tela ridisegnata a ogni fotogramma → contata', schermo(guasto));
controllo(fitto.rapporto?.finito && !fitto.rapporto.errori.length && String(fitto.rapporto.dispositivo.finestra) === '1688,780' && String(fitto.rapporto.dispositivo.area_sicura) === '118,0,1452,738',
  'schermo Retina: finestra e tacca raddoppiano, e i controlli restano verdi', `${JSON.stringify(fitto.rapporto?.dispositivo)} ${JSON.stringify(fitto.rapporto?.errori)}`);
const vie = path.join(path.dirname(USCITE), `serie-${nomi[3]}-iphone-lato.json`);
const serie = fs.existsSync(vie) ? leggiJson(vie).serie : [];
const via2 = vie.replace('serie-', 'traccia-');
const traccia = fs.existsSync(via2) ? leggiJson(via2) : [];
for (const v of [vie, via2]) fs.rmSync(v, { force: true });
controllo(traccia.length >= 2 && traccia.every((v) => v.ms > 0), 'prova lunga: una riga al secondo nella traccia', JSON.stringify(traccia));
controllo(serie.length === 3 && serie.every((v) => v.fps_mediani > 20 && v.fotogrammi > 2) && serie[2].partite > serie[0].partite, 'prova lunga: una misura al minuto, senza contare i caricamenti', JSON.stringify(serie));
controllo(sano.rapporto?.tappe[2].pesi?.[0].ms > 0 && sano.rapporto.tappe[2].pesi[0].chiamate > 0, 'peso delle parti: misurato e scritto nel rapporto', JSON.stringify(sano.rapporto?.tappe[2].pesi));
const script = (g) => g.rapporto?.tappe[0].script_ms;
// un numero fisso misurava la macchina: su GitHub il 22/12 era 5,79 ms contro un tetto di 5. Se il disegno contasse, i due tempi sarebbero quasi uguali
// i quattro giri vanno insieme e su un computer carico il conto si sporca (4,5 su 8,5 ms, stesso giorno): allora si rifà da solo, fino a due volte
let calmo = sano;
const intero = (g) => g.rapporto?.tappe[0].ms.mediano;
for (let i = 0; i < 2 && !(script(calmo) < intero(calmo) / 2); i++) calmo = await giro(nomi[0], false);
controllo(script(calmo) < intero(calmo) / 2, 'progetto sano: il disegno non conta come tempo degli script', `script ${script(calmo)} ms, fotogramma intero ${intero(calmo)} ms`);
controllo(script(guasto) >= 25 && script(guasto) < 40, 'script lento → misurato', `${script(guasto)} ms`);
controllo(guasto.r.stato === 1, 'progetto guasto: esce con 1', `${guasto.r.stato} ${guasto.r.testo.slice(-800)}`);
const testi = (guasto.rapporto?.errori || []).map((e) => `[${e.tipo}] ${e.testo}`).join('\n');
for (const [re, cosa] of [
  [/\[interfaccia\] Piccolo troppo piccolo/, 'tasto troppo piccolo per un dito'],
  [/\[interfaccia\] Sopra sta sopra Fuoco/, 'due tasti uno sull\'altro'],
  [/\[interfaccia\] Tacca esce dall'area sicura/, 'tasto sotto la tacca'],
  [/\[interfaccia\] Lunga: testo tagliato/, 'scritta tagliata'],
  [/guasto voluto/, 'errore scritto dal gioco'],
  [/\[script\]/, 'errore di uno script'],
  [/non si sente niente/, 'suono muto'],
  [/punti vale 1, atteso/, 'valore del gioco sbagliato'],
  [/comando a schermo Inesistente non trovato/, 'comando a schermo sparito'],
  [/vuole la grafica «mobile», il gioco usa «high»/, 'grafica da computer in un formato da telefono'],
  [/nodo Boh non trovato/, 'pezzo di scena sparito'],
  [/manca res:\/\/sparito\.gd/, 'aiutante di una tappa sparito'],
]) controllo(re.test(testi), `${cosa} → rosso`, testi.slice(0, 1200));
console.log(`\nControprove del motore: ${falliti ? `${falliti} FALLITE` : 'tutte superate'}`);
process.exitCode = falliti ? 1 : 0;
