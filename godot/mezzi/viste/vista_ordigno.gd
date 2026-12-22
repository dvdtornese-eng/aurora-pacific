class_name VistaOrdigno
extends VistaMezzo
## Una bomba che cade o un siluro che corre. Lo stesso modello sta appeso sotto l'aereo finché non si stacca (VistaAereo).
## Un ordigno senza modello non si disegna: lo scoppio e lo spruzzo li mettono gli effetti.
## Le bombe frenate portano la calotta di chi si lancia (Meshy), rimpicciolita: più larga del vero, se no a cento metri non si vede
## [scelta di gioco: quella vera era larga meno di un metro].

const CALOTTA: String = "res://personaggi/paracadute/calotta.tscn"   ## larga 7,3 m, funi lunghe 7, zero al centro della bocca
const IN_STIVA: Array[StringName] = [&"parafrag"]                    ## appese dentro la fusoliera di qualunque aereo: prima non si vedono
const PARTE: float = 0.32
const GONFIA: Vector2 = Vector2(0.2, 0.75)                           ## s: quando la calotta esce e quando è piena

var _calotta: Node3D = null


static func modello(tipo: StringName, p: ProfiloGrafico) -> Node3D:
	var s: SchedaMezzo = SchedaMezzo.di(tipo, &"ordigno")
	if s == null or not ResourceLoader.exists(s.scena):
		return null
	var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
	Vestito.metti(n, s, p)
	return n


## appeso all'attacco dell'aereo, col dorso contro la pancia. Niente se l'aereo lo porta nella stiva, come l'Avenger: a portelli chiusi
## non si vede
static func sotto(aereo: SchedaMezzo, tipo: StringName, p: ProfiloGrafico) -> Node3D:
	var n: Node3D = null if aereo.grezza.get("stiva", false) or IN_STIVA.has(tipo) else modello(tipo, p)
	if n != null:
		var s: SchedaMezzo = SchedaMezzo.di(tipo, &"ordigno")
		n.position = aereo.punto(&"carichi") + Vector3(0.0, s.centro.y - s.misure.y * 0.5, 0.0)
	return n


func categoria() -> StringName:
	return &"ordigno"


func _montato() -> void:
	if not (mezzo is Ordigno and (mezzo as Ordigno).frenata):
		return
	_calotta = (load(CALOTTA) as PackedScene).instantiate() as Node3D
	_calotta.position = Vector3(0.0, 0.0, 7.0 * PARTE + 0.4)      # dietro la coda, con le funi verso la bomba
	add_child(_calotta)
	_anima(0.0)


func _anima(_delta: float) -> void:
	if _calotta != null:
		var piena: float = smoothstep(GONFIA.x, GONFIA.y, (mezzo as Ordigno).eta)
		_calotta.visible = piena > 0.0
		var largo: float = PARTE * lerpf(0.15, 1.0, piena)
		_calotta.basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(largo, PARTE, largo))
