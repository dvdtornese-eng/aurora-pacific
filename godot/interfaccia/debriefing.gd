class_name SchermataDebriefing
extends SchermataPalco
## Il debriefing, in quest'ordine: esito, stelle che entrano una a una, tre numeri, la frase del capo (e ciò che la carriera
## ha dato). Il resto — tutto il commento, i punti voce per voce — sta nel foglio che apre DETTAGLI.
## RIPROVA, PROSSIMA (solo se si è vinto) e MENU. Un volo libero (Modi) non ha una prossima: RIVOLA ne prepara un altro.
## Che cosa legge dalla partita: esito, secondi(), giocatore.tipo e giocatore.vivo; e
##   resoconto() -> Dictionary = {"stelle": [bool, bool, bool], "abbattuti", "bombardieri", "terra", "navi", "portaerei",
##                            "colpi_a_segno", "sganciate", "a_bersaglio", "volte_abbattuto", "obiettivi_dinamici", "gregari_persi",
##                            "compagni": [{gruppo, posto, abbattuti, vivo, salvo}]}   (tutto facoltativo)
## Le condizioni delle stelle le giudica il motore, che conosce la missione: qui si mostrano e basta.

const RITARDO_STELLE: float = 0.45
const ATTESA_VIDEO: float = 1.5
const FRONTE: float = 0.225  ## in piedi: da questa altezza in giù comincia il casco (di quanto è alto lo schermo)

var rapporto: Dictionary = {}      ## ciò che ha detto Archivio.fine_missione
var vinta: bool = false
var tasto_riprova: Button = KitMenu.pulsante("targa")
var tasto_avanti: Button = KitMenu.pulsante("via")
var tasto_menu: Button = KitMenu.pulsante("targa")
var tasto_dettagli: Button = KitMenu.pulsante("targa")
var tasto_chiudi: Button = KitMenu.pulsante("targa")
var tasto_video: Button = KitMenu.pulsante("targa")   ## la giocata migliore da condividere: c'è solo nel browser, se la pagina l'ha registrata
var foglio: PanelContainer = PanelContainer.new()   ## i dettagli, sopra tutto
var righe_stelle: Array[Control] = []
var _in_sala: bool = false                           ## si sta guardando il cinegiornale

var _letto: bool = false
var _abbandono: bool = false
var _abbattuto: bool = false
var _secondi: float = 0.0
var _resoconto: Dictionary = {}
var _prossima: StringName = &""
var _libero: bool = false                 ## un volo libero (Modi): niente missione dopo, si rifà
var _infinita: Dictionary = {}            ## battaglia infinita: {punti, grado, episodi, persi}; vuoto = non è quel volo
var _ondate: int = -1                     ## sopravvivenza: quante ne ha vinte; -1 = non è quel volo
var _cima: VBoxContainer = VBoxContainer.new()     # esito e stelle
var _colonna: VBoxContainer = VBoxContainer.new()  # di lato: cima e cartoncino
var _titolo: Label = KitMenu.etichetta()
var _sotto: Label = KitMenu.etichetta()
var _frase_detta: Label = null
var _stelle_entrate: bool = false
var _spunte: Dictionary = {}         ## come sono finiti gli obiettivi: il taccuino nel foglio li porta segnati
var _corpo: float = 1.0
var _foglio_scorri: ScrollContainer = null
var _foglio_dentro: VBoxContainer = VBoxContainer.new()
var _angolo: VBoxContainer = VBoxContainer.new()   # di lato: DETTAGLI e SALTA in alto a destra, il cartoncino resta al testo
var _piedi: bool = false
var _basso: bool = false   # telefono di lato: lo schermo è troppo basso per la testa del cartoncino


func _costruisci() -> void:
	_ui.add_child(_cima)
	_ui.add_child(_colonna)
	for c: Control in [_cima, _colonna]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titolo.name = "Esito"
	_sotto.name = "Sotto"
	tasto_dettagli.name = "Dettagli"
	tasto_dettagli.pressed.connect(mostra_dettagli)
	tasto_video.name = "Video"
	tasto_video.visible = false
	tasto_video.pressed.connect(func() -> void: PaginaWeb.condividi_video("aurora-pacific-" + id_missione()))
	_testa.add_child(tasto_dettagli)
	_testa.add_child(tasto_video)
	_testa.add_child(_tacche)
	_testa.add_child(tasto_salta)
	_angolo.name = "Angolo"
	_angolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_angolo)
	for v: Array in [[tasto_menu, "Menu"], [tasto_riprova, "Riprova"], [tasto_avanti, "Avanti"]]:
		(v[0] as Button).name = v[1]
		_ui.add_child(v[0])
	tasto_menu.pressed.connect(indietro)
	tasto_riprova.pressed.connect(func() -> void: chiede.emit(&"riprova", {}))
	tasto_avanti.pressed.connect(func() -> void:
		if _in_sala:
			return
		await _cinegiornale()
		if not is_inside_tree():
			return
		SceltaVolo.scegli(&"campagna", _prossima)   # tornando al menu si è già sulla missione giusta
		chiede.emit(&"gioca", {"missione": String(_prossima), "difficolta": Impostazioni.leggi("gioco/difficolta")}))
	foglio.name = "Foglio"
	foglio.visible = false
	foglio.add_child(_foglio_dentro)
	_ui.add_child(foglio)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.name = "TestaFoglio"
	_foglio_dentro.add_child(testa)
	tasto_chiudi.name = "Chiudi"
	tasto_chiudi.accessibility_name = "Chiudi"
	tasto_chiudi.pressed.connect(chiudi_dettagli)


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
	if p is Battaglia and (p as Battaglia).storia != null:
		var veri: Dictionary = (p as Battaglia).storia.stati
		for quale: String in veri:
			_spunte[quale] = 1 if veri[quale] == &"riuscito" else (-1 if veri[quale] == &"fallito" else 0)
	var id: String = id_missione()
	_libero = Modi.ha(StringName(id))
	var dati: Dictionary = {"missione": "" if _libero else id, "vinta": vinta, "finito": not _abbandono, "secondi": _secondi, "partita": p,
		"difficile": str(missione.get("difficolta", Impostazioni.leggi("gioco/difficolta"))) == "difficile",
		"volte_abbattuto": 1 if _abbattuto else 0}
	if p.giocatore != null:
		dati["aereo"] = String(p.giocatore.tipo)
	if vinta:   # nelle missioni vincere è riuscire l'obiettivo della prima stella: vale anche se la partita non dice le stelle
		dati["stelle"] = [true, false, false]
	dati.merge(_resoconto, true)
	dati["dati_missione"] = missione
	dati["asso"] = AssiNemici.preso(p)
	rapporto = Archivio.fine_missione(dati)
	if id == "sopravvivenza":
		_conta_le_ondate(p)
	elif id == "atollo":
		_infinita = _resoconto.get("infinita", {"punti": 0, "episodi": 0})
		if rapporto.get("contato", false):
			rapporto["primato"] = Archivio.fine_infinita(_infinita)
	# con la campagna tutta aperta si va avanti anche senza aver vinto (Davide, 22/12: «in modo che posso scegliere tutti i quadri»)
	_prossima = StatoCampagna.dopo(StringName(id)) if vinta or not StatoCampagna.graduale else &""
	if _prossima == StringName(id) or _libero:
		_prossima = &""
	if _abbandono or _libero:                # nessuno racconta un volo che non è mai successo prima: il pilota c'è, e tace
		palco.accogli(missione)
	else:
		var parte: String = "vittoria" if vinta else "sconfitta"
		var chiave: String = "%s.debriefing.%s" % [id, parte]
		# le battute di op3-m1 sono nate prima della chiave «debriefing»: si chiamano <id>_vittoria
		recita([Campagna.battuta(StringName(chiave)), StringName("%s_%s" % [id, parte])], chiave)
	_tacche.quante = frasi.size()
	_tacche.fatte = 1 if parlando else 0
	tasto_video.visible = PaginaWeb.ha_video()
	impagina()
	KitMenu.fuoco(_principale())
	if not tasto_video.visible and PaginaWeb.web:          # la pagina lo sta ancora chiudendo
		await get_tree().create_timer(ATTESA_VIDEO).timeout
		if is_inside_tree() and PaginaWeb.ha_video():
			tasto_video.visible = true
			impagina()


## la sopravvivenza ha i suoi punti e la sua classifica, con le regole del gioco di prima
func _conta_le_ondate(p: Partita) -> void:
	_ondate = ModoSopravvivenza.vinte((p as Battaglia).storia.scattati) if p is Battaglia else 0
	if rapporto.get("contato", false):
		var scelte: Dictionary = missione.get("scelte", {})
		var sfida: String = scelte.get("sfida", "")
		var punti: int = ModoSopravvivenza.punti(_resoconto, _ondate, sfida)
		var primati: Dictionary = Archivio.fine_sopravvivenza({"punti": punti, "onda": _ondate, "aereo": String(p.giocatore.tipo) if p.giocatore != null else "",
			"giorno": scelte.get("giorno", ""), "sfida": sfida})
		rapporto["primato"] = primati["record"]
		rapporto["primato_di_oggi"] = primati["oggi"]
		rapporto["punti_ondate"] = punti


func _principale() -> Button:
	if _libero:
		return tasto_riprova
	if vinta:
		return tasto_avanti if _prossima != &"" else tasto_menu
	return tasto_riprova


## il foglio dei dettagli copre tutto: mentre è aperto il resto non si tocca
func mostra_dettagli() -> void:
	foglio.visible = true
	_dietro(false)
	KitMenu.suono(&"clic")
	KitMenu.fuoco(tasto_chiudi)


func chiudi_dettagli() -> void:
	foglio.visible = false
	_dietro(true)
	KitMenu.fuoco(tasto_dettagli)


func _dietro(si: bool) -> void:
	_cima.visible = si
	_colonna.visible = si and not _piedi
	_angolo.visible = si and _basso and _letto
	_posto.visible = si and _letto
	tasto_menu.visible = si and _letto
	tasto_riprova.visible = si and _letto
	tasto_avanti.visible = si and _letto and _prossima != &""


## sopra c'è il foglio: Options non deve far partire niente di coperto
func _tasto_di_start() -> Button:
	return null if foglio.visible else _principale()


## col foglio dei dettagli aperto si scorre quello
func _da_scorrere() -> ScrollContainer:
	return _foglio_scorri if foglio.visible else _scorri


## Esc o «indietro» del controller chiude prima il foglio
func indietro() -> void:
	if foglio.visible:
		chiudi_dettagli()
		return
	if _in_sala:
		return                  # il cinegiornale si salta con un tocco: chi l'ha aperto sta già aspettando di andare avanti
	await _cinegiornale()
	if is_inside_tree():
		super()


## finita un'operazione, prima di andare avanti si guarda il suo cinegiornale: una volta sola, e un tocco lo salta
func _cinegiornale() -> void:
	var n: int = StatoCampagna.operazione_di(StringName(id_missione()))
	if not vinta or not Cinegiornale.pronto(n) or Cinegiornale.visto(n):
		return
	_in_sala = true
	salta()
	var c: Cinegiornale = Cinegiornale.new(n)
	add_child(c)
	await c.finito
	_in_sala = false


func _aggiorna_testi() -> void:
	if parlando and is_instance_valid(_frase_detta) and _frase_detta.is_inside_tree():
		_frase_detta.text = frasi[frase_ora]
		return
	_riempi_carta()


## nel cartoncino: i tre numeri, la frase del capo, chi non è tornato, ciò che la carriera ha dato
func _riempi_carta() -> void:
	var c: VBoxContainer = _colonna_nuova()
	c.add_theme_constant_override("separation", int(5.0 * _p))
	_testa.visible = _letto and not _basso
	_angolo.visible = _letto and _basso
	tasto_salta.visible = parlando
	_tacche.modulate.a = 1.0 if parlando else 0.0
	_frase_detta = null
	if not _letto:
		return
	c.add_child(_conteggi())
	if not frasi.is_empty():
		if parlando:
			_frase_detta = _sottotitolo(17.0 * _corpo)
		else:   # finito (o saltato): resta l'ultima frase sentita, tutto il resto è nel foglio
			_frase_detta = RigheMenu.testo(frasi[clampi(frase_ora, 0, frasi.size() - 1)], _p, 17.0 * _corpo, TemaUI.CREMA)
			_frase_detta.name = "Frase"
		c.add_child(_frase_detta)
	var persi: PackedStringArray = _compagni()
	if not persi.is_empty():
		var l: Label = RigheMenu.testo("\n".join(persi), _p, 13.0 * _corpo, TemaUI.CREMA)
		l.name = "Compagni"
		c.add_child(l)
	var premi: PackedStringArray = _premi()
	if not premi.is_empty():
		var l: Label = RigheMenu.testo(" · ".join(premi), _p, 13.0 * _corpo, TemaUI.AMBRA)
		l.name = "Premi"
		c.add_child(l)
	_riempi_foglio()


func _riempi_foglio() -> void:
	if _foglio_scorri != null:
		_foglio_dentro.remove_child(_foglio_scorri)
		_foglio_scorri.queue_free()
	_foglio_scorri = RigheMenu.scorrevole(_p)
	_foglio_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_foglio_dentro.add_child(_foglio_scorri)
	var c: VBoxContainer = RigheMenu.colonna(_foglio_scorri)
	_taccuino(c)
	if not frasi.is_empty():
		var intero: Label = RigheMenu.testo(" ".join(frasi), _p, 16.0 * _corpo, TemaUI.CREMA)
		intero.name = "Testo"
		intero.add_theme_constant_override("line_spacing", int(5.0 * _p))
		c.add_child(intero)
	for riga: String in _premi():
		c.add_child(RigheMenu.testo(riga, _p, 14.0 * _corpo, TemaUI.AMBRA))
	for riga: String in _compagni():
		c.add_child(RigheMenu.testo(riga, _p, 14.0 * _corpo, TemaUI.CREMA))
	for v: Array in _voci():
		c.add_child(RigheMenu.dato(Traduzioni.t(v[0]).to_upper(), v[1], _p))
	if int(rapporto.get("punti", 0)) > 0:
		var totale: HBoxContainer = HBoxContainer.new()
		totale.add_child(RigheMenu.titoletto(Traduzioni.t("SCORE"), _p))
		var quanti: Label = KitMenu.etichetta(str(int(rapporto["punti"])), TemaUI.AMBRA)
		KitMenu.carattere(quanti, TemaUI.voci(), 24.0 * _corpo * _p)
		totale.add_child(quanti)
		c.add_child(totale)
		for r: Array in rapporto["righe"]:
			c.add_child(RigheMenu.dato(Traduzioni.t(r[0], r[1]), "+%d" % r[2], _p))


## in cima al foglio il taccuino della missione, con le caselle come sono finite (nelle missioni di campagna)
func _taccuino(dentro: VBoxContainer) -> void:
	if _libero or not FoglioMissione.serve(StringName(id_missione()), missione):
		return
	var pagina: Taccuino = Taccuino.new()
	pagina.name = "Taccuino"
	pagina.metti(missione, _spunte, false, false)
	pagina.disponi(minf(340.0, KitMenu.area(get_viewport()).size.x / _p - 44.0), _p)
	pagina.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var aria: Control = Control.new()      # gli anelli sporgono in cima alla pagina
	aria.custom_minimum_size.y = 8.0 * _p
	dentro.add_child(aria)
	dentro.add_child(pagina)


## i numeri del volo che la partita conosce (il tempo c'è sempre), come coppie [nome, valore]. Chi ha portato bombe o siluri legge
## prima quanti sono andati a segno; gli zeri del duello aereo non gli dicono niente e non ci sono
func _voci() -> Array[Array]:
	var voci: Array[Array] = []
	if _ondate >= 0:
		voci.append(["WAVES", str(_ondate)])
		voci.append(["POINTS", str(int(rapporto.get("punti_ondate", 0)))])
	if not _infinita.is_empty():
		voci.append(["POINTS", TemaUI.migliaia(int(_infinita["punti"]))])
		voci.append(["OBJECTIVES", str(int(_infinita["episodi"]))])
	var sganciate: int = int(_resoconto.get("sganciate", 0))
	if sganciate > 0:
		voci.append(["ON TARGET", "%d / %d" % [int(_resoconto.get("a_bersaglio", 0)), sganciate]])
	if int(_resoconto.get("abbattuti", -1)) >= int(sganciate > 0):
		voci.append(["ENEMIES DOWN", str(int(_resoconto["abbattuti"]))])   # «Abbattuti»: sta in una riga
	if int(_resoconto.get("navi", 0)) > 0:
		voci.append(["SHIPS SUNK", str(int(_resoconto["navi"]))])
	if int(_resoconto.get("colpi_a_segno", -1)) >= int(sganciate > 0):
		voci.append(["HITS", str(int(_resoconto["colpi_a_segno"]))])
	var s: int = roundi(_secondi)
	voci.append(["TIME", "%d:%02d" % [s / 60, s % 60]])
	return voci


## tre riquadri soltanto: se ce ne sono di più escono i colpi a segno, poi gli abbattuti (restano nel foglio)
func _conteggi() -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Conteggi"
	h.add_theme_constant_override("separation", int(6.0 * _p))
	var voci: Array[Array] = _voci()
	for via: String in ["HITS", "SHIPS SUNK", "ON TARGET", "TIME"] if not _infinita.is_empty() else (["HITS", "TIME", "ENEMIES DOWN"] if _ondate >= 0 else ["HITS", "ENEMIES DOWN"]):
		if voci.size() > 3:
			voci = voci.filter(func(v: Array) -> bool: return v[0] != via)
	for v: Array in voci:
		var pila: VBoxContainer = VBoxContainer.new()
		pila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pila.add_theme_constant_override("separation", 0)
		var numero: Label = KitMenu.etichetta(v[1])
		KitMenu.carattere(numero, TemaUI.voci(), 26.0 * _corpo * _p)
		var nome: Label = RigheMenu.testo(Traduzioni.t(v[0]).to_upper(), _p, 13.0 * _corpo)
		for l: Label in [numero, nome]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pila.add_child(l)
		h.add_child(pila)
	return h


func _premi() -> PackedStringArray:
	var r: PackedStringArray = []
	if rapporto.get("primato", false):
		r.append(Traduzioni.t("NEW RECORD"))
	elif rapporto.get("primato_di_oggi", false):
		r.append(Traduzioni.t("BEST TODAY"))
	if rapporto.get("record", false) and Archivio.missione(id_missione())["riuscite"] > 1:
		r.append(Traduzioni.t("NEW BEST TIME"))
	if int(rapporto.get("promozione", -1)) >= 0:
		r.append(Traduzioni.t("Promoted to {}.", [RegoleCarriera.NOMI_GRADO[rapporto["promozione"]]]))
	for m: String in rapporto.get("medaglie", []):
		r.append(Traduzioni.t("Medal: {}.", [RegoleCarriera.NOMI_MEDAGLIA[m]]))
	if str(rapporto.get("asso", "")) != "":
		r.append(Traduzioni.t("Ace shot down: {}. New emblem in the workshop.", [rapporto["asso"]]))
	for a: String in rapporto.get("aerei", []):
		var s: SchedaMezzo = CatalogoHangar.scheda(StringName(a))
		r.append(Traduzioni.t("{}: now in the workshop", [s.nome if s != null else a.to_upper()]))
	for n: Dictionary in rapporto.get("compagni", []):
		if n["tipo"] == "promosso":
			r.append("%s: %s" % [n["nome"], Traduzioni.t(RegoleCarriera.NOMI_GRADO[n["grado"]])])
	return r


## chi della squadriglia non è tornato, o è tornato ferito
func _compagni() -> PackedStringArray:
	var r: PackedStringArray = []
	for n: Dictionary in rapporto.get("compagni", []):
		if n["tipo"] == "caduto":
			r.append("%s %s" % [n["nome"], Traduzioni.t("was shot down and did not come back.")])
		elif n["tipo"] == "ferito":
			r.append("%s %s" % [n["nome"], Traduzioni.t("was shot down, but bailed out and is back wounded.")])
	return r


func _riempi_cima(largo: float) -> void:
	for n: Node in _cima.get_children():
		_cima.remove_child(n)
		if n != _titolo and n != _sotto:
			n.queue_free()
	righe_stelle.clear()
	_cima.add_theme_constant_override("separation", int(2.0 * _p))
	_cima.add_child(_titolo)
	_cima.add_child(_sotto)
	if not _letto:
		return
	var id: String = id_missione()
	var scritta: String = "MISSION COMPLETE" if vinta else ("MISSION ABORTED" if _abbandono else "MISSION FAILED")
	if _ondate >= 0 and not vinta:
		scritta = "SURVIVAL OVER"              # prima o poi finisce sempre: non è una missione fallita
	if not _infinita.is_empty():
		scritta = "BATTLE OVER"                # la finisce chi gioca, o una caduta: né vinta né persa
	var colore: Color = TemaUI.AMBRA if vinta or _ondate >= 0 or not _infinita.is_empty() else (TemaUI.SPENTO if _abbandono else TemaUI.ROSSO)
	# su un telefono corto in piedi le tre stelle su due righe arriverebbero al casco: il titolo si fa più piccolo
	var corto: bool = _piedi and get_viewport().get_visible_rect().size.y < 700.0 * _p
	_titolo_adatto(_titolo, Traduzioni.t(scritta), 24.0 if corto else 30.0 * _corpo, largo, TemaUI.titoli())
	_titolo.add_theme_color_override("font_color", colore)
	var fine: String = TestiMissione.testo("%s.fine.%s" % [id, "vittoria" if vinta else ("abbattuto" if _abbattuto else "sconfitta")])
	_sotto.text = TestiMissione.testo(id + ".titolo") if _abbandono or fine.is_empty() else fine
	KitMenu.carattere(_sotto, TemaUI.note(), 14.0 * _corpo * _p)
	for l: Label in [_titolo, _sotto]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _piedi else HORIZONTAL_ALIGNMENT_LEFT
		l.add_theme_color_override("font_outline_color", Color(TemaUI.NOTTE, 0.85))
		l.add_theme_constant_override("outline_size", int(4.0 * _p))
	var prese: Array = rapporto.get("stelle", [0, 0, 0]) if vinta else [0, 0, 0]
	if _ondate >= 0:                           # si prendono strada facendo: chi alla fine cade le tiene
		prese = ModoSopravvivenza.stelle(_ondate)
	elif not _infinita.is_empty():
		prese = ModoAtollo.stelle(int(_infinita["episodi"]))
	elif _libero and vinta:                    # non restano nella carriera: valgono per questo volo
		prese = _resoconto.get("stelle", prese)
	var stelle: Array = missione.get("stelle", [])
	for i: int in stelle.size():
		var testo: String = TestiMissione.testo(str((stelle[i] as Dictionary).get("testo", "")))
		if testo.is_empty():
			continue
		var riga: HBoxContainer = StellaUI.riga(testo, i < prese.size() and bool(prese[i]), 13.0 * _corpo, _p)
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
	_basso = not _in_piedi(area) and area.size.y < 600.0 * _p
	# parla chi non ha un volto (la radio): senza nessuno da lasciare libero, tutto sta al centro (se lo schermo è alto abbastanza)
	var solo: bool = _letto and palco.personaggio == null and not _basso
	var piedi: bool = _in_piedi(area) or solo
	_piedi = piedi
	_corpo = _grande(area)
	var spazio: float = 8.0 * _p
	_vesti_carta()
	_sistema_testa(area)
	var largo: float = minf(area.size.x, 620.0 * _p) if piedi else minf(area.size.x * 0.50, 560.0 * _p)
	# di lato su tablet e computer la colonna lascia al bordo la stessa aria del briefing
	var aria: float = SchermataBriefing.ARIA_GRANDE * _p if not piedi and _corpo > 1.0 else 0.0
	var x: float = area.get_center().x - largo * 0.5 if piedi else area.position.x + aria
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
	var alto: float = 56.0 * _p
	var fila_x: float = x
	var fila: float = largo
	if not piedi:
		fila = minf(area.end.x - (x + largo) - 2.0 * spazio, 480.0 * _p)
		fila_x = area.end.x - fila
	var peso: float = 1.5     # il principale è più largo degli altri
	var unita: float = (fila - spazio * (tasti.size() - 1)) / (tasti.size() - 1 + peso)
	var avanti: float = fila_x
	var nomi: Dictionary = {tasto_menu: "MAIN MENU" if unita > 92.0 * _p else "MENU", tasto_riprova: "FLY AGAIN" if _libero else "RETRY", tasto_avanti: "NEXT MISSION" if principale == tasto_avanti else "NEXT"}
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
	_colonna.add_theme_constant_override("separation", int(6.0 * _p))
	_posto.visible = _letto
	if piedi:
		_ui.add_child(_cima)
		_ui.add_child(_posto)
		_riempi_cima(largo)
		# su un telefono piccolo titolo, frase e stelle arriverebbero sul volto: la frase (che è anche nel foglio) lascia il posto
		_sotto.visible = false
		var senza: float = area.position.y + _cima.get_combined_minimum_size().y
		var frase: float = _sotto.get_theme_font(&"font").get_multiline_string_size(_sotto.text, HORIZONTAL_ALIGNMENT_CENTER, largo,
			_sotto.get_theme_font_size(&"font_size")).y + _cima.get_theme_constant(&"separation")
		_sotto.visible = solo or senza + frase < schermo.y * FRONTE
		_posa(_cima, Rect2(x, area.position.y + (area.size.y * 0.14 if solo else 0.0), largo, 0.0))
		var su: float = area.position.y + area.size.y * 0.44 if solo else maxf(schermo.y * MENTO, area.position.y)
		_posa(_posto, Rect2(x, su, largo, area.end.y - alto - spazio * 1.5 - su))
	else:
		_sotto.visible = true
		_colonna.add_child(_cima)
		_colonna.add_child(_posto)
		_riempi_cima(largo)
		_posto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_posa(_colonna, Rect2(Vector2(x, area.position.y), Vector2(largo, area.size.y)))
	_riempi_carta()
	_vesti_foglio(area)


## DETTAGLI, i trattini e SALTA stanno in testa al cartoncino; sul telefono di lato lo schermo è basso e quello spazio serve
## alla frase del capo: vanno nell'angolo in alto a destra, di fianco al volto
func _sistema_testa(area: Rect2) -> void:
	var dove: BoxContainer = _angolo if _basso else _testa
	var fuoco: Control = get_viewport().gui_get_focus_owner()
	var ordine: Array[Control] = [tasto_dettagli, tasto_video, _tacche, tasto_salta]
	if _basso:
		ordine = [tasto_dettagli, tasto_video, tasto_salta, _tacche]
	for i: int in ordine.size():
		if ordine[i].get_parent() != dove:
			ordine[i].get_parent().remove_child(ordine[i])
			dove.add_child(ordine[i])
		dove.move_child(ordine[i], i)
	# su un telefono piccolo di lato due parole finirebbero sul volto: bastano due segni
	var segni: bool = _basso and area.size.x < 700.0 * _p
	var largo: float = (46.0 if segni else 106.0) * _p
	var stretti: bool = tasto_video.visible and not _basso      # in tre su un telefono in piedi
	_vesti_tasto(tasto_dettagli, "…" if segni else Traduzioni.t("DETAILS"), 22.0 if segni else 15.0, Vector2(largo if _basso else (108.0 if stretti else 130.0) * _p, 44.0 * _p))
	_vesti_tasto(tasto_video, "▶" if segni else Traduzioni.t("VIDEO"), 18.0 if segni else 15.0, Vector2(largo if _basso else 84.0 * _p, 44.0 * _p))
	_vesti_tasto(tasto_salta, "»" if segni else Traduzioni.t("SKIP"), 22.0 if segni else 15.0, Vector2(largo if _basso else (84.0 if stretti else 100.0) * _p, 44.0 * _p))
	if _basso:   # stanno sopra la scena: fondo quasi pieno
		for b: Button in [tasto_dettagli, tasto_video, tasto_salta]:
			var fondo: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			fondo.bg_color.a = 0.92
			b.add_theme_stylebox_override("normal", fondo)
	_angolo.add_theme_constant_override("separation", int(8.0 * _p))
	_posa(_angolo, Rect2(area.end.x - largo, area.position.y, largo, 0.0))
	if fuoco != null and ordine.has(fuoco):
		KitMenu.fuoco(fuoco as Button)


func _vesti_foglio(area: Rect2) -> void:
	var s: StyleBoxFlat = KitMenu.carta(_p, 0.97)
	KitMenu.luce(foglio, 0.06, 0.14, 0.30)
	s.set_content_margin_all(12.0 * _p)
	foglio.add_theme_stylebox_override("panel", s)
	_foglio_dentro.add_theme_constant_override("separation", int(8.0 * _p))
	var testa: HBoxContainer = _foglio_dentro.get_node(^"TestaFoglio") as HBoxContainer
	for n: Node in testa.get_children():
		testa.remove_child(n)
		if n != tasto_chiudi:
			n.queue_free()
	var titolo: Label = RigheMenu.titoletto(Traduzioni.t("DEBRIEFING"), _p)
	titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	testa.add_child(titolo)
	testa.add_child(tasto_chiudi)
	KitMenu.icona(tasto_chiudi, "chiudi", _p, 20.0, "targa")
	tasto_chiudi.custom_minimum_size = Vector2(46.0, 46.0) * _p
	var largo: float = minf(area.size.x, 600.0 * _p)
	_posa(foglio, Rect2(area.get_center().x - largo * 0.5, area.position.y, largo, area.size.y))
	_ui.move_child(foglio, -1)
	if foglio.visible:
		_dietro(false)
