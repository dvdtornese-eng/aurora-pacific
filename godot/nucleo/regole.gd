class_name Regole
extends RefCounted
## Le regole del gioco, uguali per ogni partita (dati/volo/regole.json). Una partita è solo dati: luogo, nemici, obiettivi. Qui e in tutto
## il nucleo nessuno chiede mai «che partita è»: si legge la regola (`Battaglia.regole`), e chi non ha una regola sua prende quella di tutti.

const FILE: String = "res://dati/volo/regole.json"


## le regole complete di una partita. `tutte`: il file, le prove ne passano uno loro
static func di(dati: Dictionary, tutte: Dictionary = DatiAerei.leggi_json(FILE)) -> Dictionary:
	var sue: Dictionary = dati.get("regole", {})
	var r: Dictionary = (tutte["motore"] as Dictionary).merged(tutte["partita"])
	var attesa: Dictionary = _attesa(dati, tutte.get("in_attesa", {}))
	if not attesa.is_empty():
		return r.merged(attesa, true).merged(sue, true)
	for k: String in tutte["partita"]:
		r[k] = sue.get(k, r[k])
	return r


## i numeri di prima, per chi non è ancora passato al motore comune: vince il nome più preciso
static func _attesa(dati: Dictionary, gruppi: Dictionary) -> Dictionary:
	if dati.get("motore_comune", false):
		return {}
	var nome: String = str(dati.get("id", ""))
	for k: String in gruppi:
		if k != "*" and nome.begins_with(k):
			return gruppi[k]
	return gruppi.get("*", {})
