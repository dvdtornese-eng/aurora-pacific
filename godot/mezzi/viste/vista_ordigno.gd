class_name VistaOrdigno
extends VistaMezzo
## Una bomba che cade o un siluro che corre. Lo stesso modello sta appeso sotto l'aereo finché non si stacca (VistaAereo).
## Un ordigno senza modello non si disegna: lo scoppio e lo spruzzo li mettono gli effetti.
## Le bombe frenate hanno calotta e funi nel loro modello: appena lasciate stanno chiuse, poi si gonfiano.

const IN_STIVA: Array[StringName] = [&"bomba_par_23"]                    ## appese dentro la fusoliera di qualunque aereo: prima non si vedono
const CHIUSA: float = 0.12                                         ## quanto è larga la calotta quando esce, rispetto a quando è piena
const GONFIA: Vector2 = Vector2(0.2, 0.75)                           ## s: quando la calotta esce e quando è piena

var _calotta: Array[Node3D] = []          ## calotta e funi da vicino
var _da_lontano: Node3D = null            ## da lontano è un pezzo solo con la bomba: si stringe tutto


const SI_RIMETTE_IN: float = 2.5           ## s: chi si stacca da un'ala nasce dov'era appeso, e piano raggiunge la sua strada. In meno si vedeva scivolare di lato

var _scarto: Vector3 = Vector3.ZERO        ## da dove passa davvero a dov'era appeso, in assi suoi
var _manca: float = 0.0                    ## 1 = appena staccato, 0 = sulla sua strada


## La simulazione stacca tutto da sotto la pancia: qui si parte dall'attacco vero, se no la bomba dell'ala sparirebbe di là per comparire in mezzo
func si_stacca_da(scarto: Vector3) -> void:
	_scarto = scarto
	_manca = 1.0
	if get_child_count() > 0:
		(get_child(0) as Node3D).position = scarto


func disegna(f: float, delta: float) -> void:
	super(f, delta)
	if _manca > 0.0 and get_child_count() > 0:
		_manca = maxf(_manca - delta / SI_RIMETTE_IN, 0.0)
		(get_child(0) as Node3D).position = _scarto * smoothstep(0.0, 1.0, _manca)


static func modello(tipo: StringName, p: ProfiloGrafico) -> Node3D:
	var s: SchedaMezzo = SchedaMezzo.di(tipo, &"ordigno")
	if s == null or not ResourceLoader.exists(s.scena):
		return null
	var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
	Vestito.metti(n, s, p)
	return n


## Tutto quello che l'aereo ha ancora attaccato, ogni pezzo al suo posto: il primo sotto la pancia, gli altri sotto le ali. Chi ha il vano
## (scheda «vano», strumenti/modelli/vano.py) porta lì le bombe, e si vedono a portelli aperti; l'Avenger anche il siluro. Si chiama come il
## pezzo, col numero dal secondo in poi
static func sotto(aereo: SchedaMezzo, portati: Array[StringName], rimasti: int, p: ProfiloGrafico) -> Array[Node3D]:
	var r: Array[Node3D] = []
	# i razzi hanno i loro attacchi, più fuori: due alla volta, dalla punta dell'ala verso la fusoliera
	var dove: StringName = &"razzi" if not portati.is_empty() and Ordigno.RAZZI.has(portati[0]) else &"carichi"
	if nel_vano(aereo, portati):
		return _nel_vano(aereo.punti[&"vano"], portati, rimasti, p)
	if aereo.grezza.get("stiva", false) or not aereo.punti.has(dove):
		return r
	var attacchi: Array = aereo.punti[dove]
	for d: Vector2i in posti(attacchi, portati.size(), rimasti):
		var tipo: StringName = portati[d.x]
		var n: Node3D = null if IN_STIVA.has(tipo) else modello(tipo, p)
		if n == null:
			continue
		n.name = tipo if r.is_empty() else StringName("%s_%d" % [tipo, r.size() + 1])
		n.position = (attacchi[d.y] as Vector3) + _dorso(tipo)
		if not r.is_empty() and n.has_node(^"Lontano"):       # sotto le ali si guarda da vicino: da lontano non costa niente
			n.get_node(^"Lontano").free()
		r.append(n)
	return r


## questo carico sta dentro la fusoliera: le bombe di chi ha il vano (i razzi mai, il siluro solo se ci entra)
static func nel_vano(aereo: SchedaMezzo, portati: Array[StringName]) -> bool:
	if not aereo.punti.has(&"vano") or portati.is_empty() or Ordigno.RAZZI.has(portati[0]):
		return false
	return not Ordigno.SILURI.has(portati[0]) or aereo.grezza.get("vano", {}).get("siluri", false)


## Nel vano: divisi fra i vani (il B-29 ne ha due), in ognuno su due file affiancate, dal primo che cade in poi
static func _nel_vano(vani: Array, portati: Array[StringName], rimasti: int, p: ProfiloGrafico) -> Array[Node3D]:
	var r: Array[Node3D] = []
	var quanti: int = portati.size()
	@warning_ignore("integer_division")
	var per_vano: int = (quanti + vani.size() - 1) / vani.size()
	for i: int in range(quanti - rimasti, quanti):
		var tipo: StringName = portati[i]
		var n: Node3D = null if IN_STIVA.has(tipo) else modello(tipo, p)
		if n == null:
			continue
		n.name = tipo if r.is_empty() else StringName("%s_%d" % [tipo, r.size() + 1])
		@warning_ignore("integer_division")
		var j: int = i / vani.size()
		var lato: float = 0.0 if per_vano < 2 else (-0.21 if j % 2 == 0 else 0.21)
		@warning_ignore("integer_division")
		var file: int = (per_vano + 1) / 2
		@warning_ignore("integer_division")
		var fila: int = j / 2
		var lungo: float = SchedaMezzo.di(tipo, &"ordigno").misure.z + 0.1
		n.position = (vani[i % vani.size()] as Vector3) + Vector3(lato, 0.0, (fila - (file - 1) * 0.5) * lungo) + _dorso(tipo)
		if n.has_node(^"Lontano"):       # dentro la fusoliera si guarda solo da vicino
			n.get_node(^"Lontano").free()
		r.append(n)
	return r


## quale pezzo (x) sta a quale attacco (y). Coi posti contati ognuno ha il suo; se i pezzi sono di più, chi aspetta prende il posto lasciato
static func posti(attacchi: Array, quanti: int, rimasti: int) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	var primo: int = quanti - rimasti
	# due pezzi e tre attacchi: vanno sotto le ali, se no uno sta in mezzo e l'altro da una parte
	var salta: int = 1 if quanti == 2 and attacchi.size() == 3 else 0
	for i: int in range(primo, quanti):
		var a: int = i + salta if quanti <= attacchi.size() else i - primo
		if a < attacchi.size():
			r.append(Vector2i(i, a))
	return r


## il centro del pezzo, col dorso contro l'attacco
static func _dorso(tipo: StringName) -> Vector3:
	var s: SchedaMezzo = SchedaMezzo.di(tipo, &"ordigno")
	return Vector3(0.0, s.centro.y - s.misure.y * 0.5, 0.0)


func categoria() -> StringName:
	return &"ordigno"


func _montato() -> void:
	if not (mezzo is Ordigno and (mezzo as Ordigno).frenata):
		return
	for nome: String in ["Cupola", "Funi"]:
		var n: Node3D = find_child(nome, true, false) as Node3D
		if n != null:
			_calotta.append(n)
	_da_lontano = find_child("Lontano", true, false) as Node3D
	_anima(0.0)


func _anima(_delta: float) -> void:
	if _calotta.is_empty():
		return
	var piena: float = smoothstep(GONFIA.x, GONFIA.y, (mezzo as Ordigno).eta)
	var largo: float = lerpf(CHIUSA, 1.0, piena)
	for n: Node3D in _calotta:
		n.visible = piena > 0.0
		n.scale = Vector3(largo, largo, 1.0)
	if _da_lontano != null:
		_da_lontano.scale = Vector3(largo, largo, 1.0)
