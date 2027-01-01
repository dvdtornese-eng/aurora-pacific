class_name EffettiAerei
extends Node3D
## Ciò che un aereo si lascia dietro finché vola: vapore alle estremità in virata stretta, fumo, fuoco, la colonna nera di chi cade.
## La simulazione dice solo «fuma», «brucia», «abbattuto»; qui lo stato si tiene acceso e si scrive uno sbuffo ogni tot metri di
## strada, così il fumo è continuo a qualunque velocità e a qualunque numero di fotogrammi al secondo.
## Il fumo che si vede uscire è un nastro continuo; gli sbuffi ci compaiono dentro solo quando sono così larghi da toccarsi
## (due o tre secondi dopo): prima sarebbero palline in fila, e Davide non le vuole.

const FIAMME: int = 3                    ## posti in fondo al disegno, riscritti a ogni fotogramma per restare sull'aereo
const RITMO: float = 21.0                ## sbuffi al secondo al massimo
const PASSO: float = 4.5                 ## metri fra uno sbuffo e l'altro, se il ritmo lo permette
const PASSAGGIO: float = 0.08            ## s in cui la scia di prima continua sotto quella nuova
const ALONE_AEREO_M: float = 11.0         ## il chiarore di notte attorno a un aereo in fiamme
const LONTANO: float = 6000.0            ## oltre, niente sbuffi: resta il nastro
const CARICO_VAPORE: float = 4.2         ## g a cui il vapore comincia a vedersi
const PIENA_POTENZA: float = 0.97        ## giri (0..1) da cui il motore è a tutta: lascia il suo filo di fumo caldo
const SCIA_MOTORE_M: float = 600.0       ## m: oltre, niente filo
const SCIA_MOTORE_ALTRI: int = 3         ## aerei vicini oltre a chi gioca che lo lasciano (sul telefono nessuno)
const FUMI: Dictionary[StringName, int] = {&"bianco": 0, &"vapore": 0, &"olio": 1, &"nero": 1}

class Stato:
	var id: int
	var vista: VistaMezzo
	var fumo: float = 0.0
	var strato: int = 0
	var stile: StringName = &""           ## il nastro che sta scrivendo
	var prima: StringName = &""           ## quello di prima, che si assottiglia mentre comincia il nuovo
	var prima_fino: float = 0.0
	var fuoco: float = 0.0
	var caduta: bool = false
	var da: Vector3                       ## dove nasce, in metri nell'aereo
	var nodo: MultiMeshInstance3D
	var n: int = 0
	var nato: float = 0.0
	var pos: Vector3
	var ora: float = -1.0
	var resto: float = 0.0
	var finito: float = -1.0              ## da quest'ora non esce più niente

var scoppi: Scoppi
var nastri: Nastri
var viste: Dictionary[int, VistaMezzo] = {}
var giocatore: int = -1
var massimo: int = 16                     ## aerei che fumano insieme
var _perdite: Dictionary[int, Vector4] = {}   ## serbatoi bucati: da dove esce (metri nell'aereo) e quanto
var _camera: Camera3D
var _stati: Dictionary[int, Stato] = {}
var _liberi: Array[MultiMeshInstance3D] = []


func imposta_profilo(p: ProfiloGrafico) -> void:
	massimo = 8 if p.leggero() else 16
	_stati.clear()
	_liberi.clear()


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func svuota() -> void:
	for id: int in _stati.keys():
		_libera(_stati[id])
	_stati.clear()
	_perdite.clear()


func fumo(id: int, nome: StringName, forza: float, locale: Vector3) -> void:
	var s: Stato = _stato(id, forza > 0.0, locale)
	if s != null:
		s.fumo = forza
		s.strato = FUMI.get(nome, 1)


func fuoco(id: int, forza: float, locale: Vector3) -> void:
	var s: Stato = _stato(id, forza > 0.0, locale)
	if s == null:
		return
	if s.fuoco <= 0.0 and forza > 0.0:
		s.da = locale
		s.nato = Mondo.tempo
	s.fuoco = forza


## un serbatoio bucato: la riga bianca del carburante, sottile e lunga, dall'ala
func perdita(id: int, forza: float, locale: Vector3) -> void:
	if forza <= 0.0:
		_perdite.erase(id)
	elif _perdite.has(id) or _perdite.size() < massimo:
		_perdite[id] = Vector4(locale.x, locale.y, locale.z, forza)


## chi è abbattuto cade in una colonna nera, che bruci già o no
func abbattuto(id: int) -> void:
	var s: Stato = _stato(id, true, SulModello.motore(viste[id]) if viste.has(id) else Vector3.ZERO)
	if s != null:
		_perdite.erase(id)
		s.caduta = true
		s.fumo = 1.0
		s.strato = 1


## l'aereo non c'è più (esploso, in acqua, a terra): il fumo che ha lasciato resta e finisce da solo
func via(id: int) -> void:
	_perdite.erase(id)
	var s: Stato = _stati.get(id)
	if s != null:
		_spegni(s)


func brucia(id: int) -> bool:
	var s: Stato = _stati.get(id)
	return s != null and s.fuoco > 0.0


## di notte: un aereo in fiamme si vede da lontano, e vicino all'acqua ci si specchia (EffettiNotte)
func luci(l: LuciNotte) -> void:
	for s: Stato in _stati.values():
		if s.fuoco > 0.0 and s.finito < 0.0 and is_instance_valid(s.vista):
			var p: Vector3 = Mondo.in_simulazione(s.vista.global_transform * s.da)
			var k: float = clampf(s.fuoco + 0.3, 0.4, 1.0)
			l.alone(p, ALONE_AEREO_M, 0.3 * k, LuciNotte.FUOCO)      # più stretto e tenue di quello di un incendio: l'aereo deve restare visibile
			if p.y < 700.0:
				l.riflesso(p, 3.2, 1.6 * k, LuciNotte.FUOCO)


func quanti() -> int:
	return _stati.size()


func fotogramma() -> void:
	var altri: int = 0
	for id: int in viste:
		_vapore(viste[id])
		if id == giocatore:
			_scia_motore(viste[id])
		elif massimo > 8 and altri < SCIA_MOTORE_ALTRI and _scia_motore(viste[id]):
			altri += 1
	for id: int in _perdite:
		if viste.has(id) and is_instance_valid(viste[id]):
			var q: Vector4 = _perdite[id]
			nastri.punto(id * 8 + 3, &"carburante", Mondo.in_simulazione(viste[id].global_transform * Vector3(q.x, q.y, q.z)),
				clampf(q.w * 2.5, 0.8, 1.0) * (0.5 if id == giocatore else 1.0), lerpf(0.8, 1.3, q.w))
	for id: int in _stati.keys():
		var s: Stato = _stati[id]
		if s.finito >= 0.0:
			if Mondo.tempo > s.finito + 7.0:
				_libera(s)
				_stati.erase(id)
			continue
		if not viste.has(id) or not is_instance_valid(s.vista):
			_spegni(s)
			continue
		_esce(s)


func _stato(id: int, serve: bool, locale: Vector3) -> Stato:
	var s: Stato = _stati.get(id)
	if s != null and s.finito >= 0.0 and serve:
		_libera(s)
		s = null
	if s == null and serve and viste.has(id):
		if _stati.size() >= massimo:
			return null
		s = Stato.new()
		s.id = id
		s.vista = viste[id]
		s.da = locale
		s.nato = Mondo.tempo
		s.nodo = _liberi.pop_back() if not _liberi.is_empty() else scoppi.disegno_aereo()
		_stati[id] = s
	return s


func _spegni(s: Stato) -> void:
	if s.finito >= 0.0:
		return
	s.finito = Mondo.tempo
	for i: int in FIAMME:
		_fiamma_spenta(s, i)


func _libera(s: Stato) -> void:
	if s.nodo == null or not is_instance_valid(s.nodo):
		return
	var rid: RID = s.nodo.multimesh.get_rid()
	for i: int in Scoppi.SBUFFI_AEREO:
		RenderingServer.multimesh_instance_set_transform(rid, i, Traccianti.NIENTE)
	_liberi.append(s.nodo)
	s.nodo = null


func _esce(s: Stato) -> void:
	var ora: float = Mondo.tempo
	var t: Transform3D = s.vista.global_transform
	var pos: Vector3 = Mondo.in_simulazione(t * s.da)
	var mia: bool = s.id == giocatore
	var forza: float = maxf(s.fumo, s.fuoco)
	if s.ora < 0.0 or ora < s.ora or ora - s.ora > 0.5:
		s.pos = pos
		s.ora = ora
	if forza <= 0.02:
		s.pos = pos
		s.ora = ora
		for i: int in FIAMME:
			_fiamma_spenta(s, i)
		return
	# uno stile diverso quando prende fuoco: è un'altra scia, che comincia da un altro punto dell'aereo
	var stile: StringName = &"brucia" if s.fuoco > 0.0 or s.caduta else (&"fumo_scuro" if s.strato == 1 else &"fumo_chiaro")
	if s.stile != stile and s.stile != &"":
		if s.prima != &"":
			nastri.stacca(s.id * 8 + 2, s.prima)
		s.prima = s.stile
		s.prima_fino = ora + PASSAGGIO
	s.stile = stile
	if s.prima != &"":
		# le due punte sfumate si accavallano: chiudere la prima di colpo lasciava un vuoto di dieci metri nel fumo. Solo le punte,
		# perché due nastri pieni uno sull'altro si disegnano a strisce (chi sta davanti cambia da un tratto all'altro)
		if ora < s.prima_fino:
			nastri.punto(s.id * 8 + 2, s.prima, pos, clampf(forza * (0.5 if mia else 1.0), 0.15, 1.0), lerpf(0.75, 1.0, forza))
		else:
			nastri.stacca(s.id * 8 + 2, s.prima)
			s.prima = &""
	nastri.punto(s.id * 8 + 2, stile, pos, clampf(forza * (0.5 if mia else 1.0), 0.15, 1.0), lerpf(0.75, 1.0, forza))
	var vel: Vector3 = s.vista.mezzo.vel
	var strada: float = s.pos.distance_to(pos)
	var dt: float = ora - s.ora
	if dt > 0.0 and _distanza(pos) < LONTANO:
		var strato: int = 2 if s.fuoco > 0.0 else s.strato
		var passo: float = maxf(PASSO, strada / dt / RITMO)
		# fermo o quasi (sul ponte): si conta il tempo, non la strada
		if strada / dt < 8.0:
			passo = maxf(strada / dt / 5.0, 0.02)
		s.resto += strada
		var quanti_sbuffi: int = mini(int(s.resto / passo), 12)
		for i: int in quanti_sbuffi:
			s.resto -= passo
			var f: float = clampf(1.0 - s.resto / maxf(strada, 1e-4), 0.0, 1.0)
			var seme: float = fposmod(float(s.n) * 0.6180339887 + s.id * 0.137, 1.0)
			var lato: Vector3 = Vector3(fposmod(seme * 7.0, 1.0) - 0.5, fposmod(seme * 13.0, 1.0) - 0.5, fposmod(seme * 29.0, 1.0) - 0.5)
			scoppi.sbuffo(s.nodo.multimesh.get_rid(), s.n % (Scoppi.SBUFFI_AEREO - FIAMME), strato, s.pos.lerp(pos, f), vel * 0.22 + lato * 3.0,
				lerpf(s.ora, ora, f), lerpf(0.55, 1.0, forza) * (1.25 if s.caduta else 1.0) * (0.75 if mia else 1.0), lerpf(0.5, 1.0, forza) * (0.45 if mia else 1.0), seme)
			s.n += 1
		s.resto = minf(s.resto, passo * 3.0)
	s.pos = pos
	s.ora = ora
	if s.fuoco > 0.0:
		var dietro: Vector3 = (-vel.normalized() + Vector3.UP * (0.12 if vel.length() > 20.0 else 6.0)).normalized()
		for i: int in FIAMME:
			var lungo: float = lerpf(0.5, 1.0, s.fuoco) * (1.0 - 0.18 * i) * (0.7 if mia else 1.0)
			scoppi.sbuffo(s.nodo.multimesh.get_rid(), Scoppi.SBUFFI_AEREO - 1 - i, 3, pos + dietro * (0.9 * i), dietro, s.nato - 0.37 * i, lungo, 1.0, 0.1 + 0.31 * i)
	else:
		for i: int in FIAMME:
			_fiamma_spenta(s, i)
	s.nodo.custom_aabb = AABB(Mondo.in_scena(pos) - Vector3.ONE * 700.0, Vector3.ONE * 1400.0)


func _fiamma_spenta(s: Stato, i: int) -> void:
	RenderingServer.multimesh_instance_set_transform(s.nodo.multimesh.get_rid(), Scoppi.SBUFFI_AEREO - 1 - i, Traccianti.NIENTE)


# il vapore che si stacca dalle estremità alari quando si tira forte
func _vapore(v: VistaMezzo) -> void:
	var a: Aereo = v.mezzo as Aereo
	if a == null or not a.vivo or a.vel.length_squared() < 4900.0:
		return
	var f: float = clampf((absf(a.carico) - CARICO_VAPORE) / 2.5, 0.0, 1.0)
	if f <= 0.0 or _distanza(a.pos) > 2500.0:
		return
	for i: int in 2:
		var punta: Vector3 = v.scheda.punto(&"luci", i) if v.scheda != null and v.scheda.punti.has(&"luci") else Vector3((0.5 - i) * v.misure().x, 0.0, 0.3)
		nastri.punto(a.id * 8 + i, &"condensa", Mondo.in_simulazione(v.global_transform * punta), f, 1.0)


# il filo di fumo caldo dei motori a tutta: corto e tenue, uno per collettore (al più quattro). Chi è colpito fuma già per conto suo
func _scia_motore(v: VistaMezzo) -> bool:
	var a: Aereo = v.mezzo as Aereo
	if a == null or not a.vivo or a.giri <= PIENA_POTENZA or a.vel.length_squared() < 900.0 or v.scheda == null or _stati.has(a.id):
		return false
	if (a.danni is Danni and (a.danni as Danni).motore_fermo != 0) or (a.id != giocatore and _distanza(a.pos) > SCIA_MOTORE_M):
		return false
	var quanti_scarichi: int = mini((v.scheda.punti.get(&"scarichi", []) as Array).size(), 4)
	for i: int in quanti_scarichi:
		# i numeri 4..7 dell'aereo: 0 e 1 sono le estremità alari, 2 il fumo, 3 il carburante
		nastri.punto(a.id * 8 + 4 + i, &"scarico", Mondo.in_simulazione(v.global_transform * (v.scheda.punto(&"scarichi", i) + Vector3(0.0, 0.0, 0.6))))
	return quanti_scarichi > 0


func _distanza(pos: Vector3) -> float:
	if _camera == null or not _camera.is_inside_tree():
		return 0.0
	return Mondo.in_scena(pos).distance_to(_camera.global_position)
