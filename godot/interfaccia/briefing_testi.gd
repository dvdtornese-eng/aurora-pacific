class_name TestiMissione
extends RefCounted
## I testi che briefing e debriefing mostrano mentre il pilota parla. Se la battuta è recitata si leggono le frasi con cui
## è stata recitata (personaggi/voci/battute.json, sette lingue); altrimenti quelle della campagna (inglese e italiano).

const BATTUTE: String = "res://personaggi/voci/battute.json"
const CAMPAGNA: String = "res://dati/campagna/testi/%s.json"

static var _lette: Dictionary = {}


static func _leggi(via: String) -> Dictionary:
	if not _lette.has(via):
		if not FileAccess.file_exists(via):
			return {}               # nel browser può arrivare dopo: non ci si ricorda che mancava
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(via))
		_lette[via] = d if d is Dictionary else {}
	return _lette[via]


## vero se c'è la voce, nella lingua di chi parla
static func recitata(battuta: StringName) -> bool:
	return Battuta.lingua_di(battuta) != ""


## chi la dice, com'è scritto nelle battute: vuoto se la battuta non c'è
static func chi(battuta: String) -> StringName:
	return StringName(((_leggi(BATTUTE).get("battute", {}) as Dictionary).get(battuta, {}) as Dictionary).get("chi", ""))


## vero se la campagna ha questo testo («op3-m1.stella.1»): Campagna.testo dà errore su una chiave che non c'è
static func ha(chiave: String) -> bool:
	return (_leggi(CAMPAGNA % chiave.get_slice(".", 0)).get("testi", {}) as Dictionary).has(chiave)


static func testo(chiave: String) -> String:
	return Campagna.testo(StringName(chiave), StringName(Traduzioni.lingua)) if ha(chiave) else ""


## le frasi di una battuta, nella lingua di chi gioca; `chiave` è il testo di campagna da usare se la battuta non c'è
static func frasi(battuta: StringName, chiave: String) -> PackedStringArray:
	var righe: PackedStringArray = []
	var voce: Dictionary = (_leggi(BATTUTE).get("battute", {}) as Dictionary).get(String(battuta), {})
	for r: Dictionary in voce.get("frasi", []):
		righe.append(str(r.get(Traduzioni.lingua, r.get("en", ""))))
	if righe.is_empty() and ha(chiave):
		return Campagna.frasi(StringName(chiave), StringName(Traduzioni.lingua))
	return righe
