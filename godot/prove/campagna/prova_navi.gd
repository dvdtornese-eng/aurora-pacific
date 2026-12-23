extends Prova
## Ogni nave si vede con un modello della sua classe (richiesta di Davide del 22/12: prima una Belleau Wood si vedeva come una
## Yorktown e il Reno come un incrociatore New Orleans). Classi, somiglianze accettate e modelli ancora mancanti: navi_classi.json.

const MISSIONI := "res://dati/campagna/missioni/"
const NAVI := "res://mezzi/navi/"

var _classe: Dictionary = {}    ## nome di nave o di modello → classe
var _quasi: Dictionary = {}
var _mancano: Dictionary = {}


func _leggi() -> void:
	if not _classe.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/campagna/navi_classi.json"))
	for classe: String in d["classi"]:
		for nome: String in d["classi"][classe]:
			_classe[nome] = classe
	_quasi = d["quasi"]
	_mancano = d["mancano"]


func prova_ogni_nave_ha_il_modello_della_sua_classe() -> void:
	_leggi()
	var usate: Dictionary = {}
	var viste: int = 0
	for file: String in DirAccess.get_files_at(MISSIONI):
		if not file.ends_with(".json"):
			continue
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MISSIONI + file))
		var ripieghi: Dictionary = m.get("ripiego_modelli", {})
		for n: Dictionary in m.get("navi", []):
			var tipo: String = n["tipo"]
			var modello: String = tipo if DirAccess.dir_exists_absolute(NAVI + tipo) else String(ripieghi.get(tipo, ""))
			# il nome della nave è l'id, quando è il nome di una nave vera: un «noshiro» scritto come «nagara» non deve passare.
			# I mercantili si chiamano come certe navi da guerra (Nagara Maru) e chi ha un'insegna dichiara già la gemella
			var nome: String = tipo
			if _classe.has(n["id"]) and not n.has("insegna") and not _classe.get(tipo, "") in ["trasporto", "petroliera"]:
				nome = n["id"]
			var dove: String = "%s, nave «%s»" % [file.get_basename(), n["id"]]
			var note: bool = _classe.has(nome) and _classe.has(modello)
			verifica(note, "%s: «%s» o «%s» manca in navi_classi.json" % [dove, nome, modello])
			if not note:
				continue
			viste += 1
			var classe: String = _classe[nome]
			if classe == _classe[modello] or (_quasi.has(classe) and _quasi[classe][0] == modello):
				continue
			usate[classe] = true
			verifica(_mancano.has(classe) and (_mancano[classe] as Array).has(modello),
				"%s: è della classe %s e si vede come «%s», della classe %s" % [dove, classe, modello, _classe[modello]])
	verifica(viste > 300, "lette solo %d navi: la prova non sta guardando le missioni" % viste)
	for classe: String in _mancano:
		verifica(usate.has(classe), "navi_classi.json: nessuna missione aspetta più la classe %s, togliere la riga da «mancano»" % classe)


func prova_chi_ha_il_modello_non_resta_fra_i_mancanti() -> void:
	_leggi()
	for modello: String in DirAccess.get_directories_at(NAVI):
		verifica(_classe.has(modello), "il modello «%s» non ha una classe in navi_classi.json" % modello)
		if _classe.has(modello):
			verifica(not _mancano.has(_classe[modello]), "la classe %s ha il suo modello («%s»): togliere la riga da «mancano»" % [_classe[modello], modello])
