class_name Trailer
extends Node3D
## Il video di presentazione: una scena sola che monta una ripresa dopo l'altra come dice trailer.json, tutta col motore e coi modelli del
## gioco. A passi fissi, sempre con le stesse immagini: si filma con Movie Maker (strumenti/effetti/trailer.sh) o si guarda dal vivo.
## Opzioni (dopo `--`):
##   --profilo=high            --riprese=1,4        solo quelle
##   --fotogrammi=CARTELLA     salva ogni fotogramma (f00000.jpg, contati sul trailer intero); quelli che ci sono già non si rifanno
##   --ritaglio=1280x720       si disegna un quadro più grande e se ne tiene il centro: ai bordi le nuvole appena entrate hanno la grana
##   --istanti=0.5,4.2         niente filmato: una foto a quei secondi del trailer, in --foto=CARTELLA
##   --ogni=0.1                una foto ogni tot secondi di ogni ripresa scelta
##   --mappa=rabaul            solo le riprese girate lì. Un giro ha una mappa sola: senza, vale quella della prima ripresa scelta
##   --mappe                   niente immagini: scrive le mappe che servono, una per riga (per trailer.sh)
##   --fps=120                 fotogrammi al secondo che si salvano (60 se non si dice): fusi a gruppi danno il mosso vero di una cinepresa
##   --dati=FILE.json          un altro copione
##   --racconta                niente immagini: scrive dove sta ogni aereo nel quadro, quanto è inclinato e quanto tira (--in-piedi)
##   --suoni=FILE.json         niente immagini: scrive dove e quando suona ogni motore, raffica e scoppio (per trailer_audio.py)
##   --solo=effetti            senza cielo, mare, isole e nuvole (per provare in fretta)
## Chi c'è e che cosa succede: RipresaFilm. Qui si mette in scena e basta.

signal finito

const PEZZI: Array[StringName] = [&"cielo", &"isole", &"oceano", &"nuvole"]
const PilotaParla := preload("res://effetti/trailer/pilota_parla.gd")
const FPS: int = 60
const FINITO: int = 30                     ## al secondo nel video che si consegna: `--fps` è un suo multiplo
const DT: float = 1.0 / FPS
const RISCALDO: int = 14                  ## disegni non registrati a ogni stacco: nuvole e antialias hanno già la loro storia


## disegni in più dopo che tutti hanno fatto il loro fotogramma e prima di quello vero (come in prove/mondo/filmato.gd)
class Riscaldo:
	extends Node
	var quanti: int = 0
	var radice: Node
	var cielo: Node
	var nuvole: Node

	func _ready() -> void:
		process_priority = 2000

	func _process(_delta: float) -> void:
		if quanti <= 0:
			return
		while cielo != null and cielo.has_method(&"toni_in_corso") and cielo.call(&"toni_in_corso"):
			cielo.call(&"_avanza_toni")
		for n: Node in radice.find_children("*", "Node3D", true, false):
			(n as Node3D).force_update_transform()
		for i: int in quanti:
			RenderingServer.force_draw(false, DT)
			var effetto: Object = nuvole.get(&"_effetto") if nuvole != null and i == 0 else null
			if effetto != null and (effetto.get(&"al_cambio") as Callable).is_valid():
				(effetto.get(&"al_cambio") as Callable).call()      # al primo disegno le nuvole creano le loro immagini: si collegano subito
		quanti = 0


var film: Dictionary = {}
var fps: int = FPS
var ripresa: RipresaFilm
var _opzioni: Dictionary[String, String] = {}
var _profilo: ProfiloGrafico
var _mappa: String = ""
var _pezzi: Dictionary[StringName, Node] = {}
var _effetti: Effetti
var _viste: Dictionary[int, VistaMezzo] = {}
var _da_fare: Array[Dictionary] = []
var _t: float = 0.0
var _bocche: Dictionary = {}   ## id aereo → PilotaParla: chi ha il primo piano col pilota che parla
var _passo: int = 0
var _quadro: Vector2i = Vector2i.ZERO     ## il pezzo di immagine che si tiene, al centro; zero = tutta
var _riscaldo: Riscaldo = Riscaldo.new()
var _titolo: TitoloFilm = TitoloFilm.new()

@onready var _camera: Camera3D = $Camera
@onready var _palco: Node3D = $Palcoscenico


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	film = RipresaFilm.leggi(_opzioni.get("dati", RipresaFilm.DATI))
	fps = _opzioni.get("fps", str(FPS)).to_int()
	if _opzioni.has("mappe"):
		var viste: Dictionary[String, bool] = {}
		for n: int in _scelte():
			viste[RipresaFilm.mappa_di(film, n)] = true
		for m: String in viste:
			print("MAPPA ", m)
		get_tree().quit()
		return
	if _opzioni.has("racconta"):
		for n: int in _scelte():
			print(RipresaFilm.new(film, n, _opzioni.has("in-piedi")).racconta(9.0 / 16.0 if _opzioni.has("in-piedi") else 16.0 / 9.0))
		get_tree().quit()
		return
	if _opzioni.has("suoni"):
		var tutto: Dictionary = {"fps": fps, "musica": film["musica"], "durata": film["riprese"][-1]["a"], "riprese": _scelte().map(_suoni_di)}
		FileAccess.open(_opzioni["suoni"], FileAccess.WRITE).store_string(JSON.stringify(tutto))
		get_tree().quit()
		return
	_mappa = _opzioni.get("mappa", RipresaFilm.mappa_di(film, _scelte()[0]))
	_profilo = load("res://profili/%s.tres" % _opzioni["profilo"]) as ProfiloGrafico if _opzioni.has("profilo") else Impostazioni.profilo_grafico()
	if _opzioni.has("ritaglio"):
		_quadro = Vector2i(_opzioni["ritaglio"].get_slice("x", 0).to_int(), _opzioni["ritaglio"].get_slice("x", 1).to_int())
	Mondo.scorre = false
	Mondo.origine_spostata.connect(func(_s: Vector3) -> void: _palco.position = -Mondo.origine)
	_palco.position = -Mondo.origine
	ScenaVolo.applica_profilo(get_viewport(), _profilo)
	for nome: StringName in PEZZI:
		if _opzioni.get("solo", "") != "effetti":
			_monta(nome)
	_effetti = _monta(&"effetti") as Effetti
	_effetti.metti_viste(_viste)
	_effetti.chiazze.metti_oceano(_pezzi.get(&"oceano"))
	_effetti._isole = _pezzi.get(&"isole")
	_riscaldo.radice = self
	_riscaldo.cielo = _pezzi.get(&"cielo")
	_riscaldo.nuvole = _pezzi.get(&"nuvole")
	add_child(_riscaldo)
	add_child(_titolo)
	var scelte: Array[int] = _scelte()
	if _opzioni.has("istanti") or _opzioni.has("ogni"):
		await _fotografa(scelte)
	else:
		await _gira(scelte)
	finito.emit()
	if get_tree().current_scene == self:
		get_tree().quit()


func _scelte() -> Array[int]:
	var scelte: Array[int] = []
	for n: int in range(1, (film["riprese"] as Array).size() + 1):
		if (not _opzioni.has("riprese") or str(n) in _opzioni["riprese"].split(",")) and _ha_istanti(n):
			if _mappa.is_empty() or RipresaFilm.mappa_di(film, n) == _mappa:
				scelte.append(n)
	return scelte


func _monta(nome: StringName) -> Node:
	var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
	if nome == &"isole":
		n.call(&"imposta_mappa", _mappa)
	add_child(n)
	_pezzi[nome] = n
	if n.has_method(&"imposta_profilo"):
		n.call(&"imposta_profilo", _profilo)
	if n.has_method(&"imposta_camera"):
		n.call(&"imposta_camera", _camera)
	return n


func _gira(scelte: Array[int]) -> void:
	for n: int in scelte:
		var q: Dictionary = film["riprese"][n - 1]
		# i fotogrammi si contano sul trailer intero: riprese filmate una per una si riattaccano senza buchi né doppioni
		var primo: int = _stacco(q["da"])
		var pronta: bool = false
		for i: int in range(primo, _stacco(q["a"])):
			var via: String = "%s/f%05d.jpg" % [_opzioni.get("fotogrammi", ""), i]
			if _opzioni.has("fotogrammi") and FileAccess.file_exists(via):
				pronta = false                       # si disegna solo ciò che manca: dopo un salto si rimonta la ripresa e la si scalda da capo
				continue
			await get_tree().process_frame           # si tocca la scena solo dopo l'attesa: se no l'ultimo fotogramma di prima si rovina
			if not pronta:
				# il primo disegno dopo uno stacco si butta: le nuvole non hanno ancora la loro storia ed escono piene di grana
				for volta: int in 2:
					_prepara(n)
					_avanza(float(i) / fps - float(q["da"]))
					if volta == 0:
						await RenderingServer.frame_post_draw
						await get_tree().process_frame
				pronta = true
				print("RIPRESA %d «%s» dal fotogramma %d" % [n, ripresa.nome, i])
			_avanza(float(i) / fps - float(q["da"]))
			if _opzioni.has("fotogrammi"):
				await RenderingServer.frame_post_draw
				_salva(via, 0.96)


## con `--istanti` contano solo le riprese in cui cadono: così la mappa è quella giusta anche senza dire quale
func _ha_istanti(n: int) -> bool:
	var q: Dictionary = film["riprese"][n - 1]
	return not _opzioni.has("istanti") or Array(_opzioni["istanti"].split(",", false)).any(
		func(s: String) -> bool: return s.to_float() >= float(q["da"]) and s.to_float() < float(q["a"]))


func _suoni_di(n: int) -> Dictionary:
	var r: Dictionary = RipresaFilm.new(film, n, _opzioni.has("in-piedi")).suoni()
	r["primo"] = _stacco(film["riprese"][n - 1]["da"])      # chi monta e chi controlla taglia dove si è girato, senza rifare il conto
	r["fine"] = _stacco(film["riprese"][n - 1]["a"])
	r["fitta"] = film["riprese"][n - 1].get("fitta", false)  # da girare quattro volte più fitta: un aereo sfiora la cinepresa
	return r


## il fotogramma in cui si stacca, sulla griglia dei 30 al secondo del video finito: chi li fonde a gruppi non mescola mai due riprese
func _stacco(s: float) -> int:
	return roundi(s * FINITO) * (fps / FINITO)


func _fotografa(scelte: Array[int]) -> void:
	for n: int in scelte:
		var q: Dictionary = film["riprese"][n - 1]
		var quando: Array[float] = []
		if _opzioni.has("ogni"):
			var t: float = float(q["da"])
			while t < float(q["a"]) - 1e-4:
				quando.append(t)
				t += _opzioni["ogni"].to_float()
		for s: String in _opzioni.get("istanti", "").split(",", false):
			if s.to_float() >= float(q["da"]) and s.to_float() < float(q["a"]):
				quando.append(s.to_float())
		var fatta: bool = false
		for t: float in quando:
			await get_tree().process_frame
			if not fatta:
				_prepara(n)
				fatta = true
			_avanza(t - float(q["da"]))
			_riscaldo.quanti = RISCALDO
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var via: String = "%s/t%05.2f-r%d.jpg" % [_opzioni.get("foto", "/tmp"), t, n]
			_salva(via, 0.92)
			print("FOTO ", via)


func _salva(via: String, buona: float) -> void:
	var im: Image = get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	if _quadro != Vector2i.ZERO:
		im = im.get_region(Rect2i((im.get_size() - _quadro) / 2, _quadro))
	im.save_jpg(via, buona)


## monta la ripresa: luce, tempo, origine, aerei, navi e camera cambiano tutti insieme; poi si vola fino all'inizio senza disegnare
func _prepara(n: int) -> void:
	for v: VistaMezzo in _viste.values():
		v.free()
	_viste.clear()
	ripresa = RipresaFilm.new(film, n, get_viewport().get_visible_rect().size.aspect() < 1.0)
	var a: Dictionary = ripresa.ambiente
	Mondo.tempo = float(a.get("tempo", 100.0)) - VoloFilm.PRIMA
	Mondo.imposta(a["ora"], a["livello"], a.get("foschia", 0.0))
	Mondo.metti_origine(ripresa.camera(0.0).origin)
	_effetti.svuota()
	for x: RipresaFilm.Attore in ripresa.attori.values():
		if x.finto:
			continue
		var m := Aereo.new()
		m.id = x.id
		m.tipo = x.tipo
		m.squadra = x.squadra
		m.livrea = x.livrea
		m.giri = x.giri
		_vesti(VistaAereo.new(), m, x.posa(-VoloFilm.PRIMA))
		var p: PilotaInCabina = (_viste[x.id] as VistaAereo).pilota()
		if p != null:
			p.mani_ferme = true                       # come vuole Davide: gira la testa, non alza le mani
			if x.parla != "":                          # e in primo piano parla (chiesto da Davide)
				_bocche[x.id] = PilotaParla.siedi(p, StringName(x.parla), x.parla_frase, x.parla_da)
	for s: RipresaFilm.Scafo in ripresa.scafi.values():
		var m := Nave.new()
		m.id = s.id
		m.tipo = s.tipo
		m.squadra = s.squadra
		m.classe = s.classe
		m.nodi = s.nodi
		m.timone = clampf(rad_to_deg(s.virata) / 2.0, -1.0, 1.0)
		_vesti(VistaNave.new(), m, s.posa(-VoloFilm.PRIMA))
		if _pezzi.has(&"oceano"):
			_pezzi[&"oceano"].call(&"aggiungi_scafo", _viste[s.id], m.lunga(), m.larga(), s.nodi, false, rad_to_deg(s.virata))
	for o: RipresaFilm.Caduta in ripresa.cadute.values():
		var m := Ordigno.new()
		m.id = o.id
		m.tipo = o.tipo
		m.squadra = o.squadra
		_vesti(VistaOrdigno.new(), m, o.posa(o.da))
		_viste[o.id].visible = false
	_da_fare = ripresa.eventi.duplicate()
	_passo = 0
	_t = -VoloFilm.PRIMA
	_titolo.testo(film["titolo"], ripresa.dati.get("titolo", {}), Vector2(_quadro) / Vector2(get_tree().root.size))
	# la camera va al suo posto prima di volare fino all'inizio: il pilota decide da lì se è vicino, se no la sua testa dipende dalla ripresa di prima
	_camera.global_transform = Transform3D(ripresa.camera(0.0).basis, Mondo.in_scena(ripresa.camera(0.0).origin))
	_avanza(0.0)
	_riscaldo.quanti = RISCALDO                  # si scalda sul primo fotogramma che si vede, dovunque si cominci


func _vesti(v: VistaMezzo, m: Mezzo, dove: Transform3D) -> void:
	m.pos = dove.origin
	m.assetto = dove.basis.get_rotation_quaternion()
	_palco.add_child(v)
	v.prepara(m, _profilo)
	_viste[m.id] = v


## porta la scena al secondo t della ripresa, a passi di un sessantesimo
func _avanza(t: float) -> void:
	while _t < t - 1e-6:
		var dt: float = minf(DT, t - _t)
		_t += dt
		_passo += 1
		Mondo.segna(float(ripresa.ambiente.get("tempo", 100.0)) + _t)
		_muovi(dt)
		while not _da_fare.is_empty() and float(_da_fare[0]["t"]) <= _t:
			_fai(_da_fare.pop_front())
		_effetti.fotogramma(dt)
	var c: Transform3D = ripresa.camera(_t)
	_camera.fov = ripresa.campo(_t)
	if _quadro != Vector2i.ZERO:
		_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_camera.fov) * 0.5) * float(get_tree().root.size.y) / _quadro.y))
	_camera.near = ripresa.vicino()
	_camera.global_transform = Transform3D(c.basis, Mondo.in_scena(c.origin))
	_titolo.mostra(_t, ripresa.durata)


func _muovi(dt: float) -> void:
	for x: RipresaFilm.Attore in ripresa.attori.values():
		if not _viste.has(x.id):
			continue
		var v: VistaAereo = _viste[x.id] as VistaAereo
		var m: Aereo = v.mezzo as Aereo
		var ora: Transform3D = x.posa(_t)
		var prima: Transform3D = x.posa(_t - 0.05)
		var gira: Vector3 = (prima.basis.inverse() * ora.basis).get_euler() / 0.05     # rad/s negli assi dell'aereo
		m.pos = ora.origin
		m.assetto = ora.basis.get_rotation_quaternion()
		m.vel = x.vel(_t)
		m.tas = m.vel.length()
		m.carico = x.volo.carico(_t - x.ritardo)
		m.bancata = x.volo.bancata(_t - x.ritardo)
		m.omega = gira
		# le superfici fanno quello che l'aereo sta facendo
		m.comandi.rollio = clampf(-gira.z / 1.4, -1.0, 1.0)
		m.comandi.beccheggio = clampf((m.carico - 1.0) * 0.14 + gira.x * 0.5, -1.0, 1.0)
		m.comandi.imbardata = clampf(m.comandi.rollio * 0.3, -1.0, 1.0)
		var p: PilotaInCabina = v.pilota()
		if p != null and x.guarda != null and _t >= x.guarda_da:
			p.bersaglio = m.pos + Mondo.direzione_sole() * 2000.0 if x.guarda is String else ripresa.attori[int(x.guarda)].pos(_t)
		v.passo_fatto()
		v.disegna(1.0, dt)
		if _bocche.has(x.id):
			_bocche[x.id].aggiorna(_t)
	for o: RipresaFilm.Caduta in ripresa.cadute.values():
		var v: VistaMezzo = _viste[o.id]
		v.visible = _t >= o.da and _t < o.fino + 0.05
		v.mezzo.pos = o.pos(minf(_t, o.fino))
		v.mezzo.assetto = o.posa(minf(_t, o.fino)).basis.get_rotation_quaternion()
		v.mezzo.vel = o.vel(minf(_t, o.fino))
		v.passo_fatto()
		v.disegna(1.0, dt)
	for s: RipresaFilm.Scafo in ripresa.scafi.values():
		var n: Nave = _viste[s.id].mezzo as Nave
		var qui: Vector3 = s.pos(_t)
		n.pos = Vector3(qui.x, n.pos.y, qui.z)
		n.rotta = s.rotta(_t)
		n.vel = (s.pos(_t + 0.05) - s.pos(_t - 0.05)) / 0.1
		Navigazione.posa(n, Mondo.tempo, 1.0)
		_viste[s.id].passo_fatto()
		_viste[s.id].disegna(1.0, dt)


func _fai(e: Dictionary) -> void:
	var v: VistaMezzo = _viste.get(int(e.get("chi", -1)))
	var locale: Vector3 = VoloFilm.punto(_lista(e.get("locale", [0.0, 0.0, 0.0])))
	var pos: Vector3 = VoloFilm.punto(e["pos"]) if e.has("pos") else (v.mezzo.pos + v.mezzo.assetto * locale if v != null else Vector3.ZERO)
	if e.has("lancia"):
		_effetti.lancia(StringName(e["lancia"]), pos, VoloFilm.punto(_lista(e.get("verso", [0.0, 1.0, 0.0]))), e.get("scala", 1.0), VoloFilm.punto(e.get("vel", [0.0, 0.0, 0.0])))
		return
	var ev := Evento.new(Evento.Tipo.keys().find(e["evento"]) as Evento.Tipo, pos)
	ev.passo = _passo
	ev.chi = int(e.get("chi", -1))
	ev.da = int(e.get("da", -1))
	ev.nome = StringName(e.get("nome", ""))
	ev.forza = e.get("forza", 1.0)
	ev.verso = VoloFilm.punto(_lista(e.get("verso", [0.0, 1.0, 0.0])))
	if e.has("vel"):
		ev.vel = VoloFilm.punto(_lista(e["vel"]))
	if v != null and not e.has("pos"):
		# «locale» è un punto del modello che si vede; gli eventi parlano in metri dalla sagoma dei conti
		ev.pos = pos - v.mezzo.assetto * SulModello.scarto(v)
		ev.vel = v.mezzo.vel
	_effetti.evento(ev)
	if e.get("sparisce", false) and v != null:
		v.queue_free()
		_viste.erase(ev.chi)


static func _lista(v: Variant) -> Array:
	return [v.x, v.y, v.z] if v is Vector3 else v
