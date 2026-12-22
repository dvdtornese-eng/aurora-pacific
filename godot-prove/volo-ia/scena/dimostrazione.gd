extends Node3D
## La scena principale della prova: fa avanzare il nucleo a passo fisso e lo disegna. Non decide niente dello stato.
## Argomenti dopo «--»: --da=9 (salta ai 9 secondi), --camera=coda (tiene una sola camera), --battaglia (usa
## nucleo/battaglia.gd invece del movimento di prova), --misure (scrive le misure dei modelli).

const Finta: GDScript = preload("res://scena/finta.gd")
const VistaAereo: GDScript = preload("res://scena/vista_aereo.gd")
const Traccianti: GDScript = preload("res://scena/traccianti.gd")
const Ambiente: GDScript = preload("res://scena/ambiente.gd")
const Regia: GDScript = preload("res://scena/regia.gd")
const BATTAGLIA: String = "res://nucleo/battaglia.gd"

## l'oggetto del nucleo: aerei, passo(), colpi_pos, colpi_vel, colpi_vivi
var sim: RefCounted = null
var viste: Array[VistaAereo] = []
var traccianti: Traccianti = null
var ambiente: Ambiente = null
var regia: Regia = null
var _tempo: float = 0.0


func _ready() -> void:
	# l'interpolazione fra i passi la fanno le viste: quella del motore si spegne per non farla due volte
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var da: float = 0.0
	var camera_fissa: StringName = &""
	var usa_battaglia: bool = false
	var misure: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--da="):
			da = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--camera="):
			camera_fissa = StringName(arg.get_slice("=", 1))
		elif arg == "--battaglia":
			usa_battaglia = true
		elif arg == "--misure":
			misure = true
	if usa_battaglia and ResourceLoader.exists(BATTAGLIA):
		sim = (load(BATTAGLIA) as GDScript).new()
	else:
		sim = Finta.new()

	ambiente = Ambiente.new()
	add_child(ambiente)
	for i: int in roundi(da * 60.0):
		sim.call(&"passo")
	_tempo = da
	for a: Aereo in _aerei():
		var v: VistaAereo = VistaAereo.new()
		add_child(v)
		v.monta(a)
		viste.append(v)
		if misure:
			print("%s: apertura %.2f m, lunghezza %.2f m, scatola %s" % [a.tipo, v.ingombro.size.x, v.ingombro.size.z, v.ingombro])
	traccianti = Traccianti.new()
	add_child(traccianti)
	regia = Regia.new()
	regia.fissa = camera_fissa
	add_child(regia)
	_scegli_soggetto()


func _aerei() -> Array[Aereo]:
	var lista: Array[Aereo] = sim.get(&"aerei")
	return lista


## il soggetto è il giocatore (o il primo americano vivo), il bersaglio il nemico che punta (o il più vicino davanti)
func _scegli_soggetto() -> void:
	var io: VistaAereo = null
	for v: VistaAereo in viste:
		if v.aereo.vivo and (v.aereo.giocatore or (io == null and v.aereo.squadra == Aereo.USA)):
			io = v
	if io == null:
		return
	var nemico: VistaAereo = null
	var migliore: float = INF
	for v: VistaAereo in viste:
		if not v.aereo.vivo or v.aereo.squadra == io.aereo.squadra:
			continue
		var d: float = v.aereo.pos.distance_to(io.aereo.pos)
		if v.aereo.id == io.aereo.intento.bersaglio:
			d = -1.0
		if d < migliore:
			migliore = d
			nemico = v
	regia.soggetto = io
	regia.bersaglio = nemico


func _physics_process(delta: float) -> void:
	sim.call(&"passo")
	_tempo += delta
	for v: VistaAereo in viste:
		v.registra()


func _process(delta: float) -> void:
	var q: float = Engine.get_physics_interpolation_fraction()
	for v: VistaAereo in viste:
		v.aggiorna(q)
	var indietro: float = (1.0 - q) / 60.0
	var pos: PackedVector3Array = sim.get(&"colpi_pos")
	var vel: PackedVector3Array = sim.get(&"colpi_vel")
	var vivi: int = sim.get(&"colpi_vivi")
	traccianti.aggiorna(pos, vel, vivi, indietro)
	if regia.soggetto != null:
		regia.aggiorna(_tempo - indietro, delta, (regia.soggetto as VistaAereo).aereo.vel)
	ambiente.segui(regia.global_position)
