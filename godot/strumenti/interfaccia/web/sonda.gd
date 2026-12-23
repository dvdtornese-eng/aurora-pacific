extends Node
## Solo per la prova nel browser (prova-web.mjs): finisce nella COPIA del progetto, mai nel gioco.
## Nel browser parla con `window.__sonda` (la CSP del sito vieta eval): `prendi()` dà un ordine o "", `stato(json)` riceve lo stato.
## Sul computer, con `-- --banco=<cartella>`, registra gli stessi suoni di prova per il confronto.

## caso -> [bus, ampiezza del rumore, volume del lettore in dB]
const CASI: Dictionary = {
	"effetti": [&"Effetti", 0.2, 0.0], "tettuccio": [&"Effetti", 0.2, 0.0],
	"voce": [&"Voci", 0.2, 0.0], "radio": [&"Voci", 0.2, 0.0],
	"motori": [&"Motori", 0.2, 0.0], "abbassa": [&"Motori", 0.2, 0.0],
	"volume": [&"Effetti", 0.2, 0.0], "limite": [&"Armi", 0.9, 10.0],
}
## un tono fisso per vedere se un intoppo del gioco buca il suono
const TONO: Array = [&"Effetti", 0.3, 0.0]

var _tempi: Array = []
var _lettore: AudioStreamPlayer = null
var _scala: float = 0.0        ## > 0: si disegna il 3D a questa misura, per fare presto
var _pagina: JavaScriptObject = JavaScriptBridge.get_interface("__sonda") if OS.has_feature("web") else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--banco="):
			_banco_computer.call_deferred(a.get_slice("=", 1))
		if a == "--scena=menu":
			_salta_preparazioni.call_deferred()


## i giri «diretto» non guardano le attese: né quella dell'apertura né quella della prima missione, che qui durano un minuto l'una
func _salta_preparazioni() -> void:
	for id: StringName in SceltaVolo.campagna():
		(get_tree().current_scene as Principale)._preparate[id] = true


func _process(_delta: float) -> void:
	if _pagina == null:
		return
	if _scala > 0.0:
		# la scena di volo rimette la sua misura quando nasce: si ripete a ogni fotogramma
		get_viewport().scaling_3d_scale = _scala
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	while true:
		var ordine: Variant = _pagina.prendi()
		if str(ordine) == "":
			break
		_esegui(JSON.parse_string(str(ordine)))
	_pagina.stato(JSON.stringify(_stato()))


func _esegui(o: Dictionary) -> void:
	match o["fa"]:
		"tempi":      # quanto è costato ogni passo dell'attesa, ms: [[chiave, ms], …] dal più lungo
			var t: Dictionary = Preparazione.ultimi_tempi
			var righe: Array = t.keys().map(func(k: String) -> Array: return [k, roundi(t[k])])
			righe.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
			_tempi = righe.slice(0, 60)
		"impostazione":
			var v: Variant = o["valore"]
			Impostazioni.scrivi(o["voce"], v)
		"pilota":
			Archivio.cambia_pilota(o["nome"], o["nominativo"])
		"tre_d":
			# solo per andare più svelti: senza scheda grafica un fotogramma in 3D a piena misura dura secondi
			get_viewport().disable_3d = not bool(o["si"])
			_scala = float(o.get("scala", 0.0))
		"salta":
			var volo: ScenaVolo = (get_tree().current_scene as Principale).attuale as ScenaVolo
			volo.regia.salta()
		"vai":
			(get_tree().current_scene as Principale).vai(StringName(o["scena"]))
		"gioca":
			_tempi = []
			(get_tree().current_scene as Principale)._chiede(&"gioca", {"missione": String(o["missione"])})
		"suona":
			_suona(o["caso"], o["modo"])
		"zitto":
			_zitto()


# ---------------------------------------------------------------- banco audio

func _suona(caso: String, modo: String) -> void:
	_zitto()
	# il banco misura un suono alla volta: la musica del menu gli starebbe sotto e falserebbe il confronto col computer
	for n: Node in get_tree().get_nodes_in_group(MusicaMenu.GRUPPO):
		n.queue_free()
	BusAudio.prepara()
	var riga: Array = TONO if caso == "tono" else CASI[caso]
	BusAudio.tettuccio(caso == "tettuccio")
	BusAudio.radio(caso == "radio")
	if caso == "abbassa":
		BusAudio.abbassa(-10.0, -10.0)
	if caso == "volume":
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Effetti"), linear_to_db(0.5))
	_lettore = AudioStreamPlayer.new()
	_lettore.stream = _onda(riga[1], caso == "tono")
	_lettore.bus = riga[0]
	_lettore.volume_db = riga[2]
	_lettore.process_mode = Node.PROCESS_MODE_ALWAYS
	# «gioco» = l'adattatore vero di audio/bus_audio.gd; «sample» = il predefinito di Godot nel browser
	var prima: bool = BusAudio.web
	if modo == "sample":
		BusAudio.web = false
	BusAudio.adatta(_lettore)
	BusAudio.web = prima
	add_child(_lettore)
	_lettore.play()


func _zitto() -> void:
	if _lettore != null:
		_lettore.queue_free()
		_lettore = null
		BusAudio.tettuccio(false)
		BusAudio.radio(false)
		BusAudio.abbassa(0.0, 0.0)
		BusAudio.volumi()


## un secondo in anello: rumore bianco (sempre lo stesso) o un tono a 440 Hz
static func _onda(ampiezza: float, tono: bool) -> AudioStreamWAV:
	var caso: RandomNumberGenerator = RandomNumberGenerator.new()
	caso.seed = 1942
	var dati: PackedByteArray = PackedByteArray()
	dati.resize(44100 * 2)
	for i: int in 44100:
		var v: float = sin(TAU * 440.0 * i / 44100.0) if tono else caso.randf_range(-1.0, 1.0)
		dati.encode_s16(i * 2, int(v * ampiezza * 32767.0))
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 44100
	w.data = dati
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = 44100
	return w


func _banco_computer(cartella: String) -> void:
	Impostazioni.salva_su_disco = false
	get_viewport().disable_3d = true
	BusAudio.prepara()
	var presa: AudioEffectCapture = AudioEffectCapture.new()
	presa.buffer_length = 2.0
	AudioServer.add_bus_effect(0, presa)
	DirAccess.make_dir_recursive_absolute(cartella)
	for caso: String in CASI:
		_suona(caso, "gioco")
		await get_tree().create_timer(0.3).timeout
		presa.clear_buffer()
		await get_tree().create_timer(0.7).timeout
		var f: FileAccess = FileAccess.open(cartella.path_join(caso + ".f32"), FileAccess.WRITE)
		for v: Vector2 in presa.get_buffer(presa.get_frames_available()):
			f.store_float(v.x)
		f.close()
		_zitto()
	FileAccess.open(cartella.path_join("frequenza"), FileAccess.WRITE).store_string(str(int(AudioServer.get_mix_rate())))
	get_tree().quit()


# ---------------------------------------------------------------- lo stato per il browser

## centro e lati di un controllo in pixel CSS, o null se non si vede
func _posto(c: Variant) -> Variant:
	if c == null or not is_instance_valid(c) or not (c as Control).is_visible_in_tree():
		return null
	var k: Control = c
	var r: Rect2 = k.get_viewport().get_screen_transform() * k.get_global_rect()
	var d: float = maxf(1.0, DisplayServer.screen_get_scale())
	return [r.get_center().x / d, r.get_center().y / d, r.size.x / d, r.size.y / d]


## i caratteri a schermo che il font del loro controllo non ha
func _caratteri_mancanti(n: Node, fuori: Dictionary) -> void:
	if n is Control and not (n as Control).is_visible_in_tree():
		return
	if n is Label or n is Button:
		var c: Control = n
		var font: Font = c.get_theme_font(&"font")
		for ch: String in str(c.get("text")):
			if ch.unicode_at(0) > 32 and not font.has_char(ch.unicode_at(0)):
				fuori[ch] = true
	for f: Node in n.get_children():
		_caratteri_mancanti(f, fuori)


func _stato() -> Dictionary:
	var p: Principale = get_tree().current_scene as Principale
	var fin: Vector2i = get_window().size
	var mancanti: Dictionary = {}
	_caratteri_mancanti(get_tree().root, mancanti)
	var s: Dictionary = {
		"scena": String(p.scena) if p != null else "", "fotogrammi": Engine.get_frames_drawn(),
		"tempi": _tempi, "fps": Engine.get_frames_per_second(), "giri": Engine.get_process_frames(), "finestra": [fin.x, fin.y],
		"punto": TemaUI.punto(get_viewport()), "profilo": String(Impostazioni.profilo_grafico().nome),
		"disegno": RenderingServer.get_current_rendering_method(),
		"ios": OS.has_feature("web_ios"), "mobile": OS.has_feature("mobile"),
		"tocco": DisplayServer.is_touchscreen_available(),
		"margini": [KitMenu.margini().x, KitMenu.margini().y, KitMenu.margini().z, KitMenu.margini().w],
		"mancanti": "".join(mancanti.keys()), "lingua": Traduzioni.lingua,
		"frase_hud": Traduzioni.intera("BOMBERS"),
		"difficolta": Impostazioni.leggi("gioco/difficolta"),
		"pilota": Archivio.pilota().get("nome", ""),
		"file_salvati": Array(DirAccess.get_files_at("user://")), "avviso_salvataggio": Archivio.conto().avviso(),
		"memoria_video": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"posti": {}, "pausa": get_tree().paused, "attesa": false, "sopra": "", "pagina": "",
		"fuoco": "", "controller": Input.get_connected_joypads().size(), "ipad": PaginaWeb.e_ipad(),
		"marca": TastoPad.marca_in_uso(),
	}
	var chi: Control = get_viewport().gui_get_focus_owner()
	if chi != null:
		s["fuoco"] = String(chi.name)
	var posti: Dictionary = s["posti"]
	var a: Node = p.attuale if p != null else null
	# la musica delle schermate: quante sono e quanto esce dal bus, non solo se il lettore dice di suonare
	if p != null and p.scena != &"volo":
		var mm: Array = p.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is MusicaMenu)
		var bm: int = AudioServer.get_bus_index(&"Musica")
		s["musica_menu"] = {"quante": mm.size(), "picco": maxf(AudioServer.get_bus_peak_volume_left_db(bm, 0), AudioServer.get_bus_peak_volume_right_db(bm, 0)) if bm >= 0 else -200.0}
	if p != null and p.has_node(^"Attesa"):
		var att: Attesa = p.get_node(^"Attesa") as Attesa
		s["attesa"] = true
		s["barra"] = att.barra.vera
	if a is MenuPrincipale:
		var m: MenuPrincipale = a
		s["hangar_pronto"] = m.hangar.aereo != null or m.hangar.elenco.is_empty()
		s["aereo"] = String(m.hangar.aereo.id) if m.hangar.aereo != null else ""
		s["pagina"] = String(m.pagina)
		s["sopra"] = String((m.sopra.get_script() as Script).get_global_name()) if m.sopra != null else ""
		posti["vola"] = _posto(m.casa.tasto_vola)
		posti["esci"] = _posto(m.casa.angoli.get(&"esci"))
		posti["intero"] = _posto(m.casa.angoli.get(&"intero"))
		posti["pilota"] = _posto(m.casa.tasti.get(&"pilota")) if m.sopra == null else null
		if m.sopra is PannelloMenu:
			posti["account"] = _posto(m.sopra.find_child("Account", true, false) as Control)
		if m.sopra is SchermataConto:
			var c: SchermataConto = m.sopra
			posti["utente"] = _posto(c._utente)
			posti["password"] = _posto(c._password)
			posti["entra"] = _posto(c._entra)
			posti["chiudi"] = _posto(c._piede)
			s["conto"] = {"utente": c._utente.text, "lettere_password": c._password.text.length(),
					"errore": c._errore.text if c._errore.is_visible_in_tree() else ""}
	elif a is ScenaVolo:
		s["filmato"] = (a as ScenaVolo).regia.filmato != null
		var nuvole: Node = (a as ScenaVolo).pezzi.get(&"nuvole")
		s["nuvole"] = nuvole != null and nuvole.has_method(&"imposta_profilo")
		var iv: InterfacciaVolo = (a as ScenaVolo).pezzi.get(&"interfaccia") as InterfacciaVolo
		if iv != null:
			posti["pausa"] = _posto(iv.hud.pulsanti[&"pausa"])
			posti["turbo"] = _posto(iv.hud.pulsanti[&"turbo"])
			posti["fuoco"] = _posto(iv.hud.pulsanti[&"fuoco"])
			posti["carta"] = _posto(iv.hud.carta)
			s["carta"] = {"grande": iv.hud.grande, "larga": iv.hud.carta.get_global_rect().size.x / iv.hud.k}
			if iv.pausa != null:
				posti["riprendi"] = _posto(iv.pausa.bottoni.get(&"riprendi"))
		var au: DirettoreAudio = (a as ScenaVolo).pezzi.get(&"audio") as DirettoreAudio
		if au != null:
			var bus: int = AudioServer.get_bus_index(&"Musica")
			var m: MusicaAudio = au.musica
			s["musica"] = {"stato": String(m.stato), "brano": String(m.clip_in_corso()), "suona": m.lettore.playing,
					"posizione": m.lettore.get_playback_position(), "db_lettore": m.lettore.volume_db,
					"db_bus": AudioServer.get_bus_volume_db(bus), "muto": AudioServer.is_bus_mute(bus), "abbassa_db": (BusAudio.effetto(&"Musica", "abbassa") as AudioEffectAmplify).volume_db,
					"picco": maxf(AudioServer.get_bus_peak_volume_left_db(bus, 0), AudioServer.get_bus_peak_volume_right_db(bus, 0))}
		var g: ComandiGiocatore = Sessione.sorgente as ComandiGiocatore
		if Sessione.partita != null and g != null:
			s["volo"] = {"passi": Sessione.partita.passo_n, "rollio": Sessione.comandi.rollio,
					"beccheggio": Sessione.comandi.beccheggio, "manetta": Sessione.comandi.manetta,
					"stick": g.stick_visibile, "dispositivo": String(g.dispositivo), "fuoco": Sessione.comandi.fuoco,
					"turbo": Sessione.comandi.emergenza, "carrello": Sessione.comandi.carrello}
	return s
