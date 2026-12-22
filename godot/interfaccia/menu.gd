class_name MenuPrincipale
extends Node
## La prima schermata è l'hangar. Questo nodo tiene la scena 3D, le due pagine (casa e hangar), i cartoncini sopra
## (scelta del volo, pilota, dati, impostazioni, account) e fa partire il volo: riempie SceltaVolo e chiede «gioca».

signal chiede(azione: StringName, dati: Dictionary)   ## lo ascolta Principale (avvio/principale.gd)

## `interfaccia/hangar.tscn` è questa stessa scena aperta già sull'aereo e le vernici
@export var apre_hangar: bool = false

const SCENA_HANGAR: String = "res://interfaccia/hangar/hangar.tscn"
const BASSO: float = 420.0         ## punti: sotto, è un telefono di lato
const SCENA_IMPOSTAZIONI: String = "res://interfaccia/impostazioni/impostazioni.tscn"

## l'account è di un'altra area: la voce compare solo se la sua scena c'è
static var scena_conto: String = "res://interfaccia/conto/conto.tscn"

var hangar: HangarScena
var casa: PaginaCasa
var vista: PaginaHangar
var pagina: StringName = &"casa"
var sopra: Control = null          ## ciò che è aperto sopra la pagina, o nessuno
var cartoncino: PannelloMenu = null  ## i dati dell'aereo, nell'hangar

var _ui: Control = Control.new()
var _velo: ColorRect = ColorRect.new()
var _ritorno: Control = null       # chi aveva il fuoco prima di aprire sopra
var _povero_di_prima: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Traduzioni.prepara()
	KitMenu.azioni_controller()
	_povero_di_prima = OS.low_processor_usage_mode
	hangar = HangarScena.prendi()
	add_child(hangar)
	var strato: CanvasLayer = CanvasLayer.new()
	strato.name = "Strato"
	add_child(strato)
	var vignetta: ColorRect = ColorRect.new()
	vignetta.name = "Vignetta"
	vignetta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignetta.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://interfaccia/hangar/ui/vignetta.gdshader") as Shader
	vignetta.material = m
	strato.add_child(vignetta)
	_ui.name = "Interfaccia"
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = TemaUI.tema()
	_ui.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # le scritte arrivano già tradotte
	strato.add_child(_ui)
	casa = PaginaCasa.new(ResourceLoader.exists(scena_conto))
	casa.voce.connect(apri_voce)
	casa.vola.connect(vola)
	_ui.add_child(casa)
	vista = PaginaHangar.new()
	vista.visible = false
	vista.indietro.connect(torna_casa)
	vista.cambia.connect(hangar.cambia)
	vista.vernice.connect(_vernice)
	vista.carico.connect(_carico)
	vista.dati.connect(_apri_dati)
	vista.vola.connect(vola)
	vista.orbita.connect(hangar.orbita)
	_ui.add_child(vista)
	_velo.name = "Velo"
	_velo.color = Color(0.0, 0.0, 0.0, 0.28)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.visible = false
	_velo.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			chiudi_sopra())
	_ui.add_child(_velo)
	SceltaVolo.scegli(SceltaVolo.modalita)
	hangar.aereo_montato.connect(func(_id: StringName) -> void: _aereo_cambiato())
	hangar.in_arrivo.connect(func(id: StringName, parte: float) -> void:
		if parte < 0.0:
			_aereo_cambiato()                 # torna quello di prima
		vista.arriva(CatalogoHangar.scheda(id).nome, parte))
	_profilo()
	get_viewport().size_changed.connect(impagina)
	Impostazioni.cambiata.connect(_impostazione)
	impagina()
	hangar.imposta_riquadri(casa.riquadro, vista.riquadro, true)
	hangar.mostra(SceltaVolo.aereo)
	_aereo_cambiato()
	KitMenu.fuoco(casa.tasto_vola)
	if apre_hangar:
		apri_hangar()
		hangar.vai_vicino(true, true)


func _exit_tree() -> void:
	OS.low_processor_usage_mode = _povero_di_prima


func _profilo() -> void:
	var p: ProfiloGrafico = Impostazioni.profilo_grafico()
	ScenaVolo.applica_profilo(get_viewport(), p)
	hangar.imposta_profilo(p)
	# sui telefoni, a menu fermo, lo schermo si ridisegna solo se cambia qualcosa
	OS.low_processor_usage_mode = hangar.leggera


func _impostazione(gruppo: StringName, chiave: StringName) -> void:
	if gruppo == &"grafica" and chiave == &"profilo":
		_profilo()
	elif gruppo == &"accesso":
		hangar.inquadra()


func _notification(che: int) -> void:
	if che == NOTIFICATION_TRANSLATION_CHANGED and casa != null:
		impagina.call_deferred()


func impagina() -> void:
	var v: Viewport = get_viewport()
	var p: float = KitMenu.punto(v)
	var area: Rect2 = KitMenu.area(v)
	_ui.theme.default_font_size = int(16.0 * p)
	casa.impagina(area, p)
	vista.impagina(area, p)
	var largo: Rect2 = casa.riquadro
	if sopra is PannelloMenu:
		var in_piedi: bool = area.size.x < area.size.y
		(sopra as PannelloMenu).impagina(_rett_pannello(area, p), p, PannelloMenu.Dove.GIU if in_piedi else PannelloMenu.Dove.CENTRO)
		largo = _accanto(area)
	if cartoncino != null:
		cartoncino.impagina(vista.rett_scheda, p, PannelloMenu.Dove.GIU if area.size.x < area.size.y else PannelloMenu.Dove.SU)
	hangar.imposta_riquadri(largo, vista.riquadro)


## l'aereo si sposta di fianco (o sopra) al cartoncino aperto
func _accanto(area: Rect2) -> Rect2:
	var r: Rect2 = (sopra as PannelloMenu).rettangolo
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	var libero: Rect2 = Rect2(r.end.x, area.position.y, area.end.x - r.end.x, area.size.y)
	if area.size.x < area.size.y:
		libero = Rect2(area.position.x, area.position.y, area.size.x, r.position.y - area.position.y)
	return Rect2(libero.position / schermo, libero.size / schermo)


static func _rett_pannello(area: Rect2, p: float) -> Rect2:
	if area.size.x < area.size.y:
		var alto: float = minf(area.size.y * 0.66, 520.0 * p)
		var largo: float = minf(area.size.x, 520.0 * p)
		return Rect2(area.get_center().x - largo * 0.5, area.end.y - alto, largo, alto)
	var w: float = clampf(area.size.x * 0.44 / p, 300.0, 440.0) * p
	var h: float = minf(area.size.y, 620.0 * p)
	return Rect2(area.position.x, area.get_center().y - h * 0.5, w, h)


# ---------------------------------------------------------------- pagine

func apri_hangar() -> void:
	pagina = &"hangar"
	casa.visible = false
	vista.visible = true
	hangar.vai_vicino(true)
	impagina()
	KitMenu.fuoco(vista.successivo if vista.successivo.visible else vista.tasto_vola)


func torna_casa() -> void:
	_chiudi_dati()
	pagina = &"casa"
	vista.visible = false
	casa.visible = true
	hangar.vai_vicino(false)
	impagina()
	KitMenu.fuoco(casa.tasti[&"hangar"])


func apri_voce(quale: StringName) -> void:
	match quale:
		&"hangar":
			apri_hangar()
		&"volo":
			_apri(PannelloMenu.new("CHOOSE YOUR FLIGHT", _righe_volo))
		&"campagna":
			var campagna: SchermoCampagna = SchermoCampagna.new()
			campagna.vola.connect(vola)
			campagna.missione_scelta.connect(_scrivi_casa)
			_apri(campagna)
		&"pilota":
			_apri(PannelloMenu.new("PILOT", _righe_pilota))
		&"classifica":
			var classifica: SchermoClassifica = SchermoClassifica.new()
			classifica.accedi.connect(func() -> void:
				chiudi_sopra()
				apri_voce(&"account"))
			_apri(classifica)
		&"impostazioni":
			var s: Control = (load(SCENA_IMPOSTAZIONI) as PackedScene).instantiate() as Control
			_apri(s)
		&"esci":
			PaginaWeb.esci()
		&"intero":
			PaginaWeb.schermo_intero(not PaginaWeb.a_schermo_intero())
		&"account":
			_apri((load(scena_conto) as PackedScene).instantiate() as Control)


func _apri(c: Control) -> void:
	if sopra != null:
		return
	_ritorno = get_viewport().gui_get_focus_owner()
	sopra = c
	for pag: Control in [casa, vista]:
		pag.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_velo.visible = c is PannelloMenu   # le impostazioni hanno il loro
	hangar.visible = not c is SchermoCampagna   # la carta copre tutto: l'hangar sotto non si disegna
	casa.visible = false
	_ui.add_child(c)
	if c is PannelloMenu:
		(c as PannelloMenu).misurato.connect(func() -> void: hangar.imposta_riquadri(_accanto(KitMenu.area(get_viewport())), vista.riquadro))
	for segnale: StringName in [&"chiusa", &"chiuso"]:
		if c.has_signal(segnale):
			c.connect(segnale, chiudi_sopra)
	hangar.comandi_attivi = false
	impagina()
	if c is PannelloMenu:
		(c as PannelloMenu).primo_fuoco()


func chiudi_sopra() -> void:
	if sopra == null:
		return
	_ui.remove_child(sopra)
	sopra.queue_free()
	sopra = null
	_velo.visible = false
	hangar.visible = true
	casa.visible = pagina == &"casa"
	for pag: Control in [casa, vista]:
		pag.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	hangar.comandi_attivi = true
	impagina()
	if is_instance_valid(_ritorno) and _ritorno.is_visible_in_tree():
		KitMenu.fuoco(_ritorno)
	else:
		KitMenu.fuoco(casa.tasto_vola if pagina == &"casa" else vista.tasto_vola)


## «indietro» (Esc, B): chiude ciò che sta sopra, poi torna alla prima schermata
func indietro() -> void:
	if sopra != null:
		chiudi_sopra()
	elif cartoncino != null:
		_chiudi_dati()
		KitMenu.fuoco(vista.tasto_dati)
	elif pagina == &"hangar":
		torna_casa()


func _unhandled_input(e: InputEvent) -> void:
	var tasto: InputEventKey = e as InputEventKey
	var pad: InputEventJoypadButton = e as InputEventJoypadButton
	var premuto: bool = (tasto != null and tasto.pressed and not tasto.echo) or (pad != null and pad.pressed)
	if e.is_action_pressed(&"ui_cancel"):
		indietro()
	elif not premuto or sopra != null:
		return
	elif pad != null and pad.button_index == JOY_BUTTON_START:
		vola()
	elif pagina == &"hangar" and ((pad != null and pad.button_index == JOY_BUTTON_LEFT_SHOULDER) or (tasto != null and tasto.keycode in [KEY_Q, KEY_PAGEUP])):
		hangar.cambia(-1)
	elif pagina == &"hangar" and ((pad != null and pad.button_index == JOY_BUTTON_RIGHT_SHOULDER) or (tasto != null and tasto.keycode in [KEY_E, KEY_PAGEDOWN])):
		hangar.cambia(1)
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- aereo, vernice, carico

func _livrea_di(a: AereoHangar) -> StringName:
	if a == null or a.livree.is_empty():
		return &""
	return hangar.livree.get(a.id, StringName(a.livree[0]["id"]))


func _aereo_cambiato() -> void:
	var a: AereoHangar = hangar.aereo
	var nome: String = a.scheda.nome if a != null else ""
	if a != null:
		SceltaVolo.aereo = a.id
		if SceltaVolo.livrea != &"" and not hangar.livree.has(a.id) and a.livree.any(func(l: Dictionary) -> bool: return StringName(l["id"]) == SceltaVolo.livrea):
			hangar.vesti(SceltaVolo.livrea)
		SceltaVolo.livrea = _livrea_di(a)
	casa.aggiorna(nome)
	var nessuna: Array[Dictionary] = []
	vista.mostra(nome, a.livree if a != null else nessuna, _livrea_di(a), hangar.elenco.size())
	if cartoncino != null:
		cartoncino.free()
		cartoncino = null
		_crea_cartoncino()
	impagina()


func _vernice(id: StringName) -> void:
	hangar.vesti(id)
	SceltaVolo.livrea = id
	var a: AereoHangar = hangar.aereo
	vista.mostra(a.scheda.nome, a.livree, id, hangar.elenco.size())


func _carico() -> void:
	SceltaVolo.prossimo_carico()
	impagina()


func _apri_dati() -> void:
	if cartoncino != null:
		_chiudi_dati()
	elif hangar.aereo != null:
		_crea_cartoncino()
		impagina()


func _crea_cartoncino() -> void:
	vista.scheda_aperta = true
	cartoncino = PannelloMenu.new(hangar.aereo.scheda.nome, _righe_dati)
	cartoncino.name = "Dati"
	cartoncino.chiuso.connect(func() -> void:
		_chiudi_dati()
		KitMenu.fuoco(vista.tasto_dati))
	vista.add_child(cartoncino)


func _chiudi_dati() -> void:
	if cartoncino == null:
		return
	vista.remove_child(cartoncino)
	cartoncino.queue_free()
	cartoncino = null
	vista.scheda_aperta = false
	impagina()


## fa partire il volo scelto
func vola() -> void:
	if not hangar.elenco.is_empty():
		SceltaVolo.aereo = hangar.elenco[hangar.voluto]
		var s: SchedaMezzo = CatalogoHangar.scheda(SceltaVolo.aereo)
		if hangar.aereo == null or hangar.aereo.id != SceltaVolo.aereo:
			var v: Array = s.grezza.get("livree", [])
			var prima: StringName = &"" if v.is_empty() else StringName(v[0]["id"] if v[0] is Dictionary else v[0])
			SceltaVolo.livrea = hangar.livree.get(SceltaVolo.aereo, prima)
	else:
		SceltaVolo.aereo = &""
		SceltaVolo.livrea = &""
	SceltaVolo.scegli(SceltaVolo.modalita)
	chiede.emit(&"gioca", SceltaVolo.richiesta())


# ---------------------------------------------------------------- contenuto dei cartoncini

func _righe_volo(c: VBoxContainer, p: float) -> void:
	var missione: Dictionary = SceltaVolo.dati_missione(SceltaVolo.missione_campagna)
	if KitMenu.area(get_viewport()).size.y / p < BASSO:      # su un telefono di lato i cinque voli si vedono tutti senza scorrere
		c.add_theme_constant_override("separation", int(4.0 * p))
		p *= 0.86
	for m: StringName in SceltaVolo.MODALITA:
		var spiega: String = str(missione["nome"]) if m == &"campagna" else Traduzioni.t(SceltaVolo.spiega(m))
		c.add_child(RigheMenu.voce(Traduzioni.t(SceltaVolo.NOMI_MODALITA[m]), spiega, SceltaVolo.modalita == m, func() -> void: _scegli_volo(m), p))


## un volo libero è già scelto così; in campagna manca la missione, e si va alla carta
func _scegli_volo(modalita: StringName) -> void:
	SceltaVolo.scegli(modalita)
	_scrivi_casa()
	KitMenu.suono(&"conferma")
	chiudi_sopra()
	if modalita == &"campagna":
		apri_voce(&"campagna")


func _scrivi_casa() -> void:
	if hangar.aereo == null:
		casa.aggiorna("")
		return
	var si_vola: SchedaMezzo = CatalogoHangar.scheda(SceltaVolo.aereo_libero(hangar.aereo.id))
	casa.aggiorna(si_vola.nome if si_vola != null else hangar.aereo.scheda.nome)


## il libretto del pilota, poi le due scelte che riguardano chi vola
func _righe_pilota(c: VBoxContainer, p: float) -> void:
	var pilota: Dictionary = Archivio.pilota()
	var medaglie: PackedStringArray = []
	for id: String in pilota["medaglie"]:
		medaglie.append(Traduzioni.t(RegoleCarriera.NOMI_MEDAGLIA.get(id, id)))
	var completate: int = SceltaVolo.campagna().filter(func(id: StringName) -> bool: return Archivio.missione(id)["riuscite"] > 0).size()
	c.add_child(RigheMenu.titoletto(Traduzioni.t("PILOT RECORD"), p))
	if not str(pilota["nominativo"]).is_empty():
		c.add_child(RigheMenu.testo(pilota["nominativo"], p, 16.0, TemaUI.AMBRA))
	c.add_child(RigheMenu.dato(Traduzioni.t("Rank"), Traduzioni.t(pilota["grado_nome"]), p))
	c.add_child(RigheMenu.dato(Traduzioni.t("Flights"), str(int(pilota["voli"])), p))
	c.add_child(RigheMenu.dato(Traduzioni.t("Missions completed"), str(completate), p))
	c.add_child(RigheMenu.dato(Traduzioni.t("Enemies down"), str(int(pilota["vittorie"])), p))
	c.add_child(RigheMenu.dato(Traduzioni.t("MEDALS"), "\n".join(medaglie) if not medaglie.is_empty() else "—", p))
	c.add_child(RigheMenu.voce(Traduzioni.t("LEADERBOARD"), Traduzioni.t("Career points of the pilots on tornil.it"), false, func() -> void:
		chiudi_sopra()
		apri_voce(&"classifica"), p))
	_righe_squadriglia(c, p)
	c.add_child(RigheMenu.gruppo(Traduzioni.t("DIFFICULTY"),
		[[Traduzioni.t("Easy"), "facile"], [Traduzioni.t("Medium"), "medio"], [Traduzioni.t("Hard"), "difficile"]],
		Impostazioni.leggi("gioco/difficolta"), func(v: String) -> void: Impostazioni.scrivi("gioco/difficolta", v), p))
	c.add_child(RigheMenu.gruppo(Traduzioni.t("FLIGHT MODEL"),
		[[Traduzioni.t("Arcade"), "arcade"], [Traduzioni.t("Realistic"), "realistica"]],
		Impostazioni.leggi("volo/profilo"), func(v: String) -> void: Impostazioni.scrivi("volo/profilo", v), p))


## i compagni che volano con lui, da una parte e dall'altra, e quelli che non sono tornati
func _righe_squadriglia(c: VBoxContainer, p: float) -> void:
	var caduti: Array = []
	for parte: String in ["usa", Compagni.GIAPPONE]:
		var tutti: Dictionary = Archivio.squadriglia(parte)
		caduti.append_array(tutti["caduti"])
		if (tutti["vivi"] as Array).is_empty():
			continue
		c.add_child(RigheMenu.titoletto(Traduzioni.t("YOUR SQUADRON") if parte == "usa" else "%s · %s" % [Traduzioni.t("YOUR SQUADRON"), Traduzioni.t("JAPANESE SIDE")], p))
		for chi: Dictionary in tutti["vivi"]:
			c.add_child(RigheMenu.compagno(chi, p, true))
	if not caduti.is_empty():
		c.add_child(RigheMenu.titoletto(Traduzioni.t("IN MEMORIAM"), p))
		for chi: Dictionary in caduti:
			c.add_child(RigheMenu.compagno(chi, p))


func _righe_dati(c: VBoxContainer, p: float) -> void:
	var a: AereoHangar = hangar.aereo
	if a == null:
		return
	var d: Dictionary = CatalogoHangar.dati(a.id)
	if d.has("vel_max_kmh"):
		c.add_child(RigheMenu.dato(Traduzioni.t("Top speed"), Traduzioni.t("{} km/h", [roundi(d["vel_max_kmh"])]), p))
	var armi: PackedStringArray = []
	for v: Variant in d.get("armi", []):
		if v is Dictionary:
			var arma: Dictionary = v
			var nome: String = str(arma.get("nome", arma.get("arma", arma.get("id", ""))))
			armi.append("%d × %s" % [int(arma.get("quante", arma.get("n", 1))), nome])
		else:
			armi.append(str(v))
	if not armi.is_empty():
		c.add_child(RigheMenu.dato(Traduzioni.t("Guns"), "\n".join(armi), p))
	var periodo: String = str(d.get("periodo", ""))
	if periodo.is_empty() and not a.scheda.dal.is_empty():
		periodo = a.scheda.dal.left(4) + ("" if a.scheda.al.is_empty() else " – " + a.scheda.al.left(4))
	if not periodo.is_empty():
		c.add_child(RigheMenu.dato(Traduzioni.t("In service"), periodo, p))
	c.add_child(RigheMenu.dato(Traduzioni.t("Wingspan"), Traduzioni.t("{} m", ["%.2f" % a.scheda.misure.x]), p))
	c.add_child(RigheMenu.dato(Traduzioni.t("Length"), Traduzioni.t("{} m", ["%.2f" % a.scheda.misure.z]), p))
