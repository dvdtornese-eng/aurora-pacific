class_name SceltaVolo
extends RefCounted
## Il volo scelto nel menu: lo riempie il menu prima di chiamare `vai(&"volo")`, lo legge chi prepara la partita.
## Resta in memoria fra un menu e l'altro, così tornando dal volo si ritrova la stessa scelta.

const MODALITA: Array[StringName] = [&"campagna", &"dogfight", &"libera"]
const CARICHI: Array[StringName] = [&"pulito", &"razzi", &"bombe", &"entrambi"]
## la frase inglese di ogni carico (è anche la chiave di traduzione)
const NOMI_CARICHI: Dictionary[StringName, String] = {&"pulito": "CLEAN", &"razzi": "ROCKETS", &"bombe": "BOMBS", &"entrambi": "BOTH"}
const NOMI_MODALITA: Dictionary[StringName, String] = {&"campagna": "CAMPAIGN", &"dogfight": "DOGFIGHT", &"libera": "OPEN BATTLE"}
## la prima fetta del gioco: si vede solo questa finché non c'è dati/campagna/campagna.json
const PRIMA_MISSIONE: Dictionary = {"id": &"op3-m1", "nome": "SKY SWEEP", "luogo": "MIDWAY ATOLL · JUNE 1942", "attacco": false}

static var modalita: StringName = &"campagna"
static var missione: StringName = &"op3-m1"   ## chiave in dati/campagna/; vuota = volo libero (dogfight e battaglia libera)
static var aereo: StringName = &""             ## chiave in mezzi/aerei/; vuota = lo decide chi prepara la partita
static var livrea: StringName = &""            ## id di una livrea della scheda; vuota = quella di fabbrica
static var carico: StringName = &"pulito"
static var missione_campagna: StringName = &"op3-m1"   ## l'ultima scelta in campagna, anche mentre si fa altro
static var file_campagna: String = "res://dati/campagna/campagna.json"


static func missioni() -> Array[Dictionary]:
	var elenco: Array[Dictionary] = []
	if FileAccess.file_exists(file_campagna):
		var lettore: JSON = JSON.new()
		var d: Variant = null
		if lettore.parse(FileAccess.get_file_as_string(file_campagna)) == OK:
			d = lettore.data
		else:
			push_warning("campagna illeggibile: " + file_campagna)
		var lista: Variant = (d as Dictionary).get("missioni", []) if d is Dictionary else d
		if lista is Array:
			for m: Variant in lista as Array:
				if not (m is Dictionary and (m as Dictionary).has("id")):
					continue
				var v: Dictionary = m
				var zona: Variant = v.get("zona", {})
				elenco.append({
					"id": StringName(str(v["id"])),
					"nome": str(v.get("nome", v.get("titolo", v["id"]))),
					"luogo": str(v.get("luogo", (zona as Dictionary).get("luogo", "") if zona is Dictionary else "")),
					"attacco": bool(v.get("attacco", str(v.get("tipo", "")) == "attacco")),
				})
	if elenco.is_empty():
		elenco.append(PRIMA_MISSIONE.duplicate())
	return elenco


static func dati_missione(id: StringName) -> Dictionary:
	var tutte: Array[Dictionary] = missioni()
	for m: Dictionary in tutte:
		if m["id"] == id:
			return m
	return tutte[0]


static func scegli(nuova_modalita: StringName, id_missione: StringName = &"") -> void:
	assert(MODALITA.has(nuova_modalita), "modalità sconosciuta: " + nuova_modalita)
	modalita = nuova_modalita
	if id_missione != &"":
		missione_campagna = id_missione
	missione = dati_missione(missione_campagna)["id"] if modalita == &"campagna" else &""
	if modalita == &"campagna":
		missione_campagna = missione
	if not carico_previsto():
		carico = &"pulito"


## razzi e bombe: solo nelle missioni d'attacco della campagna e nella battaglia libera, mai nel dogfight
static func carico_previsto() -> bool:
	return modalita == &"libera" or (modalita == &"campagna" and bool(dati_missione(missione_campagna)["attacco"]))


static func prossimo_carico() -> void:
	if carico_previsto():
		carico = CARICHI[(CARICHI.find(carico) + 1) % CARICHI.size()]
