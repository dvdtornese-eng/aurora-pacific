class_name HudVolo
extends Control
## L'HUD di volo: strumenti, contatori, carta, radio, spie, pulsanti a tocco e segni sulla scena. Niente cartelli.
## Legge Sessione.partita e basta. Tutte le misure in punti dello schermo (per `k` = unità per punto); l'area sicura
## tiene tutto lontano da tacca e barra Home. Ridisegna solo ciò che cambia, e prende forme e lettere da un'immagine
## sola (`TelaHud`): così costa poche chiamate di disegno.

const Pezzo := preload("res://interfaccia/hud/pezzo.gd")
const Pulsante := preload("res://interfaccia/hud/pulsante.gd")
const Leva := preload("res://interfaccia/hud/leva.gd")
const Strumento := preload("res://interfaccia/hud/strumento.gd")
const Contatori := preload("res://interfaccia/hud/contatori.gd")
const PezzoDanni := preload("res://interfaccia/hud/danni.gd")
const Minimappa := preload("res://interfaccia/hud/minimappa.gd")
const Radio := preload("res://interfaccia/hud/radio.gd")
const Spia := preload("res://interfaccia/hud/spia.gd")
const Stick := preload("res://interfaccia/hud/stick.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const Caduta := preload("res://interfaccia/hud/caduta.gd")
const RadioRotta := preload("res://interfaccia/hud/radio_rotta.gd")
const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")

const STRUMENTI: Array[StringName] = [&"bussola", &"mappa", &"velocita", &"quota", &"radio"]
const QUOTA_RADENTE: float = 100.0     ## m dal suolo: sotto, velocità e quota col numero grande
const QUOTA_RADENTE_VIA: float = 130.0
const QUOTA_CARRELLO: float = 350.0   ## m dal suolo: sotto compaiono carrello e flap, come oggi
## nome -> [chiave, diametro, corpo, colore]
const PULSANTI: Dictionary[StringName, Array] = {
	&"fuoco": ["FIRE", 96.0, 17, Color(1.0, 0.45, 0.3)],
	&"turbo": ["BOOST", 68.0, 13, TemaUI.CREMA],
	&"freno": ["BRAKE", 62.0, 12, TemaUI.CREMA],
	&"schivata": ["EVADE", 68.0, 12, TemaUI.CIELO],
	&"ordine": ["COVER", 56.0, 11, TemaUI.CIELO],
	&"carrello": ["GEAR", 54.0, 11, TemaUI.CREMA],
	&"flap": ["FLAPS", 54.0, 11, TemaUI.VERDE],
	&"sgancio": ["", 62.0, 11, TemaUI.AMBRA],
}

## per le prove e le foto, che non hanno uno schermo vero: unità per punto, margini (alto, destra, basso, sinistra in
## punti) e schermo a tocco (1 sì, 0 no). 0, [] e -1 = si legge il sistema
static var punto_prova: float = 0.0
static var sicura_prova: Array[float] = []
static var tocco_prova: int = -1

var camera: Camera3D
var scena: ScenaVolo
var k: float = 1.0
var comandi: ComandiGiocatore = null
var con_tocco: bool = false
var area: Rect2 = Rect2()           ## l'area sicura coi margini, in punti
var pulsanti: Dictionary[StringName, Pulsante] = {}
var leva: Leva
var kmh: Strumento
var motore: Strumento
var quota: Strumento
var contatori: Contatori
var danni: PezzoDanni
var carta: Minimappa
var radio: Radio
var spia: Spia
var stick: Stick
var segni: Segni
var caduta: Caduta                   ## dove finirebbe la bomba o il siluro mollato adesso
var radio_rotta: RadioRotta
var obiettivi: Obiettivi = Obiettivi.new()
var tela: TelaHud                    ## l'immagine comune
var radente: bool = false
var filmato: bool = false            ## c'è un filmato: l'HUD sparisce (lo scrive InterfacciaVolo)
var picchiata: bool = false
var _partita: Partita = null         ## quella di cui sono i dati qui sotto
var _dati: Dictionary = {}           ## la missione in corso, vuota nel volo libero
var _sagome: PackedByteArray = []    ## il carico di partenza, o l'ultimo appeso a terra
var _scattati: int = 0               ## inneschi già guardati, per accorgersi di un carico nuovo
var _sporco: bool = true
var _giro: int = 0
var _suolo_m: float = 0.0            ## quota del terreno scritta nella missione, per quando il mondo non ha la mappa
var _firma: Array = []               ## per che cosa è stata disegnata l'immagine comune


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela = TelaHud.new()
	tela.name = "Tela"
	add_child(tela)
	segni = _nuovo(Segni, "Segni") as Segni
	caduta = _nuovo(Caduta, "Caduta") as Caduta
	caduta.segni = segni
	for nome: StringName in PULSANTI:
		var b: Pulsante = _nuovo(Pulsante, String(nome).capitalize()) as Pulsante
		b.colore = PULSANTI[nome][3]
		b.corpo = PULSANTI[nome][2]
		b.metti_testo(PULSANTI[nome][0])
		if nome == &"fuoco":
			b.icona = &"mirino"
		b.visible = false
		pulsanti[nome] = b
	for nome: StringName in [&"visuale", &"pausa"]:
		var b: Pulsante = _nuovo(Pulsante, String(nome).capitalize()) as Pulsante
		b.icona = nome
		b.colore = TemaUI.CARTA
		pulsanti[nome] = b
	leva = _nuovo(Leva, "Leva") as Leva
	leva.visible = false
	kmh = _nuovo(Strumento, "Velocita") as Strumento
	motore = _nuovo(Strumento, "Motore") as Strumento
	motore.tipo = &"motore"
	quota = _nuovo(Strumento, "Quota") as Strumento
	quota.tipo = &"alt"
	contatori = _nuovo(Contatori, "Contatori") as Contatori
	danni = _nuovo(PezzoDanni, "Danni") as PezzoDanni
	danni.visible = false
	carta = _nuovo(Minimappa, "Carta") as Minimappa
	radio = _nuovo(Radio, "Radio") as Radio
	spia = _nuovo(Spia, "Spia") as Spia
	radio_rotta = _nuovo(RadioRotta, "RadioRotta") as RadioRotta
	radio_rotta.visible = false
	stick = _nuovo(Stick, "Stick") as Stick
	# la radio scrive col suo carattere: tiene il suo materiale
	for c: Node in get_children():
		if c is Pezzo and c != radio:
			(c as Pezzo).material = tela.materiale
	get_viewport().size_changed.connect(disponi)
	Impostazioni.cambiata.connect(_impostazione_cambiata)
	disponi()


func _nuovo(tipo: GDScript, nome: String) -> Control:
	var n: Control = tipo.new()
	n.name = nome
	(n as Pezzo).tela = tela
	add_child(n)
	return n


## ciò che ha un posto fisso sullo schermo (senza segni e stick), per le prove e per tenere libere le scritte
func elementi() -> Array[Pezzo]:
	var v: Array[Pezzo] = []
	for c: Node in get_children():
		if c is Pezzo and c != segni and c != caduta and c != stick and (c as Control).visible:
			v.append(c as Pezzo)
	return v


func schermo_a_tocco() -> bool:
	return tocco_prova == 1 if tocco_prova >= 0 else DisplayServer.is_touchscreen_available()


## i pulsanti di pausa e visuale non sono comandi di volo: li cerca qui l'interfaccia. "" se non c'è niente sotto
func pulsante_interfaccia(p: Vector2) -> StringName:
	for nome: StringName in [&"pausa", &"visuale"]:
		var b: Pulsante = pulsanti[nome]
		var r: Rect2 = b.get_global_rect()
		if b.is_visible_in_tree() and p.distance_to(r.get_center()) <= r.size.x / 2.0 + 4.0 * k:
			return nome
	return &""


# ---------------------------------------------------------------- disposizione

## margini dell'area sicura in punti: alto, destra, basso, sinistra
func _margini() -> Array[float]:
	if not sicura_prova.is_empty():
		return sicura_prova
	var u: float = get_viewport_rect().size.x / maxf(1.0, get_window().size.x) / k     # da pixel della finestra a punti
	var m: Vector4 = Schermo.margini(get_window()) * u
	return [m.y, m.z, m.w, m.x]


func _posto(n: Control, r: Rect2, specchia: bool = false) -> void:
	if specchia:
		r.position.x = area.position.x + area.end.x - r.end.x
	(n as Pezzo).k = k
	# sui pixel veri: le figure dell'immagine comune restano nitide
	var u: float = _pixel_per_unita()
	n.position = (r.position * k * u).round() / u
	n.size = r.size * k
	n.queue_redraw()


func disponi() -> void:
	k = punto_prova if punto_prova > 0.0 else TemaUI.punto(get_viewport())
	var unita: Vector2 = get_viewport_rect().size
	position = Vector2.ZERO
	size = unita
	var dim: Vector2 = unita / k
	var m: Array[float] = _margini()
	var sinistra: float = maxf(14.0, m[3])
	var alto: float = maxf(10.0, m[0])
	area = Rect2(sinistra, alto, dim.x - sinistra - maxf(14.0, m[1]), dim.y - alto - maxf(12.0, m[2]))
	var telefono: bool = minf(dim.x, dim.y) < 500.0
	var stretto: bool = telefono and dim.y > dim.x
	var mancino: bool = Impostazioni.leggi("comandi/disposizione_tocco") == "sinistra"
	var alto_a: float = area.position.y
	var sx: float = area.position.x
	var dx: float = area.end.x
	var giu: float = area.end.y

	_posto(segni, Rect2(Vector2.ZERO, dim))
	_posto(caduta, Rect2(Vector2.ZERO, dim))
	stick.k = k
	stick.size = Vector2(128, 128) * k

	# gli strumenti: raggio secondo lo schermo
	var rq: float = 27.0 if stretto else (34.0 if telefono else 44.0)
	var dq: float = ceilf(rq * 2.2)
	var passo: float = dq + 6.0
	var largo_q: float = dq * 3.0 + 12.0

	# il gruppo del pollice, dall'angolo in basso a destra: [dal bordo destro, dal basso]
	var base: float = dq + 10.0 if stretto else (0.0 if telefono else 24.0)
	# col tocco la carta sta in alto, dalla parte dove il pollice che vola non arriva: sotto la leva virtuale sparirebbe
	# (22/12: anche sui tablet, dove in basso a sinistra il pollice ci finiva proprio sopra)
	var carta_alta: bool = schermo_a_tocco()
	var in_piedi: bool = dim.y > dim.x
	var posti: Dictionary[StringName, Vector2] = {
		&"fuoco": Vector2(0, 0), &"turbo": Vector2(104, 4), &"freno": Vector2(108, 80), &"schivata": Vector2(14, 104),
		&"ordine": Vector2(180, 8), &"carrello": Vector2(180, 80), &"flap": Vector2(180, 136) if stretto else Vector2(238, 80),
		&"sgancio": Vector2(96, 150),
	}
	# senza pulsanti a tocco freni e carico restano come spie nell'angolo
	if not con_tocco:
		posti[&"sgancio"] = Vector2(0, 0)
		posti[&"freno"] = Vector2(78, 0)
	for nome: StringName in posti:
		var d: float = PULSANTI[nome][1]
		_posto(pulsanti[nome], Rect2(dx - posti[nome].x - d, giu - base - posti[nome].y - d, d, d), mancino)
	_posto(leva, Rect2(dx - 44.0, giu - base - 310.0, 44.0, 134.0), mancino)

	# in alto
	_posto(pulsanti[&"pausa"], Rect2(dx - 44.0, alto_a, 44, 44))
	_posto(pulsanti[&"visuale"], Rect2(dx - 96.0, alto_a, 44, 44))
	var largo_c: float = 190.0 if telefono else 230.0
	# da mancini la leva sta a sinistra: col telefono di lato contatori e danni le si mettono accanto
	var da_c: float = sx + (52.0 if mancino and telefono and not stretto else 0.0)
	var rm: float = (52.0 if stretto else 48.0) if telefono else clampf(minf(dim.x, dim.y) * 0.11, 80.0, 105.0)
	var dm: float = rm * 2.0 + 8.0
	# la carta in alto di lato sta accanto ai tasti di pausa e vista; da mancini, nell'angolo opposto, prima dei contatori
	var carta_a_sinistra: bool = carta_alta and mancino and not in_piedi
	var cont_x: float = da_c + (dm + 8.0 if carta_a_sinistra else 0.0)
	_posto(contatori, Rect2(cont_x, alto_a, largo_c, contatori.altezza()))
	var sotto: float = alto_a + contatori.altezza() + 8.0
	_posto(danni, Rect2(cont_x, sotto, 56, 56))
	# col telefono di lato, nel gruppo del pollice, carrello e flap stavano sulla punta dell'ala: passano in alto, dalla parte
	# opposta, dove l'aereo non arriva mai. Accanto ai danni, o da mancini sotto pausa e vista
	if telefono and not stretto:
		var due: Array[Pulsante] = [pulsanti[&"carrello"], pulsanti[&"flap"]]
		for i: int in 2:
			var passo_due: float = 60.0 * i
			_posto(due[i], Rect2(dx - 54.0 - passo_due, alto_a + 52.0, 54, 54) if mancino else Rect2(cont_x + 64.0 + passo_due, sotto, 54, 54))

	var dove_carta: Rect2 = Rect2(sx, giu - (dq + 10.0 if stretto else 0.0) - dm, dm, dm)
	if carta_alta and stretto:
		dove_carta.position = Vector2(sx if mancino else dx - dm, sotto + 64.0)
	elif carta_alta and in_piedi:      # sotto i tasti d'angolo: accanto finirebbe in mezzo al cielo, dove sta il nemico
		dove_carta.position = Vector2(sx, sotto + 64.0) if mancino else Vector2(dx - dm, alto_a + 64.0)
	elif carta_alta:
		dove_carta.position = Vector2(da_c if mancino else dx - 104.0 - dm, alto_a)
	_posto(carta, dove_carta, mancino and not carta_alta)

	if stretto:
		_posto(radio, Rect2(sx + 64.0, sotto, area.size.x - 64.0, 56.0))
	else:
		var da: float = cont_x + largo_c + 12.0
		var a: float = dove_carta.position.x - 8.0 if carta_alta and not mancino and not in_piedi else dx - 96.0 - 12.0
		var w: float = minf(480.0, a - da)
		_posto(radio, Rect2(clampf(dim.x / 2.0 - w / 2.0, da, a - w), alto_a, w, 56.0))
	_posto(radio_rotta, Rect2(radio.position.x / k + radio.size.x / k / 2.0 - 22.0, alto_a, 44, 44))

	# gli strumenti in basso al centro, ritirati se il pollice o la carta arrivano fin lì
	var x: float = dim.x / 2.0 - largo_q / 2.0
	if not stretto and schermo_a_tocco():
		var carta_bassa: float = 0.0 if carta_alta else dm
		var libero_da: float = sx + carta_bassa + 8.0
		var libero_a: float = dx - 236.0 - 8.0
		if mancino:
			libero_da = sx + 236.0 + 8.0
			libero_a = dx - carta_bassa - 8.0
		x = clampf(x, libero_da, maxf(libero_da, libero_a - largo_q))
	var tre: Array[Strumento] = [kmh, motore, quota]
	for i: int in 3:
		_posto(tre[i], Rect2(x + i * passo, giu - dq, dq, dq))
	# in piedi la spia sta sopra la zona dove di solito nasce la leva, se no il pallino la copre
	var sy: float = giu - base - 330.0 if stretto else giu - dq - 34.0
	_posto(spia, Rect2(x + largo_q / 2.0 - 80.0, sy, 160, 26))
	_sporco = true
	_disegna_tela()


func _pixel_per_unita() -> float:
	return maxf(0.25, get_viewport().get_final_transform().get_scale().x)


## l'immagine comune si rifà solo se è cambiato qualcosa di ciò per cui è disegnata
func _disegna_tela() -> void:
	var u: float = _pixel_per_unita()
	var firma: Array = [k * u, u, Traduzioni.lingua, Impostazioni.leggi("accesso/colori"), kmh.size, carta.size]
	if firma == _firma:
		return
	_firma = firma
	tela.svuota(k * u, u)
	for c: Node in get_children():
		if c is Pezzo:
			(c as Pezzo).cataloga()
			(c as Pezzo).queue_redraw()
	# tutte le scritte che i tasti avranno in volo, subito
	var ordine: Pulsante = pulsanti[&"ordine"]
	var freno: Pulsante = pulsanti[&"freno"]
	var com_era: Array = [ordine.testo, freno.testo, freno.icona]
	for t: String in ComandiGiocatore.ORDINI:
		ordine.testo = t
		ordine.cataloga()
	freno.testo = "BRAKE"
	freno.icona = &""
	freno.cataloga()
	freno.testo = ""
	freno.icona = &"freni"
	freno.cataloga()
	ordine.testo = com_era[0]
	freno.testo = com_era[1]
	freno.icona = com_era[2]


func _notification(cosa: int) -> void:
	if not is_node_ready():
		return
	if cosa == NOTIFICATION_TRANSLATION_CHANGED:
		_sporco = true
		_disegna_tela()
	elif cosa in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		tela.rifai()    # tornati davanti: nel web il contesto grafico può essersi perso


## mancino, colori: cambiati dalle opzioni mentre si è in pausa, valgono subito
func _impostazione_cambiata(gruppo: StringName, _chiave: StringName) -> void:
	if gruppo == &"comandi" or gruppo == &"accesso":
		disponi()


# ---------------------------------------------------------------- la partita

func azzera() -> void:
	radio.zitta()
	segni.azzera()
	caduta.azzera()
	obiettivi.azzera()
	for nome: StringName in STRUMENTI:
		_strumento(nome, false)
	_partita = null
	picchiata = false
	radente = false
	quota.metti_picchiata(false, false)
	quota.metti_radente(false)
	kmh.metti_radente(false)
	_sporco = true


## STRUMENTO: rotto resta rotto, fermo e muto, finché non si riaccende o la missione ricomincia
func _strumento(nome: StringName, rotto: bool) -> void:
	match nome:
		&"bussola": carta.rompi_bussola(rotto)
		&"mappa": carta.rompi(rotto)
		&"velocita": kmh.rompi(rotto)
		&"quota": quota.rompi(rotto)
		&"radio":
			radio_rotta.rompi(rotto)
			_mostra(radio_rotta, rotto)
			if rotto:
				radio.zitta()


func _collega(c: ComandiGiocatore) -> void:
	if comandi != null:
		comandi.stick_cambiato.disconnect(_su_stick)
		comandi.premuto_cambiato.disconnect(_su_premuto)
	comandi = c
	stick.visible = false
	if c == null:
		return
	c.stick_cambiato.connect(_su_stick)
	c.premuto_cambiato.connect(_su_premuto)
	var mappa: Dictionary[StringName, Control] = {}
	for nome: StringName in PULSANTI:
		mappa[nome] = pulsanti[nome]
	c.registra_pulsanti(mappa, leva)


func _su_stick(visibile: bool, origine: Vector2, pomello: Vector2) -> void:
	stick.visible = visibile
	stick.position = origine - stick.size / 2.0
	stick.pomello = pomello / k
	stick.queue_redraw()


func _su_premuto(nome: StringName, premuto: bool) -> void:
	pulsanti[nome].premuto = premuto


func _mostra(n: Control, si: bool) -> void:
	if n.visible != si:
		n.visible = si
		_sporco = true


## un valore che il nucleo può non avere (salute, munizioni, carico): -1 se non c'è
static func opzionale(io: Aereo, nome: StringName) -> float:
	var v: Variant = io.get(nome)
	if v == null and io.danni != null:
		v = io.danni.get(nome)
	return float(v) if v is float or v is int else -1.0


func aggiorna(delta: float) -> void:
	var sorgente: ComandiGiocatore = Sessione.sorgente as ComandiGiocatore
	if sorgente != comandi:
		_collega(sorgente)
	var p: Partita = Sessione.partita
	visible = p != null and not filmato
	if p == null:
		return
	if p != _partita:
		_partita = p
		_dati = Campagna.missione(p.missione) if p.missione != &"" else {}
		_suolo_m = float((_dati.get("ambiente", {}) as Dictionary).get("suolo_m", 0.0))
		_sagome = sagome_del_carico(carico_adesso(_dati, {}))
		_scattati = 0
	if comandi != null:
		comandi.schermo = size
		comandi.punto = k
		comandi.tocco_presente = schermo_a_tocco()
	var io: Aereo = p.giocatore
	var tocco: bool = comandi != null and (comandi.dispositivo == &"tocco" or (comandi.dispositivo == &"" and schermo_a_tocco()))
	if tocco != con_tocco:
		con_tocco = tocco
		disponi()
		if not tocco:
			stick.visible = false
	var vola: bool = io != null and io.vivo and not p.finita
	var rimasto: int = int(opzionale(io, &"carico_rimasto")) if io != null else -1
	obiettivi.aggiorna(p)
	segni.obiettivi = obiettivi.segnati(p, _dati, rimasto == 0)
	segni.luoghi = obiettivi.luoghi(p, _dati, rimasto == 0)
	segni.difesi = obiettivi.difesi(p, _dati)
	segni.suolo_m = _suolo_m
	segni.senza_frecce = carta.guasto >= 0.0 and carta.ago >= 0.0
	_contatori(p, io, rimasto)
	_strumenti(p, io)
	_pulsanti_di_volo(p, io, vola, rimasto)
	for n: Pezzo in [carta, kmh, quota, radio_rotta]:
		n.invecchia(delta)
	_giro += 1
	if io != null and (_giro % 4 == 1 or _sporco):
		_carta_nautica(p, io)
	var allarme: String = ""
	var basso: bool = false
	var sul_suolo: float = INF if io == null else io.pos.y - Segni.suolo_sotto(p, io.pos, _suolo_m)
	radente = vola and sul_suolo < (QUOTA_RADENTE_VIA if radente else QUOTA_RADENTE)
	kmh.metti_radente(radente and kmh.guasto < 0.0)
	quota.metti_radente(radente and quota.guasto < 0.0)
	if vola and not io.a_terra:
		basso = pericolo(sul_suolo, io.vel.y, io.comandi.carrello)
		if basso:
			allarme = "PULL UP"
		elif io.danni is Danni and (io.danni as Danni).fuoco > 0.0:
			allarme = "FIRE"
		elif io.stallo > 0.35:
			allarme = "STALL"
		picchiata = io.vel.y < -15.0 and io.avanti().y < -0.45 if picchiata else io.vel.y < -25.0 and io.avanti().y < -0.6
	else:
		picchiata = false
	quota.metti_picchiata(picchiata and quota.guasto < 0.0, basso)
	spia.metti(allarme, p.secondi())
	radio.scorri(delta)
	if _sporco:
		_sporco = false
		segni.occupati.clear()
		segni.occupati_tondi.clear()
		for e: Pezzo in elementi():
			if e != radio and e != spia:
				segni.occupati.append(Rect2(e.position / k, e.size / k))
				segni.occupati_tondi.append(e.tondo)
	segni.cloche = Vector2(Sessione.comandi.rollio, Sessione.comandi.beccheggio)
	segni.aggiorna(p, camera, scena, area, delta)
	caduta.aggiorna(p, camera, area)
	pulsanti[&"sgancio"].metti_a_segno(caduta.a_segno)


func _contatori(p: Partita, io: Aereo, rimasto: int) -> void:
	var alto: float = contatori.altezza()
	var salute: float = opzionale(io, &"salute") if io != null else -1.0
	var munizioni: float = opzionale(io, &"munizioni") if io != null else -1.0
	contatori.metti(obiettivi.quadro(p, _dati, rimasto == 0), int(p.secondi()), salute, munizioni)
	contatori.metti_obiettivi(PackedInt32Array(obiettivi.stati.values()))
	if contatori.altezza() != alto:
		disponi()
	var parti: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0, 1.0]
	if io != null:
		var m: Menomazioni = io.menomazioni
		parti = [m.portanza_sx, m.portanza_dx, m.spinta, minf(m.beccheggio, m.imbardata), m.pilota]
		parti[0] = minf(parti[0], m.rollio)
		parti[1] = minf(parti[1], m.rollio)
	danni.metti(parti)
	var rotto: bool = false
	for v: float in parti:
		rotto = rotto or v < 0.999
	_mostra(danni, rotto)


func _strumenti(p: Partita, io: Aereo) -> void:
	if io == null:
		return
	var c: ComandiVolo = Sessione.comandi
	kmh.metti(roundi(io.tas * 3.6))
	# sopra terra si legge l'altezza dal suolo, sul mare quella sul mare
	quota.metti(maxi(0, roundi(io.pos.y - Segni.suolo_sotto(p, io.pos, _suolo_m))))
	# col volo arcade la manetta non c'è: il quadrante dice quanto spinge il motore, che si regola da sé
	var manetta: float = io.giri if not io.modello is VoloFisico else (comandi.manetta if comandi != null else c.manetta)
	motore.metti(roundi(manetta * 100.0), c.emergenza and p.passo_n > 0)


func _pulsanti_di_volo(p: Partita, io: Aereo, vola: bool, rimasto: int) -> void:
	var si: bool = vola and con_tocco
	for nome: StringName in [&"fuoco", &"turbo", &"schivata"]:
		_mostra(pulsanti[nome], si)
	# i freni di picchiata hanno uno stato: si vedono anche senza tocco (tastiera, controller)
	var freni: bool = vola and comandi != null and ComandiGiocatore.ha_freni_picchiata(io)
	_mostra(pulsanti[&"freno"], si or freni)
	pulsanti[&"freno"].metti_testo("" if freni else "BRAKE")
	pulsanti[&"freno"].metti_icona(&"freni" if freni else &"", freni and comandi.freni_aperti)
	# manetta e flap li sente solo il volo realistico: nell'arcade erano comandi che non facevano niente (22/12)
	var fisico: bool = si and io.modello is VoloFisico
	_mostra(leva, fisico)
	if fisico:
		leva.metti(comandi.manetta, comandi.tenuto(&"turbo"))
	var basso: bool = si and (io.a_terra or io.pos.y - Segni.suolo_sotto(p, io.pos, _suolo_m) < QUOTA_CARRELLO)
	_mostra(pulsanti[&"carrello"], si and io.secondi_carrello > 0.0 and (basso or comandi.carrello))
	_mostra(pulsanti[&"flap"], fisico and (basso or comandi.flap > 0.0))
	var gregari: bool = si and p.gregari_in_ascolto() > 0
	_mostra(pulsanti[&"ordine"], gregari)
	if gregari:
		pulsanti[&"ordine"].metti_testo(ComandiGiocatore.ORDINI[comandi.ordine_n])
	# il carico: quello scritto nella missione; nel volo libero quanto ne dice il nucleo
	if p is Battaglia and (p as Battaglia).storia.scattati.size() != _scattati:
		_scattati = (p as Battaglia).storia.scattati.size()
		_sagome = sagome_del_carico(carico_adesso(_dati, (p as Battaglia).storia.scattati))
	var sagome: PackedByteArray = _sagome
	if _dati.is_empty() and rimasto > 0 and _sagome.size() < rimasto:
		_sagome.resize(rimasto)   # tutte bombe grandi: non c'è scritto di più
		sagome = _sagome
	var appeso: bool = vola and comandi != null and not sagome.is_empty() and rimasto >= 0
	_mostra(pulsanti[&"sgancio"], appeso)
	if appeso:
		pulsanti[&"sgancio"].metti_carico(sagome, rimasto)
	if si:
		# la spia delle ruote: crema dentro, ambra mentre si muovono, verde fuori e bloccate
		var c: Color = TemaUI.CREMA if io.carrello <= 0.0 else (TemaUI.VERDE if io.carrello >= 1.0 else TemaUI.AMBRA)
		if pulsanti[&"carrello"].colore != c:
			pulsanti[&"carrello"].colore = c
			pulsanti[&"carrello"].queue_redraw()


## il carico del giocatore: quello con cui parte, o l'ultimo che gli hanno appeso a terra o sul ponte (azione «carica»)
static func carico_adesso(dati: Dictionary, scattati: Dictionary) -> String:
	var carico: String = String((dati.get("giocatore", {}) as Dictionary).get("carico", ""))
	var quando: float = -1.0
	for i: Dictionary in dati.get("inneschi", []):
		if float(scattati.get(i["id"], -1.0)) <= quando:
			continue
		for a: Dictionary in i["allora"]:
			if a["tipo"] == "carica" and a["gruppo"] == "giocatore":
				carico = String(a["carico"])
				quando = float(scattati[i["id"]])
	return carico


## dal carico della missione («siluro_mk13», «bombe_500_100_100») alle sagome del tasto, nell'ordine in cui partono
static func sagome_del_carico(carico: String) -> PackedByteArray:
	var v: PackedByteArray = []
	var parti: PackedStringArray = carico.split("_", false)
	if parti.is_empty():
		return v
	if parti[0] == "siluro":
		v.append(Pulsante.SILURO)
	elif parti[0] in ["bomba", "bombe"]:
		for i: int in range(1, parti.size()):
			v.append(Pulsante.GRANDE if parti[i].to_int() >= 250 else Pulsante.PICCOLA)
	return v


## si sta andando giù in fretta e il suolo è a meno di cinque secondi (o sotto i 60 m): col carrello giù si atterra
static func pericolo(sul_suolo: float, salita: float, carrello: bool) -> bool:
	return not carrello and salita < -3.0 and sul_suolo < maxf(60.0, -salita * 5.0)


func _carta_nautica(p: Partita, io: Aereo) -> void:
	var avanti: Vector3 = io.avanti()
	var f: Vector2 = Vector2(avanti.x, avanti.z)
	f = f.normalized() if f.length() > 0.01 else Vector2(0, -1)
	var d: Vector2 = Vector2(-f.y, f.x)   # la destra del pilota
	var contatti: PackedVector3Array = PackedVector3Array()
	for lista: Array in [p.navi, p.aerei]:
		for m: Mezzo in lista:
			if m == io or not m.vivo or m.visto_come == &"niente":
				continue
			var v: Vector2 = Vector2(m.pos.x - io.pos.x, m.pos.z - io.pos.z) / Minimappa.PORTATA
			var specie: int = 4 if m.visto_come == &"ignoto" else (0 if m.pare_nemico(io) else 1) + (2 if m is Nave else 0)
			contatti.append(Vector3(v.dot(d), v.dot(f), specie))
	# il nord (-z) rispetto al muso
	carta.metti(contatti, atan2(Vector2(0, -1).dot(d), Vector2(0, -1).dot(f)))


func evento(e: Evento) -> void:
	var io: Aereo = Sessione.partita.giocatore if Sessione.partita != null else null
	obiettivi.evento(e, io.id if io != null else -1)
	if e.tipo == Evento.Tipo.STRUMENTO:
		_strumento(e.nome, e.forza < 0.5)
	elif e.tipo == Evento.Tipo.RADIO and radio_rotta.guasto < 0.0:
		var frase: String = String(e.nome)
		# solo frasi vere: una chiave interna senza testo non si mostra
		if frase.contains(" ") or Traduzioni.intera(frase) != frase:
			radio.di(frase)
