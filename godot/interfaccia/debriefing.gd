class_name SchermataDebriefing
extends SchermataPalco
## Il debriefing: esito, stelle che entrano una a una, conteggi, ciò che la carriera ha dato, il capo che commenta;
## RIPROVA, PROSSIMA (solo se si è vinto) e MENU.
## Che cosa legge dalla partita: esito, secondi(), giocatore.tipo e giocatore.vivo; e
##   resoconto() -> Dictionary = {"stelle": [bool, bool, bool], "abbattuti", "bombardieri", "terra", "navi", "portaerei",
##                            "colpi_a_segno", "sganciate", "a_bersaglio", "volte_abbattuto", "obiettivi_dinamici", "gregari_persi"}   (tutto facoltativo)
## Le condizioni delle stelle le giudica il motore, che conosce la missione: qui si mostrano e basta.

const RITARDO_STELLE: float = 0.45

var rapporto: Dictionary = {}      ## ciò che ha detto Archivio.fine_missione
var vinta: bool = false
var tasto_riprova: Button = KitMenu.pulsante("targa")
var tasto_avanti: Button = KitMenu.pulsante("via")
var tasto_menu: Button = KitMenu.pulsante("targa")
var righe_stelle: Array[Control] = []

var _letto: bool = false
var _abbandono: bool = false
var _abbattuto: bool = false
var _secondi: float = 0.0
var _resoconto: Dictionary = {}
var _prossima: StringName = &""
var _cima: VBoxContainer = VBoxContainer.new()     # esito e stelle
var _colonna: VBoxContainer = VBoxContainer.new()  # di lato: cima e cartoncino
var _titolo: Label = KitMenu.etichetta()
var _sotto: Label = KitMenu.etichetta()
var _frase_detta: Label = null
var _stelle_entrate: bool = false
var _corpo: float = 1.0
var _basso: bool = false    # il telefono di lato: nel cartoncino ci stanno poche righe


func _costruisci() -> void:
	_ui.add_child(_cima)
	_ui.add_child(_colonna)
	for c: Control in [_cima, _colonna]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titolo.name = "Esito"
	_sotto.name = "Sotto"
	_testa.add_child(_tacche)
	_testa.add_child(tasto_salta)
	for v: Array in [[tasto_menu, "Menu"], [tasto_riprova, "Riprova"], [tasto_avanti, "Avanti"]]:
		(v[0] as Button).name = v[1]
		_ui.add_child(v[0])
	tasto_menu.pressed.connect(indietro)
	tasto_riprova.pressed.connect(func() -> void: chiede.emit(&"riprova", {}))
	tasto_avanti.pressed.connect(func() -> void:
		SceltaVolo.scegli(&"campagna", _prossima)   # tornando al menu si è già sulla missione giusta
		chiede.emit(&"gioca", {"missione": String(_prossima), "difficolta": Impostazioni.leggi("gioco/difficolta")}))


## il volo è finito: si conta nella carriera una volta sola, poi si mostra
func imposta_esito(p: Partita) -> void:
	if _letto:
		return
	_letto = true
	_resoconto = p.resoconto()
	vinta = p.esito == &"vittoria"
	_abbandono = p.esito == &"abbandono"
	_abbattuto = p.giocatore != null and not p.giocatore.vivo
	_secondi = p.secondi()
	var id: String = id_missione()
	var dati: Dictionary = {"missione": id, "vinta": vinta, "finito": not _abbandono, "secondi": _secondi, "partita": p,
		"difficile": str(missione.get("difficolta", Impostazioni.leggi("gioco/difficolta"))) == "difficile",
		"volte_abbattuto": 1 if _abbattuto else 0}
	if p.giocatore != null:
		dati["aereo"] = String(p.giocatore.tipo)
	if vinta:   # nelle missioni vincere è riuscire l'obiettivo della prima stella: vale anche se la partita non dice le stelle
		dati["stelle"] = [true, false, false]
	dati.merge(_resoconto, true)
	rapporto = Archivio.fine_missione(dati)
	_prossima = SceltaVolo.dopo(StringName(id)) if vinta else &""
	if _abbandono:
		palco.metti(PILOTI.get("usa"))
	else:
		var parte: String = "vittoria" if vinta else "sconfitta"
		var chiave: String = "%s.debriefing.%s" % [id, parte]
		# le battute di op3-m1 sono nate prima della chiave «debriefing»: si chiamano <id>_vittoria
		recita([Campagna.battuta(StringName(chiave)), StringName("%s_%s" % [id, parte])], chiave)
	_tacche.quante = frasi.size()
	_tacche.fatte = 1 if parlando else 0
	impagina()
	KitMenu.fuoco(_principale())


func _principale() -> Button:
	if vinta:
		return tasto_avanti if _prossima != &"" else tasto_menu
	return tasto_riprova


func _aggiorna_testi() -> void:
	if parlando and is_instance_valid(_frase_detta) and _frase_detta.is_inside_tree():
		_frase_detta.text = frasi[frase_ora]
		return
	_riempi_carta()


func _riempi_carta() -> void:
	var c: VBoxContainer = _colonna_nuova()
	_testa.visible = parlando
	_frase_detta = null
	if not _letto:
		return
	c.add_child(_conteggi())
	if parlando:
		_frase_detta = _sottotitolo(15.0 * _corpo)
		c.add_child(_frase_detta)
		if not _basso:   # dove c'è posto la frase sta sopra i numeri
			c.move_child(_frase_detta, 0)
	for riga: String in _premi():
		c.add_child(RigheMenu.testo(riga, _p, 14.0 * _corpo, TemaUI.AMBRA))
	if int(rapporto.get("punti", 0)) > 0:
		var totale: HBoxContainer = HBoxContainer.new()
		totale.add_child(RigheMenu.titoletto(Traduzioni.t("SCORE"), _p))
		var quanti: Label = KitMenu.etichetta(str(int(rapporto["punti"])), TemaUI.AMBRA)
		KitMenu.carattere(quanti, TemaUI.titoli(), 24.0 * _corpo * _p)
		totale.add_child(quanti)
		c.add_child(totale)
		for r: Array in rapporto["righe"]:
			c.add_child(RigheMenu.dato(Traduzioni.t(r[0], r[1]), "+%d" % r[2], _p))
	if not parlando and not frasi.is_empty():
		c.add_child(RigheMenu.titoletto(Traduzioni.t("DEBRIEFING"), _p))
		var intero: Label = RigheMenu.testo(" ".join(frasi), _p, 14.0 * _corpo, TemaUI.CREMA)
		intero.name = "Testo"
		c.add_child(intero)


## i numeri del volo, a riquadri: solo quelli che la partita conosce (il tempo c'è sempre). Chi ha portato bombe o siluri legge
## prima quanti sono andati a segno; gli zeri del duello aereo non gli dicono niente e non ci sono
func _conteggi() -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Conteggi"
	h.add_theme_constant_override("separation", int(6.0 * _p))
	var voci: Array[Array] = []
	var sganciate: int = int(_resoconto.get("sganciate", 0))
	if sganciate > 0:
		voci.append(["ON TARGET", "%d / %d" % [int(_resoconto.get("a_bersaglio", 0)), sganciate]])
	if int(_resoconto.get("abbattuti", -1)) >= int(sganciate > 0):
		voci.append(["Enemies down", str(int(_resoconto["abbattuti"]))])
	if int(_resoconto.get("navi", 0)) > 0:
		voci.append(["SHIPS SUNK", str(int(_resoconto["navi"]))])
	if int(_resoconto.get("colpi_a_segno", -1)) >= int(sganciate > 0):
		voci.append(["HITS", str(int(_resoconto["colpi_a_segno"]))])
	var s: int = roundi(_secondi)
	voci.append(["TIME", "%d:%02d" % [s / 60, s % 60]])
	for v: Array in voci:
		var pila: VBoxContainer = VBoxContainer.new()
		pila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pila.add_theme_constant_override("separation", 0)
		var numero: Label = KitMenu.etichetta(v[1])
		KitMenu.carattere(numero, TemaUI.titoli(), 26.0 * _corpo * _p)
		var nome: Label = RigheMenu.testo(Traduzioni.t(v[0]).to_upper(), _p, 11.0 * _corpo)
		for l: Label in [numero, nome]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pila.add_child(l)
		h.add_child(pila)
	return h


func _premi() -> PackedStringArray:
	var r: PackedStringArray = []
	if rapporto.get("record", false) and Archivio.missione(id_missione())["riuscite"] > 1:
		r.append(Traduzioni.t("NEW BEST TIME"))
	if int(rapporto.get("promozione", -1)) >= 0:
		r.append(Traduzioni.t("Promoted to {}.", [RegoleCarriera.NOMI_GRADO[rapporto["promozione"]]]))
	for m: String in rapporto.get("medaglie", []):
		r.append(Traduzioni.t("Medal: {}.", [RegoleCarriera.NOMI_MEDAGLIA[m]]))
	for a: String in rapporto.get("aerei", []):
		var s: SchedaMezzo = CatalogoHangar.scheda(StringName(a))
		r.append(Traduzioni.t("{}: unlocked", [s.nome if s != null else a.to_upper()]))
	return r


func _riempi_cima(largo: float) -> void:
	var piedi: bool = not _colonna.visible
	for n: Node in _cima.get_children():
		_cima.remove_child(n)
		if n != _titolo and n != _sotto:
			n.queue_free()
	righe_stelle.clear()
	_cima.add_theme_constant_override("separation", int(3.0 * _p))
	_cima.add_child(_titolo)
	_cima.add_child(_sotto)
	if not _letto:
		return
	var id: String = id_missione()
	var scritta: String = "MISSION COMPLETE" if vinta else ("MISSION ABORTED" if _abbandono else "MISSION FAILED")
	var colore: Color = TemaUI.AMBRA if vinta else (TemaUI.SPENTO if _abbandono else TemaUI.ROSSO)
	_titolo_adatto(_titolo, Traduzioni.t(scritta), 30.0 * _corpo, largo)
	_titolo.add_theme_color_override("font_color", colore)
	var fine: String = TestiMissione.testo("%s.fine.%s" % [id, "vittoria" if vinta else ("abbattuto" if _abbattuto else "sconfitta")])
	_sotto.text = TestiMissione.testo(id + ".titolo") if _abbandono or fine.is_empty() else fine
	KitMenu.carattere(_sotto, TemaUI.testo(), 14.0 * _corpo * _p)
	for l: Label in [_titolo, _sotto]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if piedi else HORIZONTAL_ALIGNMENT_LEFT
		l.add_theme_color_override("font_outline_color", Color(TemaUI.NOTTE, 0.85))
		l.add_theme_constant_override("outline_size", int(4.0 * _p))
	var prese: Array = rapporto.get("stelle", [0, 0, 0]) if vinta else [0, 0, 0]
	var stelle: Array = missione.get("stelle", [])
	for i: int in stelle.size():
		var testo: String = TestiMissione.testo(str((stelle[i] as Dictionary).get("testo", "")))
		if testo.is_empty():
			continue
		var riga: HBoxContainer = StellaUI.riga(testo, i < prese.size() and int(prese[i]) > 0, 13.0 * _corpo, _p)
		riga.name = "Stella%d" % (i + 1)
		(riga.get_child(1) as Label).add_theme_constant_override("outline_size", int(4.0 * _p))
		(riga.get_child(1) as Label).add_theme_color_override("font_outline_color", Color(TemaUI.NOTTE, 0.85))
		_cima.add_child(riga)
		righe_stelle.append(riga)


## le stelle entrano una a una, col loro suono; una volta sola
func _entrano_le_stelle() -> void:
	if _stelle_entrate or righe_stelle.is_empty():
		return
	_stelle_entrate = true
	for i: int in righe_stelle.size():
		var riga: Control = righe_stelle[i]
		var stella: StellaUI = riga.get_child(0) as StellaUI
		riga.modulate.a = 0.0
		var t: Tween = riga.create_tween()
		t.tween_interval(0.5 + RITARDO_STELLE * i)
		if stella.piena:
			t.tween_callback(KitMenu.suono.bind(&"conferma"))
		t.tween_property(riga, "modulate:a", 1.0, 0.2)
		stella.pivot_offset = stella.custom_minimum_size * 0.5
		t.parallel().tween_property(stella, "scale", Vector2.ONE, 0.3).from(Vector2(2.4, 2.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func impagina() -> void:
	if not is_inside_tree():
		return
	var v: Viewport = get_viewport()
	_p = KitMenu.punto(v)
	_ui.theme.default_font_size = int(16.0 * _p)
	var area: Rect2 = KitMenu.area(v)
	var schermo: Vector2 = v.get_visible_rect().size
	var piedi: bool = _in_piedi(area)
	_corpo = _grande(area)
	_basso = not piedi and area.size.y / _p < 600.0
	var spazio: float = 8.0 * _p
	_vesti_carta()
	_vesti_tasto(tasto_salta, Traduzioni.t("SKIP"), 15.0, Vector2(100.0, 44.0) * _p)
	var largo: float = minf(area.size.x, 620.0 * _p) if piedi else minf(area.size.x * 0.50, 560.0 * _p)
	var x: float = area.get_center().x - largo * 0.5 if piedi else area.position.x
	# i tasti: il principale a destra, sotto il pollice; di lato stanno sotto il volto
	var principale: Button = _principale()
	var tasti: Array[Button] = [tasto_menu, tasto_riprova]
	if _prossima != &"":
		tasti.append(tasto_avanti)
	tasti.erase(principale)
	tasti.append(principale)
	tasto_avanti.visible = _letto and _prossima != &""
	tasto_menu.visible = _letto
	tasto_riprova.visible = _letto
	var alto: float = 62.0 * _p
	var fila_x: float = x
	var fila: float = largo
	if not piedi:
		fila = minf(area.end.x - (x + largo) - 2.0 * spazio, 480.0 * _p)
		fila_x = area.end.x - fila
	var peso: float = 1.5     # il principale è più largo degli altri
	var unita: float = (fila - spazio * (tasti.size() - 1)) / (tasti.size() - 1 + peso)
	var avanti: float = fila_x
	var nomi: Dictionary = {tasto_menu: "MAIN MENU", tasto_riprova: "RETRY", tasto_avanti: "NEXT MISSION"}
	for b: Button in tasti:
		b.set_meta(&"genere", "via" if b == principale else "targa")
		var w: float = unita * (peso if b == principale else 1.0)
		_vesti_tasto(b, Traduzioni.t(nomi[b]), 21.0 if b == principale else 16.0, Vector2(w, alto))
		if b != principale:   # stanno anche sopra il giubbotto chiaro: fondo quasi pieno
			var fondo: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			fondo.bg_color.a = 0.92
			b.add_theme_stylebox_override("normal", fondo)
		b.position = Vector2(avanti, area.end.y - alto)
		avanti += w + spazio
	_alto = 0.0
	for n: Control in [_cima, _posto]:
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
	_colonna.visible = not piedi
	_colonna.add_theme_constant_override("separation", int(10.0 * _p))
	_posto.visible = _letto
	if piedi:
		_ui.add_child(_cima)
		_ui.add_child(_posto)
		_riempi_cima(largo)
		_posa(_cima, Rect2(x, area.position.y, largo, 0.0))
		var su: float = maxf(schermo.y * MENTO, area.position.y)
		_posa(_posto, Rect2(x, su, largo, area.end.y - alto - spazio * 1.5 - su))
	else:
		_colonna.add_child(_cima)
		_colonna.add_child(_posto)
		_riempi_cima(largo)
		_posto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_posa(_colonna, Rect2(area.position, Vector2(largo, area.size.y)))
	_riempi_carta()
