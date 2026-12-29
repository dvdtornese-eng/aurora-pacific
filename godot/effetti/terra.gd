class_name EffettiTerra
extends Node3D
## Ciò che brucia a terra e in porto, e il cielo sopra chi si difende. Di un grande incendio si vedono due cose:
##   da lontano la colonna di fumo (colonne/): alta più di un chilometro, si vede da venti e guida chi vola, tutte in una chiamata;
##   da vicino il fuoco vero, diverso per ogni bersaglio: hangar, fila di aerei parcheggiati, nafta sull'acqua, incendio qualunque.
##   brucia(chi, pos, come, da_prima)   come = grande, medio, nero, piccolo, bianco; da_prima: brucia già da un pezzo
##   bianco = il fumogeno dei mortai: solo fumo che segna un punto, senza fuoco, senza bruciatura e senza scoppio
## I bersagli della simulazione li guarda da sé: chi non è più in piedi brucia, anche se si comincia a guardare a metà (replay).
##   spegni(chi)     salta(evento) -> vero se lo scoppio lo ha fatto lui     fotogramma(), svuota(), imposta_profilo(p), imposta_camera(c)
## `sfondo`: fuochi di scena che non sono bersagli (il porto visto da un'altra missione), dalla voce «fumi» dell'ambiente di missione:
##   "fumi": [{"pos": [x, z], "tipo": "corazzata_in_porto", "brucia": "nero"}]
## Le batterie nel panico (`a_tutti`) hanno uno sbarramento sopra la testa finché nessuno dice loro di smettere.

const VICINO: float = 3200.0             ## m: da qui in dentro si accende il fuoco vero, oltre 3800 lo si toglie
const LONTANO: float = 3800.0
const RIPROVA: float = 3.0               ## s: se il posto del fuoco serve ad altro, prima di riprenderlo si aspetta
const COLONNE: int = 12
const SBARRAMENTI: int = 4
const FUMOGENI: int = 8
const BIANCO: StringName = &"bianco"
const FUMOGENO: StringName = &"fumogeno"        ## bersaglio senza modello: segna un punto, non salta in aria
const SFONDO: int = -1000                ## i fuochi di sfondo contano da qui in giù
const COLONNA_NAVE: float = 0.6          ## la colonna di una portaerei in fiamme, rispetto a quella di un deposito
const GIA_DA: float = 2000.0             ## s: la colonna di chi bruciava prima della missione è già tutta su
## quanto è grande la colonna, quanto il fuoco vicino
const COME: Dictionary[StringName, Vector2] = {&"nero": Vector2(1.0, 1.2), &"grande": Vector2(0.8, 1.7), &"medio": Vector2(0.55, 1.1), &"piccolo": Vector2(0.0, 0.6), &"bianco": Vector2.ZERO}
## il fuoco di ogni tipo di bersaglio: ricetta, grandezza, quanto più grande è la sua colonna. Chi non c'è ha un «incendio» grande come dice COME
const FUOCHI: Dictionary[StringName, Array] = {
	&"hangar_caccia": [&"rogo", 1.0, 1.0], &"hangar_bombardieri": [&"rogo", 1.25, 1.2], &"hangar_idrovolanti": [&"rogo", 1.1, 1.1],
	&"magazzini": [&"rogo", 0.9, 1.0], &"serbatoi_carburante": [&"rogo", 1.1, 1.3], &"deposito_carburante": [&"rogo", 1.0, 1.2],
	&"caccia_parcheggiati": [&"fila", 1.0, 0.8], &"aerei_parcheggiati": [&"fila", 1.2, 0.9],
	&"parcheggiati_f4f": [&"fila", 1.0, 0.8], &"parcheggiati_sbd": [&"fila", 1.0, 0.8], &"parcheggiati_tbf": [&"fila", 1.0, 0.8],
	&"parcheggiati_pby": [&"fila", 1.1, 0.9], &"parcheggiati_c47": [&"fila", 1.1, 0.9],
	&"parcheggiati_a6m": [&"fila", 1.0, 0.8], &"parcheggiati_d3a": [&"fila", 1.0, 0.8], &"parcheggiati_b5n": [&"fila", 1.0, 0.8],
	&"corazzata_in_porto": [&"nafta", 1.0, 1.7],
}
## aerei in fila: saltano uno dopo l'altro. [secondi, dove lungo la fila -1..1, grandezza]
const CATENA: Array[Array] = [[0.0, -0.1, 0.95], [0.35, 0.55, 0.6], [0.9, -0.7, 0.75], [1.7, 0.95, 0.5]]

class Fuoco:
	var pos: Vector3
	var ricetta: StringName
	var scala: float
	var verso: Vector3 = Vector3.UP
	var nato: float
	var id: int = -1
	var riprova_a: float = 0.0

var scoppi: Scoppi
var chiazze: Chiazze
var lancia: Callable                     ## Effetti.lancia: con luce, scossa e ciò che resta per terra
var suolo: Callable                      ## quota del suolo sotto un punto
var viste: Dictionary[int, VistaMezzo] = {}
var colonne: Colonne = Colonne.new(&"colonna", COLONNE)
var sbarramenti: Colonne = Colonne.new(&"sbarramento", SBARRAMENTI)
var fumogeni: Colonne = Colonne.new(&"fumogeno", FUMOGENI)
var _fuochi: Dictionary[int, Fuoco] = {}
var _in_piedi: Dictionary[int, bool] = {}          ## bersagli visti interi: quando cadono la colonna comincia da zero
var _navi_viste: Dictionary[int, bool] = {}        ## navi viste senza la colonna: quando si accende comincia da zero
var _tacciono: Dictionary[int, bool] = {}          ## batterie: vero = hanno sparato davvero, e quando smettono è finita
var _attesi: Array[Array] = []                     ## scoppi in arrivo: [ora, dove, grandezza]
var _sfondo: Array = []
var _camera: Camera3D


func _init() -> void:
	add_child(colonne)
	add_child(sbarramenti)
	add_child(fumogeni)


func metti_scoppi(s: Scoppi) -> void:
	scoppi = s
	colonne.scoppi = s
	sbarramenti.scoppi = s
	fumogeni.scoppi = s


func imposta_profilo(p: ProfiloGrafico) -> void:
	colonne.imposta_profilo(p)
	sbarramenti.imposta_profilo(p)
	fumogeni.imposta_profilo(p)
	for f: Fuoco in _fuochi.values():
		f.id = -1                            # i disegni li ha appena rifatti Scoppi


func imposta_camera(c: Camera3D) -> void:
	_camera = c
	colonne.imposta_camera(c)
	sbarramenti.imposta_camera(c)
	fumogeni.imposta_camera(c)


func svuota() -> void:
	_fuochi.clear()
	_in_piedi.clear()
	_navi_viste.clear()
	_tacciono.clear()
	_attesi.clear()
	colonne.svuota()
	sbarramenti.svuota()
	fumogeni.svuota()


func sfondo(fumi: Array) -> void:
	_sfondo = fumi


func brucia(chi: int, pos: Vector3, come: StringName, da_prima: bool = false, tipo: StringName = &"") -> void:
	if come == BIANCO:
		if not fumogeni.acceso(chi):
			fumogeni.accendi(chi, pos, 1.0, GIA_DA if da_prima else 0.0)
		return
	if _fuochi.has(chi):
		return
	var misure: Vector2 = COME.get(come, COME[&"medio"])
	var f := Fuoco.new()
	f.pos = pos
	f.nato = Mondo.tempo - (GIA_DA if da_prima else 0.0)
	f.ricetta = &"incendio"
	f.scala = misure.y
	var m: Mezzo = viste[chi].mezzo if viste.has(chi) else null
	if m != null:
		tipo = m.tipo
	if FUOCHI.has(tipo):
		f.ricetta = FUOCHI[tipo][0]
		f.scala = FUOCHI[tipo][1]
		misure.x *= FUOCHI[tipo][2]
		if f.ricetta == &"fila":
			f.verso = lungo_la_fila(m) if m != null else Vector3.RIGHT
	_fuochi[chi] = f
	if misure.x > 0.0:
		colonne.accendi(chi, pos, misure.x, GIA_DA if da_prima else 0.0)
	if f.ricetta == &"nafta":
		chiazze.sul_mare(pos, 75.0 * f.scala, 1.0e5, 1.0)
	elif pos.y > 0.05:
		chiazze.sulla_terra(pos, 14.0 * f.scala, 0.8, null)


# la nave che brucia da un pezzo è un punto di riferimento come un deposito in fiamme: la stessa colonna, che la segue
func _nave(chi: int, n: Nave) -> void:
	if not n.fumo_alto or not n.vivo or n.affonda:
		if colonne.acceso(chi):
			colonne.spegni(chi)
		_navi_viste[chi] = true
		return
	var dove: Vector3 = n.pos + Vector3(0.0, n.ponte(), 0.0)
	if colonne.acceso(chi):
		colonne.sposta(chi, dove)
	else:
		colonne.accendi(chi, dove, COLONNA_NAVE, 0.0 if _navi_viste.has(chi) else GIA_DA)


func spegni(chi: int) -> void:
	colonne.spegni(chi)
	fumogeni.spegni(chi)
	if _fuochi.has(chi):
		scoppi.spegni(_fuochi[chi].id)
		_fuochi.erase(chi)


## quanti fuochi veri sono accesi adesso vicino a chi guarda
func vicini() -> int:
	var n: int = 0
	for f: Fuoco in _fuochi.values():
		n += int(f.id >= 0 and scoppi.acceso(f.id))
	return n


## di notte: i fuochi si specchiano e fanno chiarore (EffettiNotte). Lontano restano, quando la fiamma è già un punto
func luci(l: LuciNotte) -> void:
	for chi: int in _fuochi:
		var f: Fuoco = _fuochi[chi]
		var cresce: float = smoothstep(0.0, 6.0, Mondo.tempo - f.nato)
		l.fuoco(f.pos + Vector3.UP * 9.0 * f.scala, (30.0 if f.ricetta == &"nafta" else 17.0) * f.scala, cresce, f.pos.y < 0.5)


## gli aerei parcheggiati col muso avanti stanno ala contro ala: la fila è di traverso
static func lungo_la_fila(m: Mezzo) -> Vector3:
	return m.assetto * Vector3.RIGHT


## la fine di un bersaglio a terra. Falso: non è affar suo
func salta(e: Evento) -> bool:
	var m: Mezzo = viste[e.chi].mezzo if viste.has(e.chi) else null
	if m is Installazione and m.tipo == FUMOGENO:
		return true                          # una granata fumogena si apre con un tonfo: niente palla di fuoco
	if not (m is Installazione) or (FUOCHI.get(m.tipo, [&""]) as Array)[0] != &"fila":
		return false
	for c: Array in CATENA:
		_attesi.append([Mondo.tempo + float(c[0]), e.pos + lungo_la_fila(m) * float(c[1]) * 25.0 + Vector3.UP * 2.0, c[2]])
	return true


func fotogramma() -> void:
	for a: Array in _attesi.duplicate():
		if Mondo.tempo >= a[0]:
			_attesi.erase(a)
			lancia.call(&"aereo", a[1], Vector3.UP, a[2])
	for chi: int in viste:
		var m: Mezzo = viste[chi].mezzo
		if m is Batteria and (m as Batteria).a_tutti:          # un cannone è anche un bersaglio: sbarramento e, distrutto, fuoco
			_contraerea(chi, m as Batteria)
		if m is Installazione:
			if m.vivo:
				_in_piedi[chi] = true
			elif not _fuochi.has(chi) and not fumogeni.acceso(chi) and (m as Installazione).brucia != &"":
				brucia(chi, m.pos, (m as Installazione).brucia, not _in_piedi.has(chi))
		elif m is Nave:
			_nave(chi, m as Nave)
	for i: int in _sfondo.size():
		if not _fuochi.has(SFONDO - i):
			var d: Dictionary = _sfondo[i]
			var dove: Vector3 = Vector3(d["pos"][0], 0.0, d["pos"][1])
			brucia(SFONDO - i, Vector3(dove.x, suolo.call(dove) if suolo.is_valid() else 0.0, dove.z), StringName(d.get("brucia", "nero")), true, StringName(d.get("tipo", "")))
	for f: Fuoco in _fuochi.values():
		_vicino_o_lontano(f)
	colonne.fotogramma()
	sbarramenti.fotogramma()
	fumogeni.fotogramma()


func _vicino_o_lontano(f: Fuoco) -> void:
	var d: float = f.pos.distance_to(Mondo.in_simulazione(_camera.global_position)) if _camera != null and _camera.is_inside_tree() else 0.0
	var acceso: bool = f.id >= 0 and scoppi.acceso(f.id)
	if acceso and d > LONTANO:
		scoppi.togli(f.id)
		f.id = -1
	elif not acceso and d < VICINO:
		if f.id >= 0:
			f.id = -1                        # il posto è servito a uno scoppio: ci si riprova fra un po'
			f.riprova_a = Mondo.tempo + RIPROVA
		elif Mondo.tempo >= f.riprova_a:
			f.id = scoppi.lancia(f.ricetta, f.pos, f.scala, f.verso, Vector3.ZERO, f.pos.y, Mondo.tempo - f.nato)


# chi spara a tutto ciò che vola: si vede da lontano prima ancora che cominci a tirare a noi, e smette quando glielo dicono
func _contraerea(chi: int, b: Batteria) -> void:
	if b.accesa:
		_tacciono[chi] = true
	var spara: bool = b.vivo and (b.accesa or not _tacciono.has(chi))
	if spara and not sbarramenti.acceso(chi):
		sbarramenti.accendi(chi, b.pos, 1.0, GIA_DA)
	elif not spara and sbarramenti.acceso(chi):
		sbarramenti.spegni(chi)
