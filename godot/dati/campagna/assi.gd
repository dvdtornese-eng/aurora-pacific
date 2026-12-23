class_name AssiNemici
extends RefCounted
## Gli assi nemici con nome (assi.json): chi è, quale aereo è nella partita, come è dipinto e se l'ha abbattuto chi gioca.
## Solo dati e letture: il volo e l'IA non cambiano, l'asso è il capo già forte di un gruppo della missione.

const DATI: String = "res://dati/campagna/assi.json"

static var _tutti: Dictionary = {}


static func tutti() -> Dictionary:
	if _tutti.is_empty():
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATI))
		if letto is Dictionary:
			_tutti = (letto as Dictionary)["assi"]
		else:
			push_error("elenco degli assi illeggibile")
	return _tutti


## quello della missione: {gruppo, nome, numero, fascia}; vuoto se non ne ha
static func di(missione: StringName) -> Dictionary:
	return tutti().get(String(missione), {})


## l'emblema che porta, e che si guadagna abbattendolo
static func emblema(nome: String) -> String:
	return "asso_" + nome.to_lower()


## il nome dell'asso di un emblema («asso_kagami» → «KAGAMI»)
static func nome_di(emblema_suo: String) -> String:
	return emblema_suo.trim_prefix("asso_").to_upper()


## l'id del suo aereo in questa partita, -1 se la missione non ha un asso. La battaglia non si nomina: questo file lo leggono anche
## la carriera e l'officina, che si aprono prima che il gioco abbia caricato la simulazione (prova_attesa)
static func id_in(p: Partita) -> int:
	if p == null:
		return -1
	var a: Dictionary = di(p.missione)
	var gruppi: Variant = p.get(&"gruppi")
	if a.is_empty() or not gruppi is Dictionary or not (gruppi as Dictionary).has(StringName(a["gruppo"])):
		return -1
	var membri: Array = (gruppi as Dictionary)[StringName(a["gruppo"])].get(&"membri")
	return -1 if membri.is_empty() else (membri[0] as Mezzo).id


## le scritte sulla sua fusoliera; vuote per ogni altro mezzo
static func scritte(p: Partita, id: int) -> Dictionary:
	if id < 0 or id != id_in(p):
		return {}
	var a: Dictionary = di(p.missione)
	return {"numero": a["numero"], "fascia": a["fascia"], "emblema": emblema(a["nome"])}


## l'emblema guadagnato in questa partita (l'ha abbattuto chi gioca), vuoto se no
static func preso(p: Partita) -> String:
	var id: int = id_in(p)
	if id < 0 or not (p.get(&"conto").get(&"miei") as Dictionary).has(id):
		return ""
	return emblema(di(p.missione)["nome"])
