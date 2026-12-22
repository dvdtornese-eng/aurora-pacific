extends Node
## Motore di collaudo: guida il gioco seguendo un piano (piano.json), scatta foto a fotogrammi contati, misura e scrive
## rapporto.json (formato in godot/strumenti/collaudi/CONTRATTO.md). Lo inietta collauda.mjs in una COPIA del progetto: non sta mai nel gioco pubblicato.
## Opzioni dopo «--»: --collaudo-formato=NOME --collaudo-uscita=CARTELLA --collaudo-secondi=N (durata delle misure con una scheda vera)
## --collaudo-lunga=MINUTI prova lunga dopo le tappe: una misura al minuto in serie.json, per vedere se il telefono si scalda o perde memoria
## --collaudo-minuto=SECONDI minuti più corti, per le controprove
## --collaudo-scala=N finge uno schermo fitto (Retina): serve a provare la scala dove lo schermo non ce l'ha

const PIANO: String = "res://addons/collaudo/piano.json"
const RISOLUZIONE: String = "res://comune/risoluzione.gd"
const FORMATI_TEXTURE: Dictionary = {"telefono": {"etc2": Image.FORMAT_ETC2_RGBA8, "astc": Image.FORMAT_ASTC_4x4}, "computer": {"s3tc": Image.FORMAT_DXT5, "bptc": Image.FORMAT_BPTC_RGBA}}
const SCHEDE_FINTE: PackedStringArray = ["llvmpipe", "lavapipe", "swiftshader", "software", "basic render", "paravirtual", "virtual"]
const FOTOGRAMMI_SOFTWARE: int = 6
const BLOCCO: float = 100.0             ## ms: un fotogramma così si vede come uno scatto
const PASSI_MISURA: int = 12           ## la misura dura sempre tanti passi di gioco: la foto della tappa dopo non dipende da quanti se ne disegnano
const LIMITE_APERTURA: int = 600        ## secondi: di più, la schermata d'attesa non finisce mai
const FOTOGRAMMI_LENTI: int = 1       ## nei simulatori: un fotogramma 3D può costare decine di secondi

var _piano: Dictionary = {}
var _formato: String = "mac"
var _uscita: String = "user://collaudo"
var _secondi: float = 8.0
var _lunga: int = 0
var _minuto: float = 60.0
var _scala: float = 1.0                ## pixel per punto: i formati sono scritti in punti, su un Mac Retina la finestra ne vuole il doppio
var _finestra: Vector2i = Vector2i.ZERO   ## quella voluta, in pixel
var _ascolto: Ascolto
var _rapporto: Dictionary = {}
var _software: bool = false
var _telefono: bool = false
var _si_disegna: bool = true
var _lento: bool = false               ## simulatore Apple: OpenGL disegnato dal processore a schermo pieno, decine di secondi a fotogramma
var _orecchio: AudioEffectCapture
var _inizio_script: int = 0
var _giri: int = 0
var _tempi_script: PackedFloat64Array = []
var _campioni: Array[Texture2D] = []      ## le texture di prova di _peso_texture: vive finché la scheda non le ha ricevute


## raccoglie gli errori e gli avvisi di Godot e degli script (arrivano da più fili di esecuzione)
class Ascolto extends Logger:
	var errori: Array[Dictionary] = []
	var avvisi: Array[Dictionary] = []
	var _chiave: Mutex = Mutex.new()

	func _log_error(_funzione: String, file: String, riga: int, codice: String, motivo: String, _avvisa: bool, tipo: int, tracce: Array[ScriptBacktrace]) -> void:
		var dove: String = "%s:%d" % [file, riga]
		for t: ScriptBacktrace in tracce:
			if t.get_frame_count() > 0:
				dove = "%s:%d" % [t.get_frame_file(0), t.get_frame_line(0)]
				break
		var nomi: Dictionary[int, String] = {ERROR_TYPE_ERROR: "motore", ERROR_TYPE_WARNING: "avviso", ERROR_TYPE_SCRIPT: "script", ERROR_TYPE_SHADER: "shader"}
		var voce: Dictionary = {"tipo": nomi.get(tipo, "motore"), "testo": motivo if motivo != "" else codice, "dove": dove}
		_chiave.lock()
		var elenco: Array[Dictionary] = avvisi if tipo == ERROR_TYPE_WARNING else errori
		if elenco.size() < 200:
			elenco.append(voce)
		_chiave.unlock()


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ascolto = Ascolto.new()
	OS.add_logger(_ascolto)
	# la tacca finta va scritta prima che si apra la scena del gioco: questo nodo è il primo ad accendersi
	_piano = JSON.parse_string(FileAccess.get_file_as_string(PIANO)) as Dictionary
	if not OS.has_feature("mobile"):
		_scala = maxf(1.0, DisplayServer.screen_get_scale())
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--collaudo-formato="):
			_formato = a.get_slice("=", 1)
		elif a.begins_with("--collaudo-scala="):
			_scala = float(a.get_slice("=", 1))
	if _scala > 1.0:
		_finestra = Vector2i(Vector2(get_window().size) * _scala)
		get_window().size = _finestra
		get_window().move_to_center()
	# senza, su un computer il gioco non mostra i comandi a tocco e foto e misure da telefono sono di un gioco che nessuno gioca
	if not OS.has_feature("mobile") and _formato != "mac":
		Input.emulate_touch_from_mouse = true
	if not OS.has_feature("mobile") and (_piano.get("tacche", {}) as Dictionary).has(_formato):
		ProjectSettings.set_setting(Interfaccia.FINTA, (_piano["tacche"][_formato] as Array).map(func(p: float) -> float: return p * _scala))


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--collaudo-uscita="):
			_uscita = a.get_slice("=", 1)
		elif a.begins_with("--collaudo-secondi="):
			_secondi = float(a.get_slice("=", 1))
		elif a.begins_with("--collaudo-lunga="):
			_lunga = int(a.get_slice("=", 1))
		elif a.begins_with("--collaudo-minuto="):
			_minuto = float(a.get_slice("=", 1))
		elif a == "--collaudo-lento":     # per provare qui il percorso dei simulatori
			_lento = true
	var scheda: String = RenderingServer.get_video_adapter_name().to_lower()
	for s: String in SCHEDE_FINTE:
		_software = _software or scheda.contains(s)
	# un registratore sul suono finale: sente anche ciò che suona mentre un fotogramma lento blocca il gioco
	_orecchio = AudioEffectCapture.new()
	_orecchio.buffer_length = 30.0
	AudioServer.add_bus_effect(0, _orecchio)
	_software = _software or OS.has_feature("simulator") or bool(_piano.get("emulatore", false))
	_telefono = OS.has_feature("mobile")
	RenderingServer.frame_pre_draw.connect(_script_finiti)
	print("COLLAUDO AVVIO %s, %s, %s, finestra %s" % [OS.get_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), get_window().size])
	_lento = _lento or OS.has_feature("simulator")
	_risoluzione_viva(false)
	if _software and _telefono and not _lento:
		get_viewport().scaling_3d_scale = 0.5   # emulatori Android: circa 0,2 secondi a fotogramma, si può guardare tutto
	if _lento:
		# qui si guarda che tutto funzioni, non la nitidezza: si disegna solo per la foto e la misura, e il 3D è piccolo
		_disegna(false)
	var partenza: int = Time.get_ticks_msec()
	for i: int in 3 if _lento else 10:
		await get_tree().process_frame
	print("COLLAUDO primi fotogrammi in %d ms" % (Time.get_ticks_msec() - partenza))
	if _finestra != Vector2i.ZERO and get_window().size != _finestra:
		push_error("collaudo: il formato %s vuole una finestra %s, lo schermo ne concede %s" % [_formato, _finestra, get_window().size])
	if not _telefono:
		await _giro(_formato)
	else:
		# il telefono non cambia grandezza: si gira lo schermo e si fa un giro in piedi e uno di lato
		var tavoletta: bool = _lato_corto_punti() >= 600.0
		var nome: String = ("ipad" if tavoletta else "iphone") if OS.get_name() == "iOS" else ("tablet-android" if tavoletta else "android")
		for verso: String in ["dritto", "lato"]:
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT if verso == "dritto" else DisplayServer.SCREEN_LANDSCAPE)
			var limite: int = Time.get_ticks_msec() + 15000
			var i: int = 0
			while Time.get_ticks_msec() < limite:
				await get_tree().process_frame
				i += 1
				var s: Vector2i = get_window().size
				if (s.y > s.x) == (verso == "dritto") and i > (6 if _software else 45):
					break
			await _giro("%s-%s" % [nome, verso])
	if _lunga > 0:
		await _prova_lunga()
	_scrivi_testo("finito.txt", "1")
	print("COLLAUDO FINITO errori=%d" % _ascolto.errori.size())
	# si chiude la scena e si aspetta che il filo dell'audio lasci i suoni: uscendo mentre suonano Godot segna una perdita che non c'è
	get_tree().unload_current_scene()
	for i: int in 3:
		await get_tree().process_frame
	OS.delay_msec(200)
	await get_tree().process_frame
	get_tree().quit(0)


## Il gioco sceglie la grafica dal sistema: su un computer che fa finta di essere un telefono prenderebbe quella da computer,
## e foto, memoria e conteggi non direbbero niente del telefono (22/12: 279 MB invece di 120).
func _controlla_profilo(formato: String) -> void:
	var impostazioni: Node = get_node_or_null(^"/root/Impostazioni")
	if impostazioni == null or not impostazioni.has_method(&"profilo_grafico"):
		return
	var usato: Resource = impostazioni.call(&"profilo_grafico")
	_rapporto["profilo_gioco"] = String(usato.get(&"nome")) if usato != null else ""
	if _rapporto["profilo_gioco"] != _rapporto["profilo"]:
		push_error("collaudo: il formato %s vuole la grafica «%s», il gioco usa «%s»" % [formato, _rapporto["profilo"], _rapporto["profilo_gioco"]])


func _giro(formato: String) -> void:
	_giri += 1
	_rapporto = {
		"versione": 1, "progetto": _piano["progetto"], "piattaforma": OS.get_name().to_lower().replace("os x", "macos"), "formato": formato,
		"profilo": _piano.get("profili", {}).get(formato, _piano.get("profilo", "mobile")), "finito": false,
		"dispositivo": _dispositivo(), "avvio_ms": Time.get_ticks_msec(), "tappe": [], "errori": [], "avvisi": [],
	}
	_salva(formato)
	if _giri == 1:
		await _aperto()
	for t: Dictionary in _piano["tappe"]:
		if t.has("formati") and not (t["formati"] as Array).has(formato):
			continue
		await _tappa(t, formato)
		_salva(formato)
	_controlla_profilo(formato)
	_rapporto["finito"] = true
	_salva(formato)


## "attesa_di": il nodo che copre il gioco mentre si apre. Finché c'è, foto e misure sarebbero sue, e quando finisce il gioco cambia scena sotto la
## tappa in corso (22/12: volo tolto a metà della foto, shader e triangoli della preparazione contati come del gioco)
func _aperto() -> void:
	var chi: String = _piano.get("attesa_di", "")
	if chi == "":
		return
	var inizio: int = Time.get_ticks_msec()
	while get_tree().current_scene == null or get_tree().current_scene.get_node_or_null(NodePath(chi)) != null:
		if Time.get_ticks_msec() - inizio > LIMITE_APERTURA * 1000:
			push_error("collaudo: dopo %d s «%s» copre ancora il gioco" % [LIMITE_APERTURA, chi])
			return
		await get_tree().process_frame
	_rapporto["attesa_ms"] = Time.get_ticks_msec() - inizio
	print("COLLAUDO ATTESA «%s» finita in %.1f s" % [chi, _rapporto["attesa_ms"] / 1000.0])


func _tappa(t: Dictionary, formato: String) -> void:
	print("COLLAUDO %s: %s" % [formato, t["nome"]])
	var orologio: PackedInt64Array = [Time.get_ticks_msec()]
	if t.has("scena"):
		seed(1942)
		var vecchia: int = get_tree().current_scene.get_instance_id() if get_tree().current_scene != null else 0
		var esito_cambio: Error = get_tree().change_scene_to_file(t["scena"])
		if esito_cambio != OK:
			push_error("collaudo: la scena %s non si apre (%s)" % [t["scena"], error_string(esito_cambio)])
		# il cambio di scena avviene alla fine del fotogramma: si aspetta che ci sia davvero quella nuova
		for i: int in 600:
			await get_tree().process_frame
			if get_tree().current_scene != null and get_tree().current_scene.get_instance_id() != vecchia:
				break
	_orecchio.clear_buffer()
	for a: Dictionary in t.get("azioni", []):
		if a.get("dal_secondo_giro", false) and _giri < 2:
			continue
		await _azione(a)
	# l'attesa è scritta in fotogrammi da 1/60: su uno schermo a 120 passerebbe la metà del tempo e la foto uscirebbe col sipario ancora a mezz'aria
	var attesa: int = int(t.get("attesa", 30))
	var passati: int = 0
	var passato: float = 0.0
	var al_buio: int = attesa - int(t.get("disegna", attesa)) if _software else 0
	while passati < attesa or passato < attesa / 60.0 - 0.001:
		_disegna(not _lento and passati >= al_buio)
		await get_tree().process_frame
		passati += 1
		passato += get_process_delta_time() / maxf(Engine.time_scale, 0.001)
	orologio.append(Time.get_ticks_msec())
	if _lento:
		get_viewport().scaling_3d_scale = 0.15   # qui e non all'avvio: il gioco sceglie la sua quando apre una scena
		_disegna(true)
		for i: int in FOTOGRAMMI_LENTI:
			await get_tree().process_frame
	orologio.append(Time.get_ticks_msec())
	# "suono": true = si deve sentire qualcosa; un numero = il picco minimo in decibel (per distinguere gli spari dal mare)
	var soglia: float = -60.0 if t.get("suono", false) is bool else float(t["suono"])
	var picco: float = _senti()
	if t.has("suono"):
		# il suono va col tempo vero, le foto a fotogrammi contati: si ascolta per poco, a scena ferma, e la foto non cambia
		var fine: int = Time.get_ticks_msec() + 400
		while picco < soglia and Time.get_ticks_msec() < fine:
			OS.delay_msec(20)
			picco = maxf(picco, _senti())
	var esito: Dictionary = {"nome": t["nome"], "foto": null}
	if not t.get("foto", true):
		esito["senza_foto"] = true   # lo ha scelto il piano: non è una foto mancata
	else:
		await RenderingServer.frame_post_draw
		var immagine: Image = get_viewport().get_texture().get_image()
		if immagine == null or immagine.is_empty():
			push_error("collaudo: foto vuota nella tappa %s" % t["nome"])
		else:
			DirAccess.make_dir_recursive_absolute(_uscita.path_join(formato))
			immagine.save_png(_uscita.path_join(formato).path_join(String(t["nome"]) + ".png"))
			esito["foto"] = String(t["nome"]) + ".png"
	if t.get("interfaccia", true):
		var guai: Array[String] = Interfaccia.controlla(get_viewport(), Interfaccia.area_sicura(get_window()), _telefono or formato != "mac", _pixel_per_punto())
		for g: String in guai:
			_ascolto.errori.append({"tipo": "interfaccia", "testo": g, "dove": "%s/%s" % [formato, t["nome"]]})
	if t.has("pesi") and (t.get("pesi_formati", [formato]) as Array).has(formato):      # prima della misura: lì il tempo scorre e la scena non è più quella della foto
		var aiuto: Object = (load(t["pesi"]) as GDScript).new()
		aiuto.set(&"foto", _uscita.path_join(formato).path_join(t["nome"]))      # chi fa anche foto: l'inizio del loro nome
		esito["pesi"] = await aiuto.call(&"pesa", _misura_breve, 2 if _software else 30)
		for v: Dictionary in esito["pesi"]:
			print("COLLAUDO PESO %s: %s ms (risparmio %s), %d chiamate" % [v["parte"], v["gpu_ms"], v["risparmio_ms"], v["chiamate"]])
	orologio.append(Time.get_ticks_msec())
	esito.merge(await _misura())
	orologio.append(Time.get_ticks_msec())
	if _lento:
		print("COLLAUDO   attesa %d ms, disegno %d, foto %d, misura %d" % [orologio[1] - orologio[0], orologio[2] - orologio[1], orologio[3] - orologio[2], orologio[4] - orologio[3]])
		_disegna(false)
	esito["audio_db"] = snappedf(picco, 0.1)
	if t.has("suono") and picco < soglia:
		var suonano: PackedStringArray = []
		for n: Node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
			suonano.append("%s %s a %.2f s" % [n.name, "suona" if n.get(&"playing") else "fermo", n.call(&"get_playback_position")])
		push_error("collaudo: nella tappa %s non si sente niente (picco %.1f dB, atteso %.0f; %s)" % [t["nome"], picco, soglia, ", ".join(suonano)])
	for v: Dictionary in t.get("verifica", []):
		_verifica(v, t["nome"])
	(_rapporto["tappe"] as Array).append(esito)


## {"nodo": ".", "campo": "colpi", "almeno": 1} oppure "al_massimo" o "uguale"
func _verifica(v: Dictionary, tappa: String) -> void:
	var nodo: Node = _nodo(v["nodo"])
	var valore: Variant = nodo.get(StringName(v["campo"])) if nodo != null else null
	var bene: bool = valore != null
	if v.has("uguale"):
		bene = bene and valore == v["uguale"]
	if v.has("almeno"):
		bene = bene and float(valore) >= float(v["almeno"])
	if v.has("al_massimo"):
		bene = bene and float(valore) <= float(v["al_massimo"])
	if not bene:
		push_error("collaudo: tappa %s, %s.%s vale %s, atteso %s" % [tappa, v["nodo"], v["campo"], valore, JSON.stringify(v)])


func _nodo(via: String) -> Node:
	return get_tree().current_scene if via == "." else get_tree().current_scene.get_node_or_null(via)


## picco in decibel di ciò che è uscito dagli altoparlanti dall'ultima volta. Un campione ogni 8 basta e costa poco.
func _senti() -> float:
	var suono: PackedVector2Array = _orecchio.get_buffer(_orecchio.get_frames_available())
	var massimo: float = 0.0
	for i: int in range(0, suono.size(), 8):
		massimo = maxf(massimo, maxf(absf(suono[i].x), absf(suono[i].y)))
	return maxf(linear_to_db(massimo), -200.0)


## RenderingServer.render_loop_enabled non basta: Godot disegna lo stesso, senza mostrare, finché c'è una texture o un buffer da aggiornare
func _disegna(acceso: bool) -> void:
	if acceso != _si_disegna:
		_si_disegna = acceso
		RenderingServer.viewport_set_active(get_viewport().get_viewport_rid(), acceso)


## {"chiama": "." (scena) o un percorso, "metodo": "x", "argomenti": []} · {"comando": "fuoco", "premi": true} · {"aspetta": N fotogrammi}
## {"tocco": [0..1, 0..1] della finestra, oppure "su": nome di un comando a schermo con "tocco" dentro il suo riquadro, "dito": 0, "premi": true}
## {"prova": "res://prove/….gd", "metodo": "x", "argomenti": []}: un aiutante del progetto, per ciò che non si fa con i soli comandi
func _azione(a: Dictionary) -> void:
	if a.has("prova"):
		var aiuto: Object = (load(a["prova"]) as GDScript).new() if ResourceLoader.exists(a["prova"]) else null
		if aiuto == null:
			push_error("collaudo: manca %s" % a["prova"])
		else:
			_disegna(false)
			await aiuto.callv(StringName(a["metodo"]), a.get("argomenti", []))
			_disegna(not _lento)
	elif a.has("chiama"):
		var nodo: Node = _nodo(a["chiama"])
		if nodo == null:
			push_error("collaudo: nodo %s non trovato" % a["chiama"])
		else:
			await nodo.callv(StringName(a["metodo"]), a.get("argomenti", []))
	elif a.has("tocco"):
		var e: InputEventScreenTouch = InputEventScreenTouch.new()
		e.index = int(a.get("dito", 0))
		var riquadro: Rect2 = Rect2(Vector2.ZERO, get_window().size)
		if a.has("su"):
			var c: Control = get_tree().root.find_child(a["su"], true, false) as Control
			if c == null:
				push_error("collaudo: comando a schermo %s non trovato" % a["su"])
				return
			riquadro = get_viewport().get_screen_transform() * (c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size))
		e.position = riquadro.position + Vector2(a["tocco"][0], a["tocco"][1]) * riquadro.size
		e.pressed = a.get("premi", true)
		Input.parse_input_event(e)
	elif a.has("comando"):
		var azione: InputEventAction = InputEventAction.new()
		azione.action = StringName(a["comando"])
		azione.pressed = a.get("premi", true)
		Input.parse_input_event(azione)
	for i: int in int(a.get("aspetta", 1)):
		await get_tree().process_frame


## Il tempo degli script va dall'inizio del fotogramma a quando il motore comincia a disegnare.
## (Performance.TIME_PROCESS non serve: è il fotogramma peggiore dell'ultimo secondo, disegno e attesa dello schermo compresi.)
func _script_finiti() -> void:
	if _inizio_script > 0:
		_tempi_script.append((Time.get_ticks_usec() - _inizio_script) / 1000.0)
	_inizio_script = 0


func _misura() -> Dictionary:
	var vista: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vista, true)
	for i: int in 1 if _lento else 4:
		await get_tree().process_frame
	var compilati: int = _pipeline()
	var giri: PackedFloat64Array = []
	var cpu: PackedFloat64Array = []
	var gpu: PackedFloat64Array = []
	var fisica: PackedFloat64Array = []
	var chiamate: int = 0
	var divise: PackedInt32Array = [0, 0, 0]   # scena, ombre, schermo (comandi, scritte)
	var pezzi: PackedInt32Array = [0, 0, 0]    # gli stessi tre: sullo schermo ogni lettera è un pezzo, quindi non si sommano agli oggetti 3D
	var viste: Array[Viewport] = [get_viewport()]
	for v: Node in get_tree().root.find_children("*", "SubViewport", true, false):
		viste.append(v as Viewport)
	var triangoli: int = 0
	_tempi_script.clear()
	var inizio: int = Time.get_ticks_usec()
	var prima: int = inizio
	while (giri.size() < (FOTOGRAMMI_LENTI if _lento else FOTOGRAMMI_SOFTWARE)) if _software or _lento else (Time.get_ticks_usec() - inizio < int(_secondi * 1e6)):
		await get_tree().process_frame
		var ora: int = Time.get_ticks_usec()
		giri.append((ora - prima) / 1000.0)
		prima = ora
		_inizio_script = ora
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vista) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vista))
		fisica.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		var totale: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var ora_divise: Array[PackedInt32Array] = _dividi(viste, totale)
		for tipo: int in 3:
			divise[tipo] = maxi(divise[tipo], ora_divise[0][tipo])
			pezzi[tipo] = maxi(pezzi[tipo], ora_divise[1][tipo])
		chiamate = maxi(chiamate, totale)
		triangoli = maxi(triangoli, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	_inizio_script = 0
	if _software and not _lento:
		_disegna(false)
		for i: int in PASSI_MISURA - giri.size():
			await get_tree().process_frame
		_disegna(true)
	var gpu_nota: bool = _quantile(gpu, 0.5) > 0.0
	var medio: float = _quantile(giri, 0.5)
	var lunghi: int = 0
	for g: float in giri:
		lunghi += 1 if g > maxf(50.0, medio * 2.5) else 0
	var debug: bool = OS.is_debug_build()
	return {
		"fotogrammi": giri.size(), "lunghi": lunghi, "scala_3d": snappedf(get_viewport().scaling_3d_scale, 0.001),
		"ms": {"mediano": medio, "p95": _quantile(giri, 0.95), "p99": _quantile(giri, 0.99), "peggiore": _quantile(giri, 1.0)},
		"cpu_ms": {"mediano": _quantile(cpu, 0.5), "p95": _quantile(cpu, 0.95)},
		"gpu_ms": {"mediano": _quantile(gpu, 0.5), "p95": _quantile(gpu, 0.95)} if gpu_nota else null,
		"script_ms": _quantile(_tempi_script, 0.5) if not _tempi_script.is_empty() else null, "fisica_ms": _quantile(fisica, 0.5),
		"chiamate": chiamate, "chiamate_scena": divise[0], "chiamate_ombre": divise[1], "chiamate_schermo": divise[2],
		"triangoli": triangoli, "oggetti": pezzi[0] + pezzi[1], "pezzi_schermo": pezzi[2],
		"nodi": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"nodi_orfani": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) if debug else null,
		"particelle": _particelle(),
		"memoria_mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1) if debug else null,
		"processo_mb": _memoria_processo(),
		"memoria_video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"memoria_buffer_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, 0.1),
		"memoria_texture_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"shader_compilati": (_pipeline() - compilati) if RenderingServer.get_current_rendering_method() != "gl_compatibility" else null,
	}


## In High la risoluzione del 3D segue da sola il tempo della scheda. Nelle tappe sta ferma, altrimenti foto e misure cambierebbero da un giro
## all'altro (e senza una scheda vera scenderebbe sempre al minimo); nella prova lunga è viva, come per chi gioca.
func _risoluzione_viva(viva: bool) -> void:
	if ResourceLoader.exists(RISOLUZIONE):
		(load(RISOLUZIONE) as GDScript).set(&"viva", viva)


## pochi secondi (o fotogrammi, senza una scheda vera): serve a confrontare la stessa scena con una parte in meno
func _misura_breve() -> Dictionary:
	var vista: RID = get_viewport().get_viewport_rid()
	var giri: PackedFloat64Array = []
	var gpu: PackedFloat64Array = []
	var inizio: int = Time.get_ticks_usec()
	var prima: int = inizio
	while giri.size() < 3 if _software else Time.get_ticks_usec() - inizio < 2_000_000:
		await get_tree().process_frame
		var ora: int = Time.get_ticks_usec()
		giri.append((ora - prima) / 1000.0)
		prima = ora
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vista))
	return {"gpu_ms": _quantile(gpu, 0.5), "ms": _quantile(giri, 0.5), "chiamate": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}


## Una misura al minuto sull'ultima scena del piano. Il giudizio lo dà prestazioni/calore.mjs.
## "lunga": "res://prove/….gd" nel piano: un aiutante con  comincia()  che tiene viva la partita, e  in_gioco  (falso mentre carica: quei
## fotogrammi non contano),  partite  e  stato()  (che cosa succede in questo secondo: finisce in traccia.json). Senza, una battaglia finisce in pochi minuti e il resto misurerebbe il menu.
func _prova_lunga() -> void:
	DisplayServer.screen_set_keep_on(true)
	_risoluzione_viva(_piano.get("risoluzione_viva", true))
	var vista: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vista, true)
	var aiuto: Object = null
	if _piano.has("lunga"):
		aiuto = (load(_piano["lunga"]) as GDScript).new() if ResourceLoader.exists(_piano["lunga"]) else null
		if aiuto == null:
			push_error("collaudo: manca %s" % _piano["lunga"])
			return
		aiuto.call(&"comincia")
	var serie: Array[Dictionary] = []
	var traccia: PackedStringArray = []      # un secondo per riga: i rallentamenti di pochi secondi nella media del minuto spariscono
	var secondo: int = 0
	var da: int = 0
	for minuto: int in _lunga + 1:
		var giri: PackedFloat64Array = []
		var gpu: PackedFloat64Array = []
		var scale_viste: PackedFloat64Array = []
		var inizio: int = Time.get_ticks_usec()
		var prima: int = inizio
		while Time.get_ticks_usec() - inizio < int(_minuto * 1e6):
			await get_tree().process_frame
			var ora: int = Time.get_ticks_usec()
			if aiuto == null or aiuto.get(&"in_gioco"):
				giri.append((ora - prima) / 1000.0)
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vista))
				scale_viste.append(get_viewport().scaling_3d_scale)
			prima = ora
			if ora - inizio >= (secondo + 1) * 1_000_000:
				secondo = int((ora - inizio) / 1e6)
				if giri.size() > da:
					var riga: Dictionary = {"minuto": minuto, "secondo": secondo, "ms": _quantile(giri.slice(da), 0.5), "peggiore": _quantile(giri.slice(da), 1.0), "gpu_ms": _quantile(gpu.slice(da), 0.5),
						"chiamate": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "scala_3d": snappedf(get_viewport().scaling_3d_scale, 0.001)}
					if aiuto != null and aiuto.has_method(&"stato"):
						riga.merge(aiuto.call(&"stato") as Dictionary)
					traccia.append(JSON.stringify(riga))
				da = giri.size()
		var memoria: Variant = _memoria_processo()
		if memoria == null and OS.is_debug_build():
			memoria = snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)
		var misurato: bool = not giri.is_empty()
		serie.append({
			"minuto": minuto, "fps_mediani": snappedf(1000.0 / maxf(_quantile(giri, 0.5), 0.001), 0.1) if misurato else null,
			"ms_p95": _quantile(giri, 0.95) if misurato else null, "ms_p99": _quantile(giri, 0.99) if misurato else null,
			"gpu_ms": _quantile(gpu, 0.5) if _quantile(gpu, 0.5) > 0.0 else null, "scala_3d": _quantile(scale_viste, 0.5), "scala_minima": _quantile(scale_viste, 0.0), "fotogrammi": giri.size(), "blocchi": Array(giri).filter(func(ms: float) -> bool: return ms > BLOCCO).size(), "partite": aiuto.get(&"partite") if aiuto != null else null,
			"memoria_mb": memoria, "memoria_video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1),
			"batteria": null, "stato_termico": null,   # Godot 4.8 non li dà: il calore si vede dal calo dei fotogrammi
		})
		_scrivi_testo("serie.json", JSON.stringify({"profilo": _rapporto["profilo"], "software": _software, "debug": OS.is_debug_build(), "dispositivo": _dispositivo(), "errori": _ascolto.errori, "serie": serie}, "  "))
		_scrivi_testo("traccia.json", "[\n%s\n]" % ",\n".join(traccia))
		secondo = 0
		da = 0
		print("COLLAUDO LUNGO minuto %d: %s fps, scheda %s ms, 3D a %s, blocchi %d, partita %s" % [minuto, serie[-1]["fps_mediani"], serie[-1]["gpu_ms"], serie[-1]["scala_3d"], serie[-1]["blocchi"], serie[-1]["partite"]])


func _pipeline() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS)


## [chiamate, pezzi] di questo fotogramma, divisi in scena, ombre e schermo. Una tela disegnata una volta sola (UPDATE_ONCE) tiene per sempre i
## numeri di quella volta: il 22/12 l'HUD in un'immagine unica risultava 885 chiamate, ed erano 1. Una tela ferma conta solo se il totale del
## fotogramma la contiene davvero, così chi la ridisegna ogni volta non la scampa
func _dividi(viste: Array[Viewport], totale: int) -> Array[PackedInt32Array]:
	var chiamate: PackedInt32Array = [0, 0, 0]
	var pezzi: PackedInt32Array = [0, 0, 0]
	var ferme: Array[Viewport] = []
	var resto: int = totale
	for v: Viewport in viste:
		if not is_instance_valid(v):
			continue
		if RenderingServer.viewport_get_update_mode(v.get_viewport_rid()) == RenderingServer.VIEWPORT_UPDATE_DISABLED:
			ferme.append(v)
		else:
			resto -= _somma(v, chiamate, pezzi)
	for v: Viewport in ferme:
		var sue: int = 0
		for tipo: int in 3:
			sue += v.get_render_info(tipo as Viewport.RenderInfoType, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		if sue > 0 and sue <= resto:
			resto -= _somma(v, chiamate, pezzi)
	return [chiamate, pezzi]


func _somma(v: Viewport, chiamate: PackedInt32Array, pezzi: PackedInt32Array) -> int:
	var sue: int = 0
	for tipo: int in 3:
		var n: int = v.get_render_info(tipo as Viewport.RenderInfoType, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		chiamate[tipo] += n
		pezzi[tipo] += v.get_render_info(tipo as Viewport.RenderInfoType, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
		sue += n
	return sue


func _particelle() -> int:
	var n: int = 0
	for p: Node in get_tree().root.find_children("*", "GPUParticles3D", true, false):
		var g: GPUParticles3D = p as GPUParticles3D
		if g.emitting and g.is_visible_in_tree():
			n += int(g.amount * g.amount_ratio)
	return n


## memoria del processo: si legge solo dove il sistema la dà in un file
func _memoria_processo() -> Variant:
	if not FileAccess.file_exists("/proc/self/status"):
		return null
	# i file di /proc dichiarano lunghezza zero: si leggono una riga alla volta
	var f: FileAccess = FileAccess.open("/proc/self/status", FileAccess.READ)
	for i: int in 80:
		var riga: String = f.get_line()
		if riga.begins_with("VmRSS:"):
			return snappedf(riga.to_int() / 1024.0, 0.1)
	return null


func _dispositivo() -> Dictionary:
	var f: Window = get_window()
	var s: Rect2i = Interfaccia.area_sicura(f)
	var legge: Array[String] = []
	for formato: String in ["s3tc", "bptc", "etc2", "astc"]:
		if RenderingServer.has_os_feature(formato):
			legge.append(formato)
	var peso: Dictionary = {}
	for formato: String in FORMATI_TEXTURE["telefono" if OS.has_feature("mobile") else "computer"]:
		peso[formato] = _peso_texture(FORMATI_TEXTURE["telefono" if OS.has_feature("mobile") else "computer"][formato])
	_campioni.clear.call_deferred()
	return {
		"sistema": OS.get_name(), "versione_sistema": OS.get_version(), "modello": OS.get_model_name(),
		"scheda": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(),
		"renderer": RenderingServer.get_current_rendering_method(), "driver": RenderingServer.get_current_rendering_driver_name(),
		"godot": "%s" % Engine.get_version_info()["string"], "finestra": [f.size.x, f.size.y],
		"schermo": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y], "scala": DisplayServer.screen_get_scale(),
		"area_sicura": [s.position.x, s.position.y, s.size.x, s.size.y],
		"processori": OS.get_processor_count(), "memoria_mb": int(OS.get_memory_info()["physical"] / 1048576.0),
		"texture_lette": legge, "texture_peso": peso, "texture_compresse": (peso.values().max() as float) < 1.5,
		"audio": AudioServer.get_driver_name(), "software": _software, "debug": OS.is_debug_build(),
	}


## Quante volte il suo peso occupa in memoria una texture compressa di prova: 1 su una scheda vera. Gli emulatori dicono di leggerle, ma poi
## le tengono aperte (4 volte e più): lì la memoria video del gioco non è quella di un telefono
func _peso_texture(formato: Image.Format) -> float:
	const LATO: int = 2048
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if rd == null:                   # con OpenGL la memoria la conta Godot dai file, non la scheda
		return 1.0
	var byte: PackedByteArray = []
	byte.resize(LATO * LATO)         # questi formati usano un byte a pixel
	RenderingServer.force_sync()
	var prima: int = rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES)
	_campioni.append(ImageTexture.create_from_image(Image.create_from_data(LATO, LATO, false, formato, byte)))
	RenderingServer.force_sync()
	return snappedf(float(rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) - prima) / byte.size(), 0.1)


func _pixel_per_punto() -> float:
	match OS.get_name():
		"iOS":
			return DisplayServer.screen_get_scale()
		"Android":
			return DisplayServer.screen_get_dpi() / 160.0
	return _scala


func _lato_corto_punti() -> float:
	var s: Vector2i = DisplayServer.screen_get_size()
	return minf(s.x, s.y) / maxf(_pixel_per_punto(), 0.1)


func _quantile(v: PackedFloat64Array, q: float) -> float:
	if v.is_empty():
		return 0.0
	var o: PackedFloat64Array = v.duplicate()
	o.sort()
	return snappedf(o[mini(o.size() - 1, int(q * o.size()))], 0.001)


func _salva(formato: String) -> void:
	_rapporto["errori"] = _ascolto.errori.duplicate()
	_rapporto["avvisi"] = _ascolto.avvisi.duplicate()
	_scrivi_testo(formato.path_join("rapporto.json"), JSON.stringify(_rapporto, "  "))


func _scrivi_testo(nome: String, testo: String) -> void:
	var via: String = _uscita.path_join(nome)
	DirAccess.make_dir_recursive_absolute(via.get_base_dir())
	var f: FileAccess = FileAccess.open(via, FileAccess.WRITE)
	if f == null:
		print("COLLAUDO ERRORE: non scrivo ", via)
		return
	f.store_string(testo)
	f.close()
