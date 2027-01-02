class_name Scorta
extends Node
## Mentre si legge il briefing il volo si carica in disparte: chi preme «Vola» lo trova quasi tutto pronto. Due file alla volta, perché
## il volto che parla non vada a scatti. Ciò che ha preso resta in memoria finché la scorta vive: Principale la butta tornando al menu.

const INSIEME: int = 2
## chi spiega la missione e la commenta alla fine: uno della parte di chi gioca
const VOLTI: Dictionary[String, StringName] = {"usa": &"pilota-usa", "giappone": &"pilota-giap"}
const VOLTO: String = "res://personaggi/%s/%s.tscn"

var pronte: Dictionary[String, Resource] = {}

var _da_chiedere: PackedStringArray = []
var _in_viaggio: PackedStringArray = []
var _butta: bool = false


func _init(missione: Dictionary = {}, profilo: ProfiloGrafico = null) -> void:
	if profilo != null:
		_da_chiedere = elenco(missione, profilo)


## tutto ciò che il volo caricherebbe da solo: i pezzi del mondo, i mezzi della missione e le loro immagini
static func elenco(missione: Dictionary, profilo: ProfiloGrafico) -> PackedStringArray:
	var t: PackedStringArray = [Principale.SCENE[&"volo"]]
	for nome: StringName in ScenaVolo.PEZZI_MONDO + ScenaVolo.PEZZI_ALTRI:
		t.append("res://%s/%s.tscn" % [nome, nome])
	t.append(Paracadutista.CALOTTA)                             # si apre a metà battaglia: non deve arrivare dal disco lì
	t.append_array(modelli(missione, profilo))
	return t


## chi parla in questa missione. Nel browser arriva solo il suo volto: l'altro non c'è
static func volto(missione: Dictionary) -> StringName:
	return VOLTI.get(str((missione.get("giocatore", {}) as Dictionary).get("parte", "usa")), &"pilota-usa")


## i modelli degli aerei, delle navi, dei bersagli e dei cannoni a terra della missione (o di chi ne fa le veci); con il profilo, anche le loro immagini
static func modelli(missione: Dictionary, profilo: ProfiloGrafico = null) -> PackedStringArray:
	var t: PackedStringArray = []
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = missione.get("ripiego_modelli", {})
	for g: Dictionary in [missione.get("giocatore", {})] + (missione.get("gruppi", []) as Array):
		_mezzo(t, SchedaMezzo.di(StringName(g.get("tipo", ""))), g.get("livrea", ""), profilo)
	for n: Dictionary in missione.get("navi", []):
		_mezzo(t, SchedaMezzo.di(StringName(n["tipo"]), &"nave"), n.get("livrea", ""), profilo)
	var a_terra: Array[StringName] = []
	for x: Dictionary in missione.get("bersagli", []):
		a_terra.append(StringName(x["tipo"]))
	for x: Dictionary in missione.get("contraerea", []):       # quella a bordo è già nel modello della nave
		if not x.has("nave"):
			a_terra.append(StringName(x["arma"]))
	for v: Dictionary in missione.get("agenti", []):           # carri e jeep sono le copie leggere di effetti/agenti/modelli, già nel pacchetto del volo
		if TipiAgenti.in_aria(v):
			_mezzo(t, SchedaMezzo.di(TipiAgenti.di(v)), "", profilo)
		elif v["cosa"] == "contraerea":
			a_terra.append(TipiAgenti.di(v))
	for tipo: StringName in a_terra:
		if VistaParcheggio.ha(tipo):              # aerei fermi: solo la sagoma lontana dell'aereo, mai il modello intero
			for via: String in VistaParcheggio.vie(tipo):
				if not via in t:
					t.append(via)
			continue
		var cat: StringName = VistaTerra.cartella(tipo)
		if cat != &"":
			_mezzo(t, SchedaMezzo.di(tipo, cat), "", profilo)
	SchedaMezzo.ripieghi = prima
	return t


## i file di un mezzo che decidono quali pacchetti gli servono (modello e, se è ricavato da un altro, le immagini di quello)
static func vie_di(s: SchedaMezzo) -> PackedStringArray:
	var t: PackedStringArray = []
	_mezzo(t, s, "", null)
	return t


## il mezzo su cui sta chi gioca (con gli eventuali ripieghi della missione): le sue immagini arrivano piene anche sul telefono
static func aereo_di_chi_gioca(missione: Dictionary) -> StringName:
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = missione.get("ripiego_modelli", {})
	var s: SchedaMezzo = SchedaMezzo.di(StringName((missione.get("giocatore", {}) as Dictionary).get("tipo", "")))
	SchedaMezzo.ripieghi = prima
	return s.id if s != null else &""


## i colori delle livree storiche che la missione fa indossare. Non si guarda se ci sono: nel browser forse devono ancora arrivare
static func livree(missione: Dictionary) -> PackedStringArray:
	var t: PackedStringArray = []
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = missione.get("ripiego_modelli", {})
	for g: Dictionary in [missione.get("giocatore", {})] + (missione.get("gruppi", []) as Array):
		var s: SchedaMezzo = SchedaMezzo.di(StringName(g.get("tipo", "")))
		if s != null and String(g.get("livrea", "")) != "":
			t.append("%s/%s_%s_colore.webp" % [s.scena.get_base_dir(), s.id, g["livrea"]])
	SchedaMezzo.ripieghi = prima
	return t


static func _mezzo(t: PackedStringArray, s: SchedaMezzo, livrea: String, profilo: ProfiloGrafico) -> void:
	if s == null:
		return
	var immagini: Array = Array(Vestito.immagini(s, profilo, livrea)) if profilo != null else []
	# nel browser chi chiede i pacchetti di una missione non passa un profilo: a una nave ricavata serve anche quello della sua base
	if profilo == null and s.grezza.has("veste"):
		immagini = [Vestito.base_immagini(s, "vernice") + "_colore.webp"]
	if profilo == null and s.grezza.has("interni"):
		immagini.append(Vestito.base_immagini(s, "interni") + "_colore.webp")
	for via: String in [s.scena] + immagini:
		if not via in t:
			t.append(via)


## si vola: ciò che manca lo carica il volo, da qui non parte più niente
func smetti() -> void:
	_da_chiedere.clear()


## non serve più: ciò che è già partito va ritirato, altrimenti resta in memoria
func butta() -> void:
	_da_chiedere.clear()
	pronte.clear()
	_butta = true
	set_process(true)


func _process(_delta: float) -> void:
	for i: int in range(_in_viaggio.size() - 1, -1, -1):
		var via: String = _in_viaggio[i]
		if ResourceLoader.load_threaded_get_status(via) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_in_viaggio.remove_at(i)
		var r: Resource = ResourceLoader.load_threaded_get(via)
		if not _butta and r != null:
			pronte[via] = r
	while _in_viaggio.size() < INSIEME and not _da_chiedere.is_empty():
		var via: String = _da_chiedere[0]
		_da_chiedere.remove_at(0)
		if not Pacchetti.deve_arrivare(via) and ResourceLoader.exists(via) and ResourceLoader.load_threaded_request(via) == OK:
			_in_viaggio.append(via)
	if _in_viaggio.is_empty():
		set_process(false)
		if _butta:
			queue_free()


func _exit_tree() -> void:
	for via: String in _in_viaggio:
		ResourceLoader.load_threaded_get(via)
	_in_viaggio.clear()
