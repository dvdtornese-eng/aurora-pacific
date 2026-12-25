extends Node
## Quanto lavora il processore a ogni fotogramma, pezzo per pezzo, in una partita vera (nel browser dell'iPhone il GDScript è la parte
## che si paga di più, e la scheda grafica non c'entra). Il volo è fermo in un istante e la camera va avanti a 120 m/s girando piano:
##   godot --headless --path . res://prove/mondo/processore.tscn -- --missione=op3-m1 --secondi=30 [--profilo=web] [--giri=600]
## Con --missione=atollo è la Battaglia aperta (la stessa del banco di prova). Con --funzioni=1 (e Godot lanciato con -d)
## stampa anche quanto pesa ogni funzione.
## Righe «PROCESSORE  microsecondi in media · il fotogramma peggiore  pezzo». I numeri valgono solo come confronto fra due versioni.

const Foto := preload("res://prove/modelli/foto.gd")

var _opzioni: Dictionary[String, String] = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % _opzioni.get("profilo", "web")) as ProfiloGrafico
	Risoluzione.viva = false
	if _opzioni.has("telefono"):               # --telefono=1: con i ritmi ridotti di suoni e cruscotto del telefono
		Pacchetti.sul_telefono = true
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("grafica/profilo", String(profilo.nome))
	var id: StringName = StringName(_opzioni.get("missione", "op3-m1"))
	var dati: Dictionary = Modi.missione(id, {"aereo": "f6f", "carico": "pulito", "seme": 1, "difficolta": "medio"}) if Modi.ha(id) else Campagna.missione(id)
	var scena: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	scena.missione = dati
	add_child(scena)
	var battaglia: Battaglia = Battaglia.new()
	var chi: Foto.MandaPilota = Foto.MandaPilota.new()
	chi.battaglia = battaglia
	chi.pilota = PilotaMissione.per(StringName(dati.get("id", "")))
	Sessione.inizia(battaglia, dati, 1, chi)
	while battaglia.secondi() < float(_opzioni.get("secondi", "30")):
		for i: int in 30:
			Sessione.un_passo()
		await get_tree().process_frame
	for i: int in 30:
		await get_tree().process_frame
	_misura(scena, battaglia)
	get_tree().quit()


func _misura(scena: ScenaVolo, battaglia: Battaglia) -> void:
	var giri: int = int(_opzioni.get("giri", "600"))
	var fine: float = 1.0 / 60.0
	var camera: Camera3D = scena.regia.camera
	var lavori: Dictionary[String, Callable] = {}
	for n: Node in scena.find_children("*", "Node", true, false):
		if n.has_method(&"_process") and n.is_processing():
			lavori["_process  " + _chi(n)] = n._process.bind(fine)
	for n: Node in scena.pezzi.values():
		if n.has_method(&"fotogramma"):
			lavori["fotogramma  " + _chi(n)] = Callable(n, &"fotogramma").bind(fine)
	var conto: PackedInt32Array = [0]
	if not _opzioni.has("tutto-animato"):     # --tutto-animato=1: come prima, per confronto
		lavori["chi si vede"] = func() -> void:
			conto[0] += 1
			if conto[0] % Quadro.OGNI == 0:
				Quadro.scegli(scena.viste.values(), battaglia.giocatore, camera)
	lavori["tutte le viste dei mezzi"] = func() -> void:
		for v: VistaMezzo in scena.viste.values():
			v.disegna(0.5, fine)
	lavori["la regia"] = scena.regia.aggiorna.bind(fine)
	lavori["un passo della simulazione"] = Sessione.un_passo
	for via: String in _opzioni.get("anche", "").split(",", false):      # --anche=Nodo:metodo, per guardare dentro un pezzo
		var n: Node = scena.find_child(via.get_slice(":", 0), true, false)
		lavori[via] = Callable(n, StringName(via.get_slice(":", 1)))
	var somma: Dictionary[String, int] = {}
	var peggio: Dictionary[String, int] = {}
	if _opzioni.has("funzioni"):
		EngineDebugger.profiler_enable(&"scripts", true, [120])
	for g: int in giri:
		camera.global_position += -camera.global_basis.z * 2.0
		camera.global_basis = camera.global_basis.rotated(Vector3.UP, 0.004)
		for nome: String in lavori:
			var da: int = Time.get_ticks_usec()
			lavori[nome].call()
			var usati: int = Time.get_ticks_usec() - da
			somma[nome] = somma.get(nome, 0) + usati
			peggio[nome] = maxi(peggio.get(nome, 0), usati)
	if _opzioni.has("funzioni"):
		EngineDebugger.profiler_enable(&"scripts", false)
	var nomi: Array = lavori.keys()
	nomi.sort_custom(func(a: String, b: String) -> bool: return somma[a] > somma[b])
	print("PROCESSORE  aerei %d · viste %d · giri %d" % [battaglia.aerei.size(), scena.viste.size(), giri])
	for nome: String in nomi:
		if somma[nome] > giri:
			print("PROCESSORE %7.1f · %6d  %s" % [float(somma[nome]) / giri, peggio[nome], nome])


func _chi(n: Node) -> String:
	var s: Script = n.get_script()
	return "%s (%s)" % [n.name, s.resource_path.trim_prefix("res://") if s != null else n.get_class()]
