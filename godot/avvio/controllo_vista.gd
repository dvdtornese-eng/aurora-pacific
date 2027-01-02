class_name ControlloVista
extends Node
## Il giro di controllo della Battaglia aperta, da fare prima di ogni pubblicazione. Si accende solo nella pagina di prova (127.0.0.1 e ?controllo=1), mai sul sito: lo guida
## strumenti/collaudi/piattaforme/prova-browser.mjs con --tappe giro. La prova chiama window.auroraControllo('flotta'): l'aereo va lì,
## dopo un momento window.auroraVisto dice che cosa si è misurato e il gioco sta fermo per la foto.

## secondi di gioco fra il salto e la foto: il tempo di vedere chi spara e dove cadono i colpi
const ATTESA: Dictionary[String, float] = {"partenza": 1.0, "duello": 0.5, "aeroporto": 1.5, "flotta": 2.0, "mare": 4.0}
const QUADRI: int = 8                    ## e almeno questi quadri disegnati: camera, mare e interfaccia al loro posto
const RUOTE_DENTRO_SOPRA_M: float = 300.0   ## più in basso un carrello fuori può essere un atterraggio
const PORTAEREI: Array[StringName] = [&"akagi", &"kaga", &"soryu", &"hiryu"]

var _richiamo: JavaScriptObject = null
var _momento: String = ""
var _fino: float = 0.0
var _quadri: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_richiamo = JavaScriptBridge.create_callback(_vai)
	JavaScriptBridge.get_interface("window").auroraControllo = _richiamo


func _exit_tree() -> void:
	get_tree().paused = false


func _vai(argomenti: Array) -> void:
	var s: ScenaVolo = get_parent() as ScenaVolo
	var b: Battaglia = Sessione.partita as Battaglia
	var momento: String = String(argomenti[0])
	if s == null or b == null or not ATTESA.has(momento):
		return
	get_tree().paused = false
	match momento:
		"duello":
			var a: Aereo = _nemico_vicino(b)
			if a != null:
				salta(b, a.pos, a.avanti(), 150.0, 10.0, 10.0, a.vel.length())
		"aeroporto":
			var p: Vector3 = b.luogo(&"base_ovest")
			salta(b, Vector3(p.x, 0.0, p.z), Vector3.FORWARD, 1500.0, 260.0, 0.0)
		"flotta", "mare":
			for id: StringName in PORTAEREI:
				var n: Nave = b.per_nave.get(id)
				if n != null and n.vivo:
					salta(b, Vector3(n.pos.x, 0.0, n.pos.z), n.vel, 1100.0 if momento == "flotta" else 900.0, 260.0 if momento == "flotta" else 45.0, 35.0 if momento == "flotta" else 80.0)
					break
	if momento != "partenza":
		taglia(s, b)
	_momento = momento
	_fino = b.secondi() + ATTESA[momento]
	_quadri = 0


func _process(_delta: float) -> void:
	if _momento.is_empty():
		return
	var b: Battaglia = Sessione.partita as Battaglia
	_quadri += 1
	if _quadri < QUADRI or b.secondi() < _fino:
		return
	get_tree().paused = true
	var visto: Dictionary = misure(get_parent() as ScenaVolo, b)
	visto["momento"] = _momento
	_momento = ""
	JavaScriptBridge.get_interface("window").auroraVisto = JavaScriptBridge.get_interface("JSON").parse(JSON.stringify(visto))


## ciò che di un quadro si può misurare senza guardarlo: carrelli fuori in volo e le due navi più vicine
static func misure(s: ScenaVolo, b: Battaglia) -> Dictionary:
	var ruote: Array[String] = []
	for v: VistaMezzo in s.viste.values():
		var va: VistaAereo = v as VistaAereo
		var a: Aereo = va.mezzo as Aereo if va != null else null
		if a != null and a.vivo and not a.a_terra and a.secondi_carrello > 0.0 and a.pos.y > RUOTE_DENTRO_SOPRA_M and va._carrello > 0.05:
			ruote.append("%s a %d m" % [a.tipo, roundi(a.pos.y)])
	var vicine: float = navi_vicine(b)
	return {"ruote_fuori": ruote, "navi_m": roundi(vicine) if vicine < INF else -1}


## m fra le due navi a galla più vicine, INF se non ce ne sono due. Un sommergibile immerso passa sotto le altre: non conta
static func navi_vicine(b: Battaglia) -> float:
	var vicine: float = INF
	for i: int in b.navi.size():
		for j: int in range(i + 1, b.navi.size()):
			var x: Nave = b.navi[i]
			var y: Nave = b.navi[j]
			if x.vivo and y.vivo and not x.immersa() and not y.immersa():
				vicine = minf(vicine, Vector2(x.pos.x - y.pos.x, x.pos.z - y.pos.z).length())
	return vicine


static func _nemico_vicino(b: Battaglia) -> Aereo:
	var scelto: Aereo = null
	for a: Aereo in b.aerei:
		if a.vivo and not a.a_terra and a.squadra != b.giocatore.squadra:
			if scelto == null or a.pos.distance_squared_to(b.giocatore.pos) < scelto.pos.distance_squared_to(b.giocatore.pos):
				scelto = a
	return scelto


## l'aereo di chi gioca a `metri` dal punto, `su` metri sopra e di `gradi` di lato, col muso dritto lì (vale anche per prove/foto/vedi.gd)
static func salta(b: Battaglia, li: Vector3, verso: Vector3, metri: float, su: float, gradi: float, velocita: float = 110.0) -> void:
	verso = Vector3(verso.x, 0.0, verso.z).normalized() if Vector2(verso.x, verso.z).length() > 0.5 else Vector3.FORWARD
	var qui: Vector3 = li - verso.rotated(Vector3.UP, deg_to_rad(gradi)) * metri + Vector3.UP * su
	b.giocatore.metti(qui, (li - qui).normalized(), velocita)
	b.giocatore.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	if b.giocatore.modello is VoloArcade:              # il modello di volo ha la sua copia del posto (Battaglia._taglia)
		(b.giocatore.modello as VoloArcade).inizia(b.giocatore)


## dopo un salto la scena riparte da lì, come a uno stacco di ripresa
static func taglia(s: ScenaVolo, b: Battaglia) -> void:
	for n: Node in s.pezzi.values():
		s._chiama(n, &"stacco", b)
	Mondo.metti_origine(b.giocatore.pos)
	s._allinea()
	for v: VistaMezzo in s.viste.values():
		v.passo_fatto()
		v.passo_fatto()
	s.regia.inquadra(s.viste[b.giocatore.id])
