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


## Che cosa è ogni modello: una nave non si vede mai col modello di una nave di un altro genere. I mezzi piccoli che il motore
## fa galleggiare come «idrovolante» (LVT, Higgins, idrovolanti) stanno insieme.
const GENERE := {
	"portaerei": ["akagi", "casablanca", "essex", "hiryu", "hiyo", "independence", "kaga", "lexington", "shoho", "shokaku", "soryu", "yorktown"],
	"corazzata": ["haruna", "ise", "nagato", "ncarolina", "sdakota", "yamato"],
	"incrociatore": ["agano", "aoba", "atlanta", "minneapolis", "mogami", "nagara", "northampton", "oyodo", "pensacola", "takao", "tone", "yubari"],
	"cacciatorpediniere": ["akizuki", "fletcher", "fubuki", "mutsuki", "porter", "sims"],
	"trasporto": ["trasporto", "petroliera"], "petroliera": ["petroliera"],
	"sommergibile": ["gato", "i15", "periscopio"],                                  # «trasporto»: una petroliera è anche un mercantile
	"idrovolante": ["lvt", "mezzo_da_sbarco", "os2u", "pbm", "pby_ammarato"],
}


## [dove, data, nave] di ogni nave scritta nelle missioni e nelle flotte di Midway, col modello che si vede
func _navi_con_data() -> Array:
	var r: Array = []
	for file: String in DirAccess.get_files_at(MISSIONI):
		if not file.ends_with(".json"):
			continue
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MISSIONI + file))
		for n: Dictionary in m.get("navi", []):
			var modello: String = n["tipo"]
			if not DirAccess.dir_exists_absolute(NAVI + modello):
				modello = String((m.get("ripiego_modelli", {}) as Dictionary).get(modello, ""))
			r.append(["%s, nave «%s»" % [file.get_basename(), n["id"]], String(m["ambiente"]["data"]), n, modello])
	var midway: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/midway.json"))
	var da_vedere: Array = [midway]
	while not da_vedere.is_empty():
		var x: Variant = da_vedere.pop_back()
		if x is Array:
			da_vedere.append_array(x)
		elif x is Dictionary:
			da_vedere.append_array((x as Dictionary).values())
			if (x as Dictionary).has("tipo") and (x as Dictionary).has("posto") and (x as Dictionary).has("classe"):
				r.append(["midway, nave «%s»" % x["id"], String(midway["ambiente"]["data"]), x, String(x["tipo"])])
	return r


## 23/12: nella missione del 18 aprile 1942 c'era un Fletcher (in servizio dal 30 giugno)
func prova_nessuna_classe_fuori_dal_suo_tempo() -> void:
	var navi: Array = _navi_con_data()
	verifica(navi.size() > 350, "lette solo %d navi" % navi.size())
	for v: Array in navi:
		var s: SchedaMezzo = SchedaMezzo.di(StringName(v[3]), &"nave")
		verifica(v[1] >= s.dal and v[1] <= s.al, "%s, il %s: il modello «%s» vale dal %s al %s" % [v[0], v[1], v[3], s.dal, s.al])


func prova_il_modello_e_dello_stesso_genere() -> void:
	for v: Array in _navi_con_data():
		var genere: String = v[2]["classe"]
		verifica((GENERE.get(genere, []) as Array).has(v[3]), "%s: è «%s» e si vede come «%s»" % [v[0], genere, v[3]])


## i voli liberi si combattono a maggio e giugno 1942: anche lì solo navi già in mare (il Fletcher arriva il 30 giugno)
func prova_nei_voli_liberi_le_navi_sono_del_1942() -> void:
	var modelli: Array[String] = []
	for f: Dictionary in ModoLibera.FLOTTE.values():
		modelli.append_array(f["portaerei"])
		modelli.append_array([f["incrociatore"], f["caccia"]])
	for f: Array in ModoSopravvivenza.FLOTTA.values():
		modelli.append_array(f)
	for modello: String in modelli:
		var s: SchedaMezzo = SchedaMezzo.di(StringName(modello), &"nave")
		verifica("1942-06-04" >= s.dal and "1942-05-07" <= s.al, "voli liberi: «%s» vale dal %s al %s" % [modello, s.dal, s.al])


## rifare una nave ricavata (parente.py) non deve riportare indietro le date di classe corrette a mano
func prova_le_date_di_classe_corrette_restano() -> void:
	for x: Array in [["agano", "1942-10-31"], ["atlanta", "1941-12-24"], ["oyodo", "1943-02-28"]]:
		var s: SchedaMezzo = SchedaMezzo.di(StringName(x[0]), &"nave")
		verifica(s.dal == x[1], "%s: la classe è in mare dal %s, la scheda dice %s" % [x[0], x[1], s.dal])
