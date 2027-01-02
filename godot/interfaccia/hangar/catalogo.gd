class_name CatalogoHangar
extends RefCounted
## Gli aerei che l'hangar può mostrare: quelli di mezzi/aerei/<id>/ con scheda.json e scena. I numeri di volo, se ci sono,
## vengono da dati/aerei/<id>.json.

const PRIMI: Array[StringName] = [&"f4f", &"f4u", &"f6f"]   ## in quest'ordine, gli altri dopo; ma chi non ha le ruote sta in fondo

## le prove e le foto le cambiano per usare aerei finti o di prova
static var cartella_aerei: String = "res://mezzi/aerei/"
static var cartella_dati: String = "res://dati/aerei/"


## gli aerei che si possono mostrare subito
static func aerei() -> Array[StringName]:
	return _trova(false)


## anche quelli ancora da scaricare: nel browser ogni aereo ha il suo pacchetto, e l'hangar li fa arrivare quando li si sceglie
static func tutti() -> Array[StringName]:
	return _trova(true)


## il modello e le sue immagini piene: nell'hangar l'aereo si guarda da vicino, anche sul telefono
static func pacchetto(s: SchedaMezzo) -> Array[StringName]:
	var t: Array[StringName] = Taglio.con_immagini(Taglio.di(s.scena))
	if s.grezza.has("interni"):
		t.append(Taglio.di(Vestito.base_immagini(s, "interni") + "_colore.webp"))
	return t


static func _trova(da_scaricare: bool) -> Array[StringName]:
	var trovati: Array[StringName] = []
	if not DirAccess.dir_exists_absolute(cartella_aerei):
		return trovati
	for nome: String in DirAccess.get_directories_at(cartella_aerei):
		var id: StringName = StringName(nome)
		var s: SchedaMezzo = scheda(id)
		if s != null and (ResourceLoader.exists(s.scena) if Pacchetti.mancano(pacchetto(s)).is_empty() else da_scaricare) and dati(id).get("giocabile", true) != false:
			trovati.append(id)
	var a_terra: Dictionary[StringName, bool] = {}
	for id: StringName in trovati:
		a_terra[id] = ha_ruote(scheda(id))
	trovati.sort_custom(func(a: StringName, b: StringName) -> bool:
		if a_terra[a] != a_terra[b]:
			return a_terra[a]
		var pa: int = PRIMI.find(a) if PRIMI.has(a) else PRIMI.size()
		var pb: int = PRIMI.find(b) if PRIMI.has(b) else PRIMI.size()
		return pa < pb if pa != pb else String(a) < String(b))
	return trovati


static func scheda(id: StringName) -> SchedaMezzo:
	var d: Dictionary = _leggi(cartella_aerei.path_join(id).path_join("scheda.json"))
	for campo: String in ["id", "categoria", "nome", "misure", "scena"]:
		if not d.has(campo):
			return null
	return SchedaMezzo.da_dizionario(d) if d["categoria"] == "aereo" else null


## sa stare fermo a terra. Le schede scrivono la voce «carrello» solo quando al modello manca («non modellato», «chiuso», «galleggianti»…):
## nell'hangar quell'aereo sta sulla pancia, e non può essere la prima cosa che si vede aprendo il gioco
static func ha_ruote(s: SchedaMezzo) -> bool:
	return String(s.grezza.get("carrello", "")) == ""


static func dati(id: StringName) -> Dictionary:
	return _leggi(cartella_dati.path_join(id + ".json"))


static func _leggi(via: String) -> Dictionary:
	if not FileAccess.file_exists(via):
		return {}
	var lettore: JSON = JSON.new()
	if lettore.parse(FileAccess.get_file_as_string(via)) != OK or not lettore.data is Dictionary:
		push_warning("file illeggibile: " + via)
		return {}
	return lettore.data
