extends Node
## Misura l'avvio e il percorso vero (attesa → menu → briefing → volo → tutti gli effetti): durata di ogni fase, fotogramma peggiore e
## pipeline compilate. Si lancia in una finestra vera:  godot --path godot res://strumenti/interfaccia/misura_attesa.tscn -- [--volo=10]
## I tempi senza scheda grafica non valgono in assoluto: contano il conto delle compilazioni e il confronto prima/dopo.

const TIPI: Array[String] = ["CANVAS", "MESH", "SURFACE", "DRAW", "SPECIALIZATION"]

var _principale: Principale
var _secondi_volo: float = 10.0
var _ultimo: int = 0
var _fase: String = ""
var _da: int = 0
var _inizio: PackedInt64Array = []
var _fotogrammi: int = 0
var _peggiore: float = 0.0
var _lenti: int = 0            ## fotogrammi oltre un secondo
var _righe: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--volo="):
			_secondi_volo = a.get_slice("=", 1).to_float()
	print("MISURA primo script a %d ms dall'avvio" % Time.get_ticks_msec())
	_comincia("avvio")
	await RenderingServer.frame_post_draw
	print("MISURA primo fotogramma a %d ms dall'avvio" % Time.get_ticks_msec())
	_giro.call_deferred()


static func conti() -> PackedInt64Array:
	var c: PackedInt64Array = []
	for t: String in TIPI:
		c.append(RenderingServer.get_rendering_info(ClassDB.class_get_integer_constant("RenderingServer", "RENDERING_INFO_PIPELINE_COMPILATIONS_" + t)))
	return c


func _comincia(fase: String) -> void:
	_chiudi_fase()
	_fase = fase
	_da = Time.get_ticks_msec()
	_ultimo = Time.get_ticks_usec()
	_inizio = conti()
	_fotogrammi = 0
	_peggiore = 0.0
	_lenti = 0


func _chiudi_fase() -> void:
	if _fase.is_empty():
		return
	var ora: PackedInt64Array = conti()
	var d: PackedStringArray = []
	for i: int in TIPI.size():
		d.append("%s=%d" % [TIPI[i].to_lower(), ora[i] - _inizio[i]])
	var riga: String = "FASE %-12s %6.1f s · %4d fotogrammi · peggiore %6.0f ms · oltre 1 s: %d · %s" % [_fase, (Time.get_ticks_msec() - _da) / 1000.0, _fotogrammi, _peggiore, _lenti, " ".join(d)]
	print(riga)
	_righe.append(riga)


func _process(_delta: float) -> void:
	var ora: int = Time.get_ticks_usec()
	var ms: float = (ora - _ultimo) / 1000.0
	_ultimo = ora
	_fotogrammi += 1
	_peggiore = maxf(_peggiore, ms)
	_lenti += 1 if ms > 1000.0 else 0


func _passano(secondi: float, almeno: int = 4) -> void:
	var fine: int = Time.get_ticks_msec() + int(secondi * 1000.0)
	var n: int = 0
	while Time.get_ticks_msec() < fine or n < almeno:
		await get_tree().process_frame
		n += 1


func _aspetta_scena(nome: StringName) -> void:
	while _principale.scena != nome:
		await get_tree().process_frame


func _giro() -> void:
	Impostazioni.salva_su_disco = false
	# con la schermata d'attesa il menu arriva dopo la preparazione: le due fasi si contano a parte
	_comincia("attesa")
	_principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	add_child(_principale)
	for n: Node in _principale.get_children():
		if n is Attesa:
			_segui((n as Attesa).preparazione)
	await _aspetta_scena(&"menu")
	_comincia("menu")
	await _passano(3.0, 8)
	_comincia("briefing")
	_principale._chiede(&"gioca", {"missione": "op3-m1"})
	await _aspetta_scena(&"briefing")
	await _passano(4.0, 8)
	_comincia("volo")
	_principale._chiede(&"vola", {})
	await _aspetta_scena(&"volo")
	await _passano(_secondi_volo, 12)
	_comincia("effetti")
	_scatena()
	await _passano(4.0, 12)
	_chiudi_fase()
	_fase = ""
	print("MISURA fine; totale pipeline: ", conti())
	get_tree().quit()


## un passo per riga: quanto è durato; il fotogramma peggiore dice dove spezzare
func _segui(prep: Preparazione) -> void:
	var fatti: Array[int] = [0]
	prep.avanzata.connect(func(_f: float, _g: StringName) -> void:
		if fatti[0] < prep.passi.size():
			var chiave: String = prep.passi[fatti[0]]["chiave"]
			if prep.tempi.has(chiave) and (float(prep.tempi[chiave]) > 300.0 or OS.get_cmdline_user_args().has("--passi")):
				print("MISURA passo %s %.0f ms" % [chiave, prep.tempi[chiave]])
		fatti[0] += 1)


## tutto ciò che in combattimento compare all'improvviso: scoppi, colpi, traccianti, scie, fumo e fuoco
func _scatena() -> void:
	var volo: ScenaVolo = _principale.attuale as ScenaVolo
	var effetti: Effetti = volo.pezzi.get(&"effetti") as Effetti
	if effetti == null or Sessione.partita == null or Sessione.partita.giocatore == null:
		print("MISURA niente effetti da accendere")
		return
	var io: Aereo = Sessione.partita.giocatore
	var avanti: Vector3 = -volo.regia.camera.global_basis.z
	var qui: Vector3 = Mondo.in_simulazione(volo.regia.camera.global_position) + avanti * 120.0
	var i: int = 0
	for tipo: StringName in RicetteScoppi.TUTTE:
		effetti.lancia(tipo, qui + Vector3((i % 3 - 1) * 25.0, (i / 3) * 6.0 - 8.0, 0.0), Vector3.UP, 0.6)
		i += 1
	for tipo: StringName in RicetteScoppi.COLPETTI:
		effetti.lancia(tipo, qui, Vector3.UP, 1.0)
	for stile: Dictionary in Nastri.STILI:
		for k: int in 4:
			effetti.nastri.punto(900 + i, stile["nome"], qui + Vector3(k * 6.0, i * 0.7, 0.0))
		i += 1
	for t: Evento.Tipo in [Evento.Tipo.SPARO, Evento.Tipo.COLPO_AEREO, Evento.Tipo.FUMO, Evento.Tipo.INCENDIO]:
		var e: Evento = Evento.new()
		e.tipo = t
		e.chi = io.id
		e.da = io.id
		e.nome = &"m2_50" if t == Evento.Tipo.SPARO else (&"nero" if t == Evento.Tipo.FUMO else &"motore")
		e.forza = 1.0
		e.pos = io.pos
		e.vel = io.vel
		e.verso = avanti
		effetti.evento(e)
