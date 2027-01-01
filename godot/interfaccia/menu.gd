class_name MenuPrincipale
extends Node
## La prima schermata è l'hangar. Questo nodo tiene la scena 3D, le due pagine (casa e hangar), i cartoncini sopra
## (scelta del volo, pilota, dati, impostazioni, account) e fa partire il volo: riempie SceltaVolo e chiede «gioca».

signal chiede(azione: StringName, dati: Dictionary)   ## lo ascolta Principale (avvio/principale.gd)

## `interfaccia/hangar.tscn` è questa stessa scena aperta già sull'aereo e le vernici
@export var apre_hangar: bool = false

const SCENA_HANGAR: String = "res://interfaccia/hangar/hangar.tscn"
const AVVIAMENTO: float = 0.95     ## secondi fra VOLA e il cambio di schermata: il motore prende e la camera va sull'elica
const SCENA_IMPOSTAZIONI: String = "res://interfaccia/impostazioni/impostazioni.tscn"

## l'account è di un'altra area: la voce compare solo se la sua scena c'è
static var scena_conto: String = "res://interfaccia/conto/conto.tscn"
static var _studio: bool = false   ## il sito ha già detto che chi gioca è l'amministratore
## l'apertura si vede una volta sola: tornando da un volo si è subito nell'hangar
static var _gia_aperto: bool = false

var hangar: HangarScena
var casa: PaginaCasa
var vista: PaginaHangar
var pagina: StringName = &"casa"
var sopra: Control = null          ## ciò che è aperto sopra la pagina, o nessuno
var cartoncino: PannelloMenu = null  ## i dati dell'aereo, nell'hangar
var officina: PannelloMenu = null    ## l'officina del pilota, nell'hangar

var lampo: Riflesso = Lama.new()                 ## la lama d'ambra che passa quando si cambia schermata
var bagliore: ColorRect = ColorRect.new()        ## il lampo pieno di VOLA
var _ui: Control = Control.new()
var _velo: ColorRect = ColorRect.new()
var _ritorno: Control = null       # chi aveva il fuoco prima di aprire sopra
var _povero_di_prima: bool = false
var _in_partenza: bool = false     # il motore sta partendo: si aspetta solo di uscire


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Traduzioni.prepara()
	FineVolo.recupera()      # il volo che la volta scorsa è rimasto a metà (gioco chiuso in volo)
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
	casa = PaginaCasa.new()
	casa.voce.connect(apri_voce)
	casa.vola.connect(vola)
	casa.trascina.connect(hangar.trascina)
	casa.tocca_aereo.connect(_tocca_aereo)
	hangar.arrivato.connect(func() -> void:
		if pagina == &"hangar" and hangar.prova_motore(1.3):
			VitaHangar.rombo(self, 1.3, -6.0))
	_ui.add_child(casa)
	vista = PaginaHangar.new()
	vista.visible = false
	vista.indietro.connect(torna_casa)
	vista.cambia.connect(hangar.cambia)
	vista.vernice.connect(_vernice)
	vista.carico.connect(_carico)
	vista.dati.connect(_apri_dati)
	vista.officina.connect(_apri_officina)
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
	lampo.set_anchors_preset(Control.PRESET_FULL_RECT)
	strato.add_child(lampo)
	bagliore.name = "Bagliore"
	bagliore.color = Color(1.0, 0.93, 0.76, 0.0)
	bagliore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bagliore.set_anchors_preset(Control.PRESET_FULL_RECT)
	bagliore.visible = false
	strato.add_child(bagliore)
	SceltaVolo.scegli(SceltaVolo.modalita)
	var da_proporre: StringName = SceltaVolo.all_apertura()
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
	var suo: int = hangar.elenco.find(da_proporre)
	if suo >= 0 and suo != hangar.voluto:            # la battaglia in primo piano ha il suo aereo (nel browser può arrivare dopo)
		hangar.cambia(suo - hangar.voluto)
	_aereo_cambiato()
	KitMenu.fuoco(casa.tasto_vola)
	if not _gia_aperto and not apre_hangar:
		hangar.apertura()
		if hangar.prova_motore(2.8):                       # la prima cosa che si vede e si sente: il motore che prende
			VitaHangar.rombo(self, 2.8)
	casa.entra(0.0 if _gia_aperto else 0.45)
	_cerca_studio()


## la matita della Regia: sul sito la vede chiunque sia entrato col suo account (dal 29/12: si vede e si clicca).
## Sul link pubblico /p/… non c'è: lì la pagina non si apre. `_studio` (l'amministratore) serve solo alle misure
func _cerca_studio() -> void:
	var conto: ServizioConto = Archivio.conto()
	if conto is ServizioTornil and (conto as ServizioTornil).chiamate.ha_regia():
		casa.mostra_studio()
		impagina()
		SceneSalvate.aggiorna((conto as ServizioTornil).chiamate)     # le scene salvate nella Regia: si chiede senza far aspettare
		_aggiorna_missioni((conto as ServizioTornil).chiamate)
	if not _studio and conto is ServizioTornil:
		_studio = await (conto as ServizioTornil).chiamate.ha_studio()
	if _studio and is_inside_tree():
		PaginaWeb.permetti_misure()
	_gia_aperto = true
	if apre_hangar:
		apri_hangar()
		hangar.vai_vicino(true, true)


## anche le missioni nuove si chiedono senza far aspettare: se arrivano a Campagna già aperta, il tasto «Nuove» compare lì
func _aggiorna_missioni(chiamate: ChiamateTornil) -> void:
	await MissioniSalvate.aggiorna(chiamate)
	if sopra is SchermoCampagna:
		(sopra as SchermoCampagna).impagina(true)


func _exit_tree() -> void:
	OS.low_processor_usage_mode = _povero_di_prima


func _profilo() -> void:
	var p: ProfiloGrafico = Impostazioni.profilo_grafico()
	ScenaVolo.applica_profilo(get_viewport(), p)
	hangar.imposta_profilo(p)
	# sui telefoni, a menu fermo, lo schermo si ridisegna solo se cambia qualcosa
	OS.low_processor_usage_mode = hangar.leggera
	casa.leggera = hangar.leggera


## figure delle carte, frecce e scintille si muovono con la sala: quando lei dorme, lo schermo non si ridisegna
func _process(_dt: float) -> void:
	casa.veglia(hangar.visible and hangar.in_moto())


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
	var grande: float = KitMenu.punto_scena(v)
	casa.impagina(area, grande)
	vista.impagina(area, grande)
	var largo: Rect2 = casa.riquadro
	if sopra is PannelloMenu:
		var in_piedi: bool = area.size.x < area.size.y
		(sopra as PannelloMenu).impagina(_rett_pannello(area, p), p, PannelloMenu.Dove.GIU if in_piedi else PannelloMenu.Dove.CENTRO)
		largo = _accanto(area)
	if cartoncino != null:
		cartoncino.impagina(vista.rett_scheda, p, PannelloMenu.Dove.GIU if area.size.x < area.size.y else PannelloMenu.Dove.SU)
	if officina != null:
		officina.impagina(vista.rett_officina, p, PannelloMenu.Dove.GIU if area.size.x < area.size.y else PannelloMenu.Dove.SU)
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

## il tocco sull'aereo: il motore si avvia, l'elica gira, la camera trema
func _tocca_aereo() -> void:
	if sopra == null and hangar.prova_motore():
		VitaHangar.rombo(self, hangar.motore_fino)


func apri_hangar() -> void:
	lampo.passa(0.55, 1.0, true)
	pagina = &"hangar"
	casa.visible = false
	vista.visible = true
	hangar.vai_vicino(true)
	impagina()
	KitMenu.fuoco(vista.successivo if vista.successivo.visible else vista.tasto_vola)


func torna_casa() -> void:
	lampo.passa(0.55, -1.0, true)
	_chiudi_officina()
	_chiudi_dati()
	pagina = &"casa"
	vista.visible = false
	casa.visible = true
	hangar.vai_vicino(false)
	impagina()
	casa.entra()
	KitMenu.fuoco(casa.tasti[&"hangar"])


func apri_voce(quale: StringName) -> void:
	match quale:
		&"hangar":
			apri_hangar()
		&"scuola":                                  # un tocco e si è in volo: chi impara non deve scegliere niente
			SceltaVolo.scegli(&"scuola")
			_scrivi_casa()
			vola()
		&"volo":
			var battaglie: SchermoBattaglie = SchermoBattaglie.new()
			battaglie.scelta.connect(_scegli_volo)
			_apri(battaglie, quale)
			battaglie.entra()
		&"campagna":
			var campagna: SchermoCampagna = SchermoCampagna.new()
			campagna.vola.connect(vola)
			campagna.missione_scelta.connect(_scrivi_casa)
			campagna.nuove.connect(func() -> void:
				chiudi_sopra()
				apri_voce(&"nuove"))
			_apri(campagna, quale)
		&"nuove":
			var nuove: SchermoStudio = SchermoStudio.new()
			nuove.scelta.connect(func(documento: String) -> void: chiede.emit(&"mia", {"testo": documento}))
			_apri(nuove, &"pilota")
		&"pilota":
			_apri(PannelloMenu.new("PILOT", _righe_pilota), quale)
		&"classifica":
			var classifica: SchermoClassifica = SchermoClassifica.new()
			classifica.accedi.connect(func() -> void:
				chiudi_sopra()
				apri_voce(&"account"))
			_apri(classifica, &"pilota")
		&"impostazioni":
			var s: Control = (load(SCENA_IMPOSTAZIONI) as PackedScene).instantiate() as Control
			_apri(s, quale)
		&"esci":
			PaginaWeb.esci()
		&"intero":
			PaginaWeb.schermo_intero(not PaginaWeb.a_schermo_intero())
		&"studio":
			PaginaWeb.apri_studio()
		&"account":
			_apri((load(scena_conto) as PackedScene).instantiate() as Control, &"pilota")


## mette `c` sopra la pagina; intanto la camera va alla ripresa di quel posto (HangarScena.PRESE)
func _apri(c: Control, ripresa: StringName) -> void:
	if sopra != null:
		return
	_ritorno = get_viewport().gui_get_focus_owner()
	sopra = c
	lampo.passa(0.55, 1.0, true)
	for pag: Control in [casa, vista]:
		pag.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_velo.visible = c is PannelloMenu   # le impostazioni hanno il loro
	hangar.riprendi(ripresa)
	casa.visible = false
	_ui.add_child(c)
	if c is SchermoCampagna:        # la carta copre tutto: quando è arrivata, l'hangar sotto non si disegna più
		_sfuma(c, func() -> void: hangar.visible = sopra != c)
	elif c is PannelloMenu:
		var in_piedi: bool = KitMenu.area(get_viewport()).size.aspect() < 1.0
		MosseUI.entra(c, (Vector2(0.0, 60.0) if in_piedi else Vector2(-60.0, 0.0)) * KitMenu.punto(get_viewport()))
	if c is PannelloMenu:
		(c as PannelloMenu).misurato.connect(func() -> void: hangar.imposta_riquadri(_accanto(KitMenu.area(get_viewport())), vista.riquadro))
	for segnale: StringName in [&"chiusa", &"chiuso"]:
		if c.has_signal(segnale):
			c.connect(segnale, chiudi_sopra)
	hangar.comandi_attivi = false
	impagina()
	if c is PannelloMenu:
		(c as PannelloMenu).primo_fuoco()


## compare in dissolvenza; `poi` quando è tutta lì (subito, senza movimento)
static func _sfuma(c: Control, poi: Callable) -> void:
	if not MosseUI.vive():
		poi.call()
		return
	c.modulate.a = 0.0
	var t: Tween = c.create_tween()
	t.tween_property(c, ^"modulate:a", 1.0, 0.4).set_delay(0.12)
	t.tween_callback(poi)


func chiudi_sopra() -> void:
	if sopra == null:
		return
	lampo.passa(0.55, -1.0, true)
	var alla_campagna: bool = sopra is SchermoStudio      # le missioni nuove stanno dentro la Campagna: si torna lì
	_ui.remove_child(sopra)
	sopra.queue_free()
	sopra = null
	_velo.visible = false
	hangar.visible = true
	hangar.riprendi(&"casa")
	casa.visible = pagina == &"casa"
	if casa.visible:
		casa.entra()
	for pag: Control in [casa, vista]:
		pag.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	hangar.comandi_attivi = true
	impagina()
	if is_instance_valid(_ritorno) and _ritorno.is_visible_in_tree():
		KitMenu.fuoco(_ritorno)
	else:
		KitMenu.fuoco(casa.tasto_vola if pagina == &"casa" else vista.tasto_vola)
	if alla_campagna:
		apri_voce(&"campagna")


## «indietro» (Esc, B): chiude ciò che sta sopra, poi torna alla prima schermata
func indietro() -> void:
	if sopra != null:
		chiudi_sopra()
	elif officina != null:
		_chiudi_officina()
		KitMenu.fuoco(vista.tasto_officina)
	elif cartoncino != null:
		_chiudi_dati()
		KitMenu.fuoco(vista.tasto_dati)
	elif pagina == &"hangar":
		torna_casa()


## qualunque tocco risveglia la scena; il puntatore la muove appena, come se ci si sporgesse
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask == 0:
		var meta: Vector2 = get_viewport().get_visible_rect().size * 0.5
		hangar.guarda_verso(((e as InputEventMouseMotion).position - meta) / meta)
	elif e.is_pressed():
		hangar.sveglia()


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
	vista.bloccato = a != null and not SceltaVolo.si_puo_volare(a.id)
	vista.mostra(nome, a.livree if a != null else nessuna, _livrea_di(a), hangar.elenco.size())
	_vesti_scritte()
	if officina != null:
		officina.aggiorna()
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


## le scritte dell'officina sull'aereo in mostra; col pannello aperto il pilota siede in cabina e si vede il casco
func _vesti_scritte() -> void:
	if hangar.aereo != null:
		var id: String = String(hangar.aereo.id)
		hangar.aereo.personalizza(RegoleOfficina.scritte(Archivio.officina(), id), officina != null)
		hangar.sveglia()


func _apri_officina() -> void:
	if officina != null or hangar.aereo == null:
		return
	_chiudi_dati()
	vista.officina_aperta = true
	officina = PannelloMenu.new("WORKSHOP", _righe_officina)
	officina.name = "Officina"
	officina.chiuso.connect(func() -> void:
		_chiudi_officina()
		KitMenu.fuoco(vista.tasto_officina))
	vista.add_child(officina)
	_vesti_scritte()
	impagina()
	officina.primo_fuoco()


func _chiudi_officina() -> void:
	if officina == null:
		return
	vista.remove_child(officina)
	officina.queue_free()
	officina = null
	vista.officina_aperta = false
	_vesti_scritte()
	impagina()


func _righe_officina(c: VBoxContainer, p: float) -> void:
	var a: AereoHangar = hangar.aereo
	if a == null:
		return
	OfficinaRighe.riempi(c, p, String(a.id), a.scheda, func() -> void:
		vista.bloccato = not SceltaVolo.si_puo_volare(a.id)
		vista.mostra(a.scheda.nome, a.livree, _livrea_di(a), hangar.elenco.size())
		if officina != null:
			officina.aggiorna.call_deferred(), _vesti_scritte)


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


## fa partire il volo scelto: la richiesta parte quando il motore ha preso
func vola() -> void:
	if _in_partenza:
		return
	# dall'hangar, in volo libero, con un aereo non ancora proprio: si va a comprarlo
	if pagina == &"hangar" and vista.bloccato and SceltaVolo.modalita != &"campagna":
		_apri_officina()
		return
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
	if not MosseUI.vive() or hangar.aereo == null or not hangar.visible:
		chiede.emit(&"gioca", SceltaVolo.richiesta())
		return
	_in_partenza = true
	KitMenu.suono(&"conferma")
	_lampo_pieno()
	_metti_in_moto()
	await get_tree().create_timer(AVVIAMENTO).timeout
	if not is_inside_tree():
		return
	chiede.emit(&"gioca", SceltaVolo.richiesta())
	# se si rinuncia a scaricare il volo si resta qui: la sala torna com'era, dietro alla schermata che la copre
	await get_tree().create_timer(1.5).timeout
	if is_inside_tree():
		_torna_in_sala()


## VOLA risponde subito: un lampo su tutto lo schermo, poi la camera va sull'elica
func _lampo_pieno() -> void:
	bagliore.visible = true
	var t: Tween = bagliore.create_tween()
	t.tween_property(bagliore, ^"color:a", 0.80, 0.07)
	t.tween_property(bagliore, ^"color:a", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(bagliore.hide)


func _metti_in_moto() -> void:
	casa.esce()
	vista.visible = false
	_chiudi_dati()
	hangar.vai_vicino(false)
	hangar.imposta_riquadri(Rect2(0.04, 0.08, 0.92, 0.84), vista.riquadro)
	hangar.metti_in_moto()
	VitaHangar.rombo(self, AVVIAMENTO, 2.0)


func _torna_in_sala() -> void:
	_in_partenza = false
	hangar.spegni_motore()
	hangar.riprendi(&"casa", 0.0)
	casa.visible = pagina == &"casa"
	vista.visible = pagina == &"hangar"
	hangar.vai_vicino(vista.visible, true)
	casa.entra()
	impagina()
	hangar.dormi()


# ---------------------------------------------------------------- contenuto dei cartoncini

## un volo libero è già scelto così; in campagna manca la missione, e si va alla carta
func _scegli_volo(modalita: StringName) -> void:
	SceltaVolo.scegli(modalita)
	var suo: int = hangar.elenco.find(SceltaVolo.proposta())
	if suo >= 0 and suo != hangar.voluto:
		hangar.cambia(suo - hangar.voluto)
	vista.bloccato = hangar.aereo != null and not SceltaVolo.si_puo_volare(hangar.aereo.id)      # l'aereo prestato lo è solo in quel volo
	_scrivi_casa()
	KitMenu.suono(&"conferma")
	chiudi_sopra()
	if modalita == &"campagna":
		apri_voce(&"campagna")


func _scrivi_casa() -> void:
	SceltaVolo.anticipa()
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
	if ResourceLoader.exists(scena_conto):
		var conto: Button = RigheMenu.voce(Traduzioni.t("ACCOUNT"), str(pilota["nominativo"]), false, func() -> void:
			chiudi_sopra()
			apri_voce(&"account"), p)
		conto.name = "Account"
		c.add_child(conto)
	c.add_child(RigheMenu.titoletto(Traduzioni.t("PILOT RECORD"), p))
	if not str(pilota["nominativo"]).is_empty() and not ResourceLoader.exists(scena_conto):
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
		c.add_child(RigheMenu.dato(Traduzioni.t("Top speed"), Traduzioni.t("{} knots", [roundi(float(d["vel_max_kmh"]) / 1.852)]), p))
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
