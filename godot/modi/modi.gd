class_name Modi
extends RefCounted
## I voli che non sono missioni della campagna: dogfight, battaglia libera, sopravvivenza, scuola di volo, battaglia aperta, formazione di bombardieri. Ogni volta se ne scrive uno nuovo con lo
## stesso vocabolario delle missioni (docs/godot/g1/campagna/FORMATO-MISSIONI.md) e lo gioca lo stesso motore: qui non c'è nessuna
## regola di gioco, solo dati. Stesso seme e stesse scelte = stesso volo, su ogni dispositivo.
##   var m: Dictionary = Modi.missione(&"dogfight", {"aereo": "f4u", "livrea": "", "carico": "pulito", "seme": 7})

const TUTTI: Array[StringName] = [&"dogfight", &"libera", &"sopravvivenza", &"scuola", &"atollo", &"bombardieri"]
const TESTI: String = "res://dati/modi/testi.json"
## con che cosa si vola se l'aereo scelto non ha i dati per combattere
const RISERVA: String = "f6f"

static var _testi: Dictionary = {}


static func ha(id: StringName) -> bool:
	return TUTTI.has(id)


## un volo nuovo, pronto per la partita. Resta anche in Campagna: strumenti, radio e pacchetti lo leggono come una missione qualunque
static func missione(id: StringName, scelte: Dictionary = {}) -> Dictionary:
	var s: Dictionary = scelte.duplicate(true)
	if id == &"sopravvivenza" and s.has("giorno"):
		ModoSopravvivenza.scelte_del_giorno(s)
	if int(s.get("seme", 0)) == 0:
		s["seme"] = (randi() & 0x7fffffff) + 1
		if id == &"atollo" and not s.has("mano"):      # una battaglia nuova: altri tipi di aerei rispetto a quella di prima
			s["mano"] = int(Impostazioni.leggi("gioco/mano_battaglia"))
			Impostazioni.scrivi("gioco/mano_battaglia", (int(s["mano"]) + 1) % 10000)
	if id == &"atollo" and not s.has("computer"):      # quanti aerei in volo: resta scritto nelle scelte, così un replay si rivede uguale dappertutto
		s["computer"] = not Schermo.e_telefono()
	if not FileAccess.file_exists("res://dati/aerei/%s.json" % s.get("aereo", "")):
		s["aereo"] = RISERVA
		s["livrea"] = ""
	var caso: Caso = Caso.new(int(s["seme"]))
	var d: Dictionary = {}
	match id:
		&"dogfight": d = ModoDogfight.scrivi(s, caso)
		&"libera": d = ModoLibera.scrivi(s, caso)
		&"sopravvivenza": d = ModoSopravvivenza.scrivi(s, caso)
		&"scuola": d = ModoScuola.scrivi(s, caso)
		&"atollo": d = ModoAtollo.scrivi(s, caso)
		&"bombardieri": d = ModoBombardieri.scrivi(s, caso)
	d["id"] = String(id)
	d["formato"] = 14 if id == &"scuola" else 11
	d["scelte"] = s
	if ScritturaModi.senza_cielo():
		d["senza_cielo"] = true
	Campagna.metti(id, d, _testi_di(id, d))
	return d.duplicate(true)


## lo stesso volo, scritto di nuovo ora che le nuvole sono arrivate: stessi aerei, partenza nel sereno. Una missione qualunque resta com'è
static func col_cielo(m: Dictionary) -> Dictionary:
	return missione(StringName(m["id"]), m["scelte"]) if m.get("senza_cielo", false) else m


## i testi del modo con il nome del modo davanti, più il luogo di questo volo
static func _testi_di(id: StringName, d: Dictionary) -> Dictionary:
	if _testi.is_empty():
		_testi = JSON.parse_string(FileAccess.get_file_as_string(TESTI))
	var t: Dictionary = {}
	for gruppo: String in ["comune", String(id)]:
		for k: String in _testi[gruppo]:
			t["%s.%s" % [id, k]] = _testi[gruppo][k]
	t["%s.luogo" % id] = _testi["luoghi"][d["teatro"]]
	if id == &"atollo":
		t.merge(ModoAtollo.testi_obiettivi(d, _testi["atollo"]), true)
	if d["scelte"].has("giorno"):
		t["%s.titolo" % id] = _testi["giorno"]
	return {"missione": String(id), "voci": _testi["voci"], "testi": t}
