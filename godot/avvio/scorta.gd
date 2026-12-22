class_name Scorta
extends Node
## Mentre si legge il briefing il volo si carica in disparte: chi preme «Vola» lo trova quasi tutto pronto. Due file alla volta, perché
## il volto che parla non vada a scatti. Ciò che ha preso resta in memoria finché la scorta vive: Principale la butta tornando al menu.

const INSIEME: int = 2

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
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = missione.get("ripiego_modelli", {})
	for g: Dictionary in [missione.get("giocatore", {})] + (missione.get("gruppi", []) as Array):
		_mezzo(t, SchedaMezzo.di(StringName(g.get("tipo", ""))), g.get("livrea", ""), profilo)
	for n: Dictionary in missione.get("navi", []):
		_mezzo(t, SchedaMezzo.di(StringName(n["tipo"]), &"nave"), n.get("livrea", ""), profilo)
	for x: Dictionary in missione.get("bersagli", []):
		var cat: StringName = VistaTerra.cartella(StringName(x["tipo"]))
		if cat != &"":
			_mezzo(t, SchedaMezzo.di(StringName(x["tipo"]), cat), "", profilo)
	SchedaMezzo.ripieghi = prima
	return t


static func _mezzo(t: PackedStringArray, s: SchedaMezzo, livrea: String, profilo: ProfiloGrafico) -> void:
	if s == null:
		return
	for via: String in [s.scena] + Array(Vestito.immagini(s, profilo, livrea)):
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
		if ResourceLoader.exists(via) and ResourceLoader.load_threaded_request(via) == OK:
			_in_viaggio.append(via)
	if _in_viaggio.is_empty():
		set_process(false)
		if _butta:
			queue_free()


func _exit_tree() -> void:
	for via: String in _in_viaggio:
		ResourceLoader.load_threaded_get(via)
	_in_viaggio.clear()
