class_name SchedaMezzo
extends RefCounted
## La carta d'identità di un modello: mezzi/<categoria>/<id>/scheda.json. La scrive la catena dei modelli (Blender), la leggono
## scena, hangar, camere, effetti e i controlli. I numeri di volo e d'arma NON stanno qui: dati/aerei/<id>.json.

const CARTELLE: Dictionary[StringName, String] = {
	&"aereo": "res://mezzi/aerei/", &"nave": "res://mezzi/navi/", &"terra": "res://mezzi/terra/", &"edificio": "res://mezzi/edifici/",
	&"ordigno": "res://mezzi/ordigni/",
}

var id: StringName = &""
var categoria: StringName = &"aereo"
var nome: String = ""
var dal: String = ""                       ## in servizio nel Pacifico dal… (AAAA-MM-GG)
var al: String = ""
var misure: Vector3 = Vector3.ONE          ## larghezza (x), altezza (y), lunghezza (z) vere, in metri
var centro: Vector3 = Vector3.ZERO         ## il mezzo della scatola rispetto allo zero (che è il baricentro), da `scatola`
var scena: String = ""                     ## res://…/<id>.tscn: LOD, materiali, punti con nome
var punti: Dictionary[StringName, Array] = {}  ## occhi, bocche, eliche, luci, carichi: posizioni in metri nel mezzo
var elica_verso: int = 1                   ## 1 = oraria vista dalla cabina
var eliche_opposte: bool = false           ## bimotori con le eliche che girano in versi contrari (P-38): quella di sinistra è al contrario
var grezza: Dictionary = {}                ## tutto il file, per hangar, crediti e controlli

## modelli che fanno le veci di quelli che mancano (f4f → f6f): li dichiara la missione, «ripiego_modelli». Quando arriva il modello
## giusto vince da solo
static var ripieghi: Dictionary = {}
## i ripieghi che valgono in ogni missione: il siluro americano è più corto e più grosso, finché manca il suo si usa quello giapponese
const SEMPRE: Dictionary[StringName, StringName] = {&"siluro_mk13": &"siluro_91"}
static var _lette: Dictionary[StringName, SchedaMezzo] = {}


static func di(id_mezzo: StringName, cat: StringName = &"aereo") -> SchedaMezzo:
	if _lette.has(id_mezzo):
		return _lette[id_mezzo]
	var via: String = CARTELLE[cat] + id_mezzo + "/scheda.json"
	if not FileAccess.file_exists(via):
		var veci: StringName = StringName(ripieghi.get(String(id_mezzo), SEMPRE.get(id_mezzo, &"")))
		return di(veci, cat) if veci != &"" and veci != id_mezzo else null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(via))
	if not d is Dictionary:
		push_error("scheda illeggibile: " + via)
		return null
	var s: SchedaMezzo = da_dizionario(d as Dictionary)
	_lette[id_mezzo] = s
	return s


static func da_dizionario(d: Dictionary) -> SchedaMezzo:
	var s: SchedaMezzo = SchedaMezzo.new()
	s.grezza = d
	s.id = StringName(d["id"])
	s.categoria = StringName(d["categoria"])
	s.nome = d["nome"]
	s.dal = d.get("dal", "")
	s.al = d.get("al", "")
	s.misure = _vettore(d["misure"])
	if d.has("scatola"):
		s.centro = (_vettore(d["scatola"][0]) + _vettore(d["scatola"][1])) * 0.5
	s.scena = d["scena"]
	s.elica_verso = d.get("elica_verso", 1)
	s.eliche_opposte = d.get("eliche_opposte", false)
	var p: Dictionary = d.get("punti", {})
	for nome_punto: String in p:
		var lista: Array[Vector3] = []
		for v: Array in p[nome_punto]:
			lista.append(_vettore(v))
		s.punti[StringName(nome_punto)] = lista
	return s


static func _vettore(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func punto(nome_punto: StringName, quale: int = 0) -> Vector3:
	var lista: Array = punti.get(nome_punto, [])
	return lista[quale] if quale < lista.size() else Vector3.ZERO
