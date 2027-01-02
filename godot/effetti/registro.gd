class_name RegistroEffetti
extends RefCounted
## Da dove viene ogni cosa che scoppia o schizza. Un effetto nasce da un evento della simulazione, o è il seguito di uno (una nave che
## affonda, un incendio, un aereo raso). Di ognuno si tiene: che cosa è, dove, quando, quale evento, chi l'ha causato e con che cosa, su
## chi, da che parte, e se è ancora acceso. Ciò che nasce senza causa si conta in `senza_causa`: le prove vogliono che resti zero.
## Con `-- --registro-effetti` (nel browser `?registro=1` nell'indirizzo) ogni nascita si scrive anche nel diario.

const POSTI: int = 512                  ## si ricordano le ultime: il diario le ha tutte
const MOVIMENTO: Array[StringName] = [&"polvere", &"polverone", &"nebbia_mare"]     ## le alza chi passa: non sono scoppi

var causa: Evento = null                ## l'evento che si sta disegnando adesso
var seguito: StringName = &""           ## altrimenti di che cosa è il seguito: affondamento, incendio, raso, scia, rottami, aereo
var a_voce: bool = false
var nati: int = 0
var senza_causa: int = 0
var scartati: int = 0                   ## eventi con un punto che non esiste: non disegnano niente
var orfani: Array[StringName] = []      ## le prime ricette nate senza causa
var _tipi: Array = Evento.Tipo.keys()
var _voci: Array[Dictionary] = []
var _prossimo: int = 0


func nato(ricetta: StringName, pos: Vector3, id: int) -> void:
	var v: Dictionary = {"ricetta": ricetta, "pos": pos, "tempo": Mondo.tempo, "id": id, "evento": seguito}
	if causa != null:
		v["evento"] = StringName(_tipi[causa.tipo])
		v["passo"] = causa.passo
		v["nome"] = causa.nome
		v["da"] = causa.da
		v["chi"] = causa.chi
		v["arma"] = causa.arma
		v["verso"] = causa.verso
	elif seguito == &"" and ricetta in MOVIMENTO:
		v["evento"] = &"movimento"
	elif seguito == &"":
		senza_causa += 1
		if orfani.size() < 20 and not ricetta in orfani:
			orfani.append(ricetta)
			if a_voce:
				push_warning("Effetto senza causa: %s in %s" % [ricetta, pos])
	nati += 1
	if _voci.size() < POSTI:
		_voci.append(v)
	else:
		_voci[_prossimo] = v
		_prossimo = (_prossimo + 1) % POSTI
	if a_voce:
		print("EFFETTO ", v)


## le ultime nascite, dalla più vecchia
func voci() -> Array[Dictionary]:
	return _voci.slice(_prossimo) + _voci.slice(0, _prossimo)


## a che punto è un effetto: acceso finché i disegni interi lo tengono in vita; i colpetti durano un attimo e non hanno un posto loro
static func stato(v: Dictionary, scoppi: Scoppi) -> StringName:
	if int(v["id"]) < 0:
		return &"breve"
	return &"acceso" if scoppi.acceso(v["id"]) else &"finito"


func svuota() -> void:
	_voci.clear()
	_prossimo = 0
	nati = 0
	senza_causa = 0
	scartati = 0
	orfani.clear()
	causa = null
	seguito = &""
